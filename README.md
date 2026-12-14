# Azure Databricks Landing Zone (Terraform)

Terraform that builds and governs an Azure Databricks platform across five environments. It covers Azure networking and storage, the Unity Catalog metastore, and each workspace's catalogs, schemas, volumes, grants and compute policies. Everything is deployed through GitHub Actions with OIDC, so there are no stored secrets.

> **Status:** ready for `sbx`–`uat`. `prd` is blocked until Private Link is added. Group names and the example catalogs in `environments/` are placeholders. Not yet applied to a live tenant: start with `sbx`.

## At a glance

| | |
|---|---|
| **Builds** | Per environment: resource group, VNet + NAT, firewalled ADLS Gen2 lake, access connector, VNet-injected workspace. Per region: Unity Catalog metastore and workspace access. Per workspace: storage credential, external locations, catalogs → schemas → volumes, grants, cluster policies, SQL warehouses |
| **Environments** | `sbx` · `dev` · `qa` · `uat` · `prd`, one workspace each, sharing one metastore per region |
| **Configured in** | `environments/` only: one tfvars file per stack and environment, no secrets |
| **Deployed by** | `deploy` workflow: plan → reviewer approval → verified apply |
| **Watched by** | `drift` (daily) and `unmanaged-scan` (weekly) |
| **Docs** | [Architecture](docs/ARCHITECTURE.md) · [Inventory](docs/architecture/inventory.md) · [Setup](docs/SETUP.md) · [Operations](docs/OPERATIONS.md) · [For AI agents](AGENTS.md) |

## The platform in one picture

```mermaid
flowchart LR
  subgraph per_env["Per environment ×5"]
    direction TB
    F["foundation<br/>VNet · lake · access connector · workspace"]
    W["workspace<br/>catalogs → schemas → volumes<br/>grants · policies · warehouses"]
  end
  A["account (per region)<br/>metastore · workspace access"]
  F -->|outputs| A
  A -->|metastore| W
  F -->|outputs| W
  GH["GitHub Actions<br/>(OIDC)"] -.->|deploy| F & A & W
```

There are three Terraform stacks, each with its own state, applied in order: **foundation → account → workspace**. The [architecture document](docs/ARCHITECTURE.md) explains each layer and the decisions behind it.

## Where do I change…?

| I want to… | Edit | Then deploy |
|---|---|---|
| Add a catalog, schema or volume | `environments/<env>/workspace.tfvars` → `unity_catalog` | `workspace` / `<env>` |
| Grant a group access to data | `environments/<env>/workspace.tfvars` → `grants` at catalog, schema or volume level | `workspace` / `<env>` |
| Add a cluster policy or SQL warehouse | `environments/<env>/workspace.tfvars` → `cluster_policies` / `sql_warehouses` | `workspace` / `<env>` |
| Give a group access to a workspace | `environments/account/<region>.tfvars` → `environments.<env>` | `account` / `<region>` |
| Change the network, lake replication or tags | `environments/<env>/foundation.tfvars` | `foundation` / `<env>` |
| Add an environment | Copy an `environments/<env>/` folder, then add the environment to the account tfvars and workflow matrices | all three, in order |
| Add a new kind of resource | New module under `modules/`, called from the stack that owns it | see [OPERATIONS.md](docs/OPERATIONS.md#adding-resources) |

Every change goes through a PR, then CI checks it, then you run **Actions → deploy** for each environment. Update the docs in the same PR: `python scripts/docs/generate_inventory.py` regenerates the inventory, and CI fails if you forget.

## Repository map

```
environments/   what to build (all configuration; one folder per environment + account/)
stacks/         how environments are wired: foundation · account · workspace (providers, state, module calls)
modules/        reusable building blocks (azure-* and databricks-*), no provider config
scripts/        tf.sh (one entry point for every Terraform command), plan-report.sh, docs/ generator
discovery/      finds Databricks objects created outside Terraform
.github/        CI, deploy, drift and scan workflows
docs/           architecture, generated inventory, setup and operations runbooks
.claude/skills/ step-by-step guides for AI agents (navigate, change, document)
```

**State keys:** `<env>/foundation.tfstate`, `<env>/workspace.tfstate`, `account/<region>.tfstate`.

## Getting started

1. Do the one-time setup in [docs/SETUP.md](docs/SETUP.md): state storage, Entra identities with federated credentials, GitHub environments and variables.
2. Replace the placeholders in `environments/`: the `grp-dbx-*` groups, the example catalogs and the `gwd` prefix.
3. Deploy `sbx` in order: **foundation → account → workspace**. Then repeat for `dev`, `qa` and `uat`, adding each environment to `environments/account/<region>.tfvars` before its account deploy.

To run locally (read-only plans):

```bash
az login
export TF_STATE_RESOURCE_GROUP=rg-tfstate TF_STATE_STORAGE_ACCOUNT=sttfstate TF_STATE_CONTAINER=tfstate
scripts/tf.sh foundation sbx init
scripts/tf.sh foundation sbx plan
```

## Security defaults

- **Credentials:** OIDC everywhere, no stored secrets. Separate plan and deploy identities, and deploys need reviewer approval and match the approved plan exactly.
- **Network and lake:** the lake firewall defaults to Deny, with no shared keys or local users. Cluster nodes have no public IPs, and outbound traffic uses a NAT gateway.
- **Unity Catalog:** objects are isolated per workspace, owned by groups, and governed by authoritative grants. No one gets file-level access to managed storage.
- **CI logs:** show resource addresses only, never values or state.

Accepted gaps and the roadmap are in [ARCHITECTURE.md §9](docs/ARCHITECTURE.md#9-gaps-and-roadmap).
