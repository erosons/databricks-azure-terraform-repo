# Platform architecture

How the Azure Databricks platform defined in this repository is put together, and why. This is the narrative view; per-environment names, hierarchies, grants and sizes are in the generated [inventory](architecture/inventory.md).

> **Maintaining this document:** update it in the same PR as any change that alters what a section describes. Section numbers are stable; the `platform-docs` skill (`.claude/skills/platform-docs/`) maps each kind of code change to the sections it affects. Keep the [change log](#10-change-log) current.

**Contents:** [1 Context](#1-context) · [2 Layers and state](#2-layers-and-state) · [3 Network](#3-network) · [4 Identity and access](#4-identity-and-access) · [5 Data and Unity Catalog](#5-data-and-unity-catalog) · [6 Compute governance](#6-compute-governance) · [7 Delivery and operations](#7-delivery-and-operations) · [8 Key decisions](#8-key-decisions) · [9 Gaps and roadmap](#9-gaps-and-roadmap) · [10 Change log](#10-change-log)

---

## 1. Context

A multi-environment Azure Databricks landing zone governed by Unity Catalog, deployed only through GitHub Actions.

| Aspect | Choice |
|---|---|
| Cloud | Azure, single region per metastore (`eastus2` today) |
| Environments | `sbx`, `dev`, `qa`, `uat`, `prd`, one workspace each |
| Governance | One Unity Catalog metastore per region, shared by all environments; objects isolated per workspace through bindings |
| Delivery | Terraform via GitHub Actions; OIDC to Entra ID; no stored secrets |
| Out of scope | Jobs, pipelines and notebooks (Databricks Asset Bundles); networking beyond the workspace VNet (hub/spoke, Private Link: see [9](#9-gaps-and-roadmap)) |

```mermaid
flowchart LR
  dev[Engineer] -->|PR| gh[GitHub]
  gh -->|CI: fmt, validate, lint, checkov, docs| gh
  gh -->|deploy workflow, OIDC| entra[Entra ID]
  entra --> az[Azure: network, lake, workspace]
  entra --> dbx[Databricks: account + workspace]
  az --- dbx
  users[Analysts / engineers] -->|SSO| dbx
  dbx -->|access connector identity| lake[(ADLS Gen2 lake)]
```

## 2. Layers and state

Three Terraform root stacks, each with its own state. They are applied in this order, and each one reads the previous one's outputs through `terraform_remote_state`.

```mermaid
flowchart TB
  subgraph F["foundation (per environment) · {env}/foundation.tfstate"]
    rg[Resource group] --> net[VNet, subnets, NSG, NAT]
    rg --> lake[ADLS Gen2 lake]
    rg --> ac[Access connector + identity]
    net --> ws[Databricks workspace]
  end
  subgraph A["account (per region) · account/{region}.tfstate"]
    ms[Metastore] --> asg[Metastore assignment]
    asg --> pa[Workspace group access, workload SPs]
  end
  subgraph W["workspace (per environment) · {env}/workspace.tfstate"]
    guard[Metastore check] --> st[Credential + external locations]
    st --> cat[Catalogs → schemas → volumes]
    pol[Cluster policies]
    wh[SQL warehouses]
  end
  F -->|workspace id, url, lake urls, connector| A
  F --> W
  A -->|metastore id| W
```

| Stack | Scope | Provider | Reads | Blast radius |
|---|---|---|---|---|
| `stacks/foundation` | One environment | `azurerm` | – | That environment's Azure resources |
| `stacks/account` | One region, all environments | `databricks` (account) | Every attached environment's foundation | Metastore and workspace access in the region |
| `stacks/workspace` | One environment | `databricks` (workspace) | Its foundation, the regional account state | That workspace's Unity Catalog objects and compute settings |

All configuration is in `environments/`; the stacks contain no environment-specific values. `scripts/tf.sh` picks the state key and tfvars file for each stack and target, so local runs and CI behave the same way.

## 3. Network

- **Workspace VNet injection:** one VNet per environment (a `/20`; addresses in the inventory). It has two delegated `/24` subnets (host and container) with a shared NSG whose rules Databricks manages.
- **Secure cluster connectivity:** cluster nodes have no public IPs. Outbound traffic leaves through a NAT gateway with a static IP, so you can allowlist that IP on external systems.
- **Lake firewall:** the default action is Deny. The lake allows only the Databricks subnets (service endpoint `Microsoft.Storage`), the access connector (resource-instance rule) and optional admin IPs.
- **Workspace front end:** public in `sbx`–`uat`. In `prd`, public access is blocked by a precondition, and that environment stays blocked until front-end Private Link is added (see [9](#9-gaps-and-roadmap)).

## 4. Identity and access

```mermaid
flowchart LR
  subgraph GitHub
    pe["{env}-plan environment"]
    de["{env} environment (reviewers)"]
  end
  pe -->|OIDC| tp["tf-{env}-plan (Reader)"]
  de -->|OIDC| td["tf-{env}-deploy (Contributor + UAA on RG)"]
  td -->|Contributor on workspace → admin| ws[Workspace]
  entra[Entra ID groups] -->|SCIM / auto identity| acct[Databricks account groups]
  acct -->|ADMIN / USER assignment| ws
  ac[Access connector identity] -->|Storage Blob Data Contributor| lake[(Lake)]
```

- **Automation identities:** each environment has a plan identity and a deploy identity, connected to GitHub environments through federated credentials. No secrets are stored anywhere. The deploy jobs need reviewer approval.
- **Human access:** comes only from Entra groups synced to the Databricks account. The `account` stack gives each group ADMIN or USER access to the workspace.
- **Workload identities:** optional Entra service principals registered at account level, with USER access to their environment.
- **Data access:** Unity Catalog reaches the lake only through the access connector's user-assigned identity. The lake has no shared keys or local users.

## 5. Data and Unity Catalog

```
metastore  (account stack, one per region, shared)
└── catalog   <prefix>_<env>_<key>        storage root: managed/<key>/
    └── schema   <catalog>.<schema>
        └── volume   MANAGED   location chosen by Unity Catalog under the catalog root
                     EXTERNAL  external/<key>/<schema>/<volume>/  (or a custom path)
```

- **Storage access:** one per workspace. A storage credential (the access connector) and two external locations: `managed` (catalog roots) and `external` (external volumes and tables).
- **Isolation:** the credential, external locations and catalogs are `ISOLATED` and bound only to their workspace. A `dev` workspace can't see `prd` data, even though they share a metastore.
- **Hierarchy as data:** catalogs, schemas and volumes are declared in each environment's `unity_catalog` tfvars value. Adding one is a tfvars change, not an HCL change.
- **Ownership:** owners fall back from volume to schema to catalog to `securable_owner` (an admin group that includes the deploy identity).
- **Grants:** authoritative at every level (`databricks_grants`). Anything not in code is revoked on apply. No user gets file-level access to the `managed` location.
- **Metastore check:** before creating anything, the workspace stack checks that the workspace is attached to the expected metastore.

The current hierarchy for each environment is in the [inventory](architecture/inventory.md).

## 6. Compute governance

- **Cluster policies:** one for job clusters, one for all-purpose clusters. They enforce allowed node types, worker caps, Unity Catalog access modes, auto-termination for all-purpose clusters, an optional DBU ceiling, and forced cost tags (`environment` plus `cost_tags`).
- **SQL warehouses:** Pro, classic by default, with auto-stop. Access is set by `CAN_USE` and `CAN_MANAGE`.
- **Jobs and pipelines:** deployed by Asset Bundles using these policies. They aren't managed by this repository.

## 7. Delivery and operations

| Workflow | Trigger | What it does |
|---|---|---|
| `ci` | PR, push to `main` | `terraform fmt` and `validate` (every stack and module), tflint, shellcheck, checkov, inventory freshness |
| `deploy` | Manual (stack, target, apply?) | Plan as the plan identity → reviewer approval → re-plan, check the change set matches what was approved, apply as the deploy identity |
| `drift` | Daily | Refresh-only plan of every state; fails and lists resources changed outside Terraform |
| `unmanaged-scan` | Weekly | Lists Databricks objects created outside Terraform (UI or API) |

CI logs show only resource addresses and actions, never values. Promotion happens one environment at a time: `sbx → dev → qa → uat`. See [OPERATIONS.md](OPERATIONS.md) for runbooks.

## 8. Key decisions

| # | Decision | Why | Trade-off |
|---|---|---|---|
| D1 | Three stacks with separate state | Limits blast radius; matches who owns what (Azure vs. account vs. workspace) | Stacks must be applied in order; there are cross-stack outputs to maintain |
| D2 | One metastore per region, shared by environments | Azure allows one metastore per region; lets data be shared across environments later | Isolation relies on workspace bindings, so catalog names must be unique metastore-wide |
| D3 | Catalog per domain per environment (`<prefix>_<env>_<key>`) | Clear ownership and grants per domain | More catalogs to govern |
| D4 | Shared lake per environment, folder per catalog | Fewer Azure resources; simple network rules | No per-domain storage isolation or cost split |
| D5 | OIDC only, separate plan and deploy identities | No secrets to rotate or leak; least privilege for plan and drift | More Entra and GitHub setup |
| D6 | Authoritative grants and permissions | Code is the single source of truth for access | Manual grants are revoked; existing grants must be copied into code before import |
| D7 | Configuration in tfvars, stacks environment-agnostic | Changes are reviewable as data, and the same code runs everywhere | tfvars types must be kept in step with stack variables |
| D8 | Asset Bundles own jobs and pipelines | Application lifecycle is separate from platform lifecycle | Two tools; the boundary has to be respected (see `unmanaged-scan`) |

Record a new decision as a new row: never rewrite an old one. If a decision is reversed, mark it **superseded by Dn**.

## 9. Gaps and roadmap

Accepted gaps (each one matches a skip in `.checkov.yaml`):

- [ ] Front-end and back-end Private Link plus private DNS (blocks `prd`)
- [ ] Private endpoints for the lake (`dfs`, `blob`)
- [ ] Customer-managed keys for storage, managed services and managed disks
- [ ] Diagnostic settings to Log Analytics
- [ ] Network connectivity configuration for serverless compute
- [ ] Budget policies and alerts

Housekeeping:

- [ ] Delete `stacks/workspace/moved.tf` once every environment has been applied with the hierarchy layout
- [ ] Derive the workflow matrices (environments, regions, prefix) from `environments/` instead of hard-coding them

## 10. Change log

| Date | Change | PR |
|---|---|---|
| 2026-12-13 | Architecture document, generated inventory, agent guidance and skills | – |
| 2026-12-11 | Unity Catalog modelled as metastore → catalogs → schemas → volumes | #3 |
| 2026-12-11 | Restructured into single-purpose modules; OIDC deploy, drift and scan workflows | #2 |
| 2026-12-11 | Initial landing zone reference | #1 |
