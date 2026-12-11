# Azure Databricks Landing Zone (Terraform)

Terraform for Azure Databricks across five environments (`sbx`, `dev`, `qa`, `uat`, `prd`) with Unity Catalog, deployed through GitHub Actions using OIDC (no client secrets).

> **Status:** ready for `sbx`–`uat`. `prd` is deliberately blocked from public workspace access and needs front-end Private Link (see [Roadmap](#roadmap)). Not yet tested against a live tenant: run `sbx` first.

## How it fits together

```
                      ┌──────────────────────────────┐
  per environment     │ stacks/foundation            │  Azure: RG, VNet, NAT, ADLS (firewalled),
  <env>/foundation    │                              │  access connector + identity, workspace
                      └──────────────┬───────────────┘
                                     │ terraform_remote_state
                      ┌──────────────▼───────────────┐
  once per region     │ stacks/account               │  Metastore, metastore assignment,
  account/<region>    │                              │  workspace group access, workload SPs
                      └──────────────┬───────────────┘
                                     │ (metastore must be assigned first)
                      ┌──────────────▼───────────────┐
  per environment     │ stacks/workspace             │  Unity Catalog (credential, external
  <env>/workspace     │                              │  locations, catalogs → schemas → volumes),
                      └──────────────────────────────┘  cluster policies, SQL warehouses
```

Each box is a separate state, so a mistake in one workspace can't touch another environment or the shared metastore.

## Repository layout

```
.
├── modules/                          # reusable, single-purpose, no provider config
│   ├── azure-network/                # VNet, delegated subnets, NSG, NAT gateway
│   ├── azure-storage/                # ADLS Gen2, identity-only, firewalled
│   ├── azure-access-connector/       # access connector + user-assigned identity
│   ├── azure-databricks-workspace/   # VNet-injected, no-public-IP workspace
│   ├── databricks-uc-storage/        # storage credential + external locations (once per workspace)
│   ├── databricks-uc-catalog/        # one catalog: schemas, managed/external volumes, owners, grants
│   ├── databricks-cluster-policy/    # policy + CAN_USE permissions
│   └── databricks-sql-warehouse/     # warehouse + permissions
├── stacks/                           # root modules: providers, backend, wiring
│   ├── foundation/
│   ├── account/
│   └── workspace/
├── environments/                     # all configuration lives here (no secrets)
│   ├── <env>/foundation.tfvars
│   ├── <env>/workspace.tfvars
│   └── account/<region>.tfvars
├── scripts/
│   ├── tf.sh                         # one entry point: backend key + tfvars per stack/target
│   └── plan-report.sh                # value-free plan summaries for CI logs
├── discovery/find_unmanaged.py       # finds Databricks objects created outside Terraform
├── .github/
│   ├── actions/terraform-init/
│   └── workflows/
│       ├── ci.yml                    # fmt, validate, tflint, shellcheck, checkov (PRs)
│       ├── deploy.yml                # manual plan → approval → apply, per stack/target
│       ├── drift.yml                 # daily refresh-only plans
│       └── unmanaged-scan.yml        # weekly scan for UI-created objects
└── docs/
    ├── SETUP.md                      # one-time setup: state, identities, GitHub
    └── OPERATIONS.md                 # deploy, import, drift, adding resources
```

**State keys:** `<env>/foundation.tfstate`, `<env>/workspace.tfstate`, `account/<region>.tfstate`. `scripts/tf.sh` sets them, so local runs and CI always use the same keys.

## Quick start

1. Do the one-time setup in [docs/SETUP.md](docs/SETUP.md): state storage, Entra identities with federated credentials, GitHub environments.
2. Replace the placeholders in `environments/` (search for `grp-dbx-` and `gwd`).
3. Deploy in this order, using **Actions → deploy**, or locally with `scripts/tf.sh`:

   | # | Stack | Target | Notes |
   |---|---|---|---|
   | 1 | `foundation` | `sbx` | Azure resources |
   | 2 | `account` | `eastus2` | Metastore + assigns the sbx workspace |
   | 3 | `workspace` | `sbx` | Unity Catalog, policies, warehouses |
   | 4 | Repeat 1 → 3 for `dev`, `qa`, `uat` | | Add each environment to `environments/account/eastus2.tfvars` before step 2 |

Local run:

```bash
az login
export TF_STATE_RESOURCE_GROUP=rg-tfstate TF_STATE_STORAGE_ACCOUNT=sttfstate TF_STATE_CONTAINER=tfstate
scripts/tf.sh foundation sbx init
scripts/tf.sh foundation sbx plan -out=tfplan
scripts/tf.sh foundation sbx apply tfplan
```

## Unity Catalog hierarchy

Each workspace declares its Unity Catalog objects as one nested value in `environments/<env>/workspace.tfvars`:

```
metastore (account stack, one per region)
└── catalog      gwd_<env>_<key>        root: abfss://managed@<lake>/<key>/
    └── schema   <catalog>.<schema>
        └── volume  MANAGED   location chosen by Unity Catalog under the catalog root
                    EXTERNAL  abfss://external@<lake>/<key>/<schema>/<volume>/  (or a custom path)
```

```hcl
unity_catalog = {
  metastore_id = null # optional check; defaults to the account stack's output
  catalogs = {
    sales = {
      grants  = { "grp-dbx-analysts" = ["USE_CATALOG", "USE_SCHEMA", "SELECT"] }
      schemas = {
        bronze = {
          volumes = {
            landing     = { type = "EXTERNAL" }
            checkpoints = { type = "MANAGED" }
          }
        }
      }
    }
  }
}
```

Owners fall back from volume to schema to catalog to `securable_owner`. Grants at every level are authoritative. Before creating anything, the plan checks that the workspace is attached to the expected metastore.

## Security defaults

- **No secrets anywhere:** GitHub → Entra ID through OIDC federated credentials, Databricks through `github-oidc-azure`, state through Azure AD auth.
- **Separate plan and apply identities** per environment. Apply requires reviewer approval and re-checks that the changes match the approved plan.
- **Storage:** no shared keys or local users, OAuth by default, TLS 1.2, infrastructure encryption, soft delete, and a firewall that defaults to Deny. Only the Databricks subnets and the access connector get through.
- **Compute:** secure cluster connectivity (no public IPs), stable NAT egress IP, cluster policies with node-type allowlists, worker caps, auto-termination and forced cost tags.
- **Unity Catalog:** workspace-isolated credential, external locations and catalog; group ownership; authoritative grants; no file-level access to the managed location.
- **CI logs never show plan values or state.** Only resource addresses and actions appear.

## Roadmap

These are the items `.checkov.yaml` accepts for now. Remove each skip when its item is done.

- [ ] Front-end and back-end Private Link plus private DNS (unblocks `prd`)
- [ ] Private endpoints for the lake (`dfs`, `blob`)
- [ ] Customer-managed keys for storage, managed services and managed disks
- [ ] Diagnostic settings to Log Analytics
- [ ] Network connectivity configuration for serverless compute
- [ ] Budget policies and alerts
