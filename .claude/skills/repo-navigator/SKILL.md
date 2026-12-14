---
name: repo-navigator
description: Find your way around this Azure Databricks Terraform repo. Use it to answer where something is defined, what an environment contains, which state or resource address holds an object, or how a tfvars value flows to an Azure or Databricks resource.
---

# Navigating the repository

Answer from the code. Don't guess. Every answer should name the file (and line, where it helps) that it comes from.

## 1. Fastest route to common answers

| Question | Look here first |
|---|---|
| What does environment X contain? | `docs/architecture/inventory.md` (generated from tfvars), then `environments/<env>/*.tfvars` |
| Why is it built this way? | `docs/ARCHITECTURE.md` §8 Key decisions |
| Which catalogs, schemas or volumes exist in X? | `environments/<env>/workspace.tfvars` → `unity_catalog.catalogs` |
| Who can access data Y? | Grants in the same tfvars (catalog → schema → volume), and `external_location_grants` |
| Who can log into workspace X? | `environments/account/<region>.tfvars` → `environments.<env>` |
| Network ranges, replication, public access | `environments/<env>/foundation.tfvars` |
| How is a name built? | `locals` in `stacks/<stack>/main.tf`, plus the module that creates the resource |
| How is the platform deployed or monitored? | `.github/workflows/` and `docs/OPERATIONS.md` |

## 2. How configuration flows

```
environments/<env>/<stack>.tfvars        values (the only per-environment input)
        │  scripts/tf.sh <stack> <env> … picks the tfvars file and state key
        ▼
stacks/<stack>/variables.tf              types, defaults, validation
stacks/<stack>/main.tf                   locals (naming), module calls
        │  terraform_remote_state reads earlier stacks' outputs
        ▼
modules/<module>/main.tf                 resources
```

To trace a value, search for the tfvars key in `stacks/<stack>/main.tf`, follow it into the module input, then into the resource argument. Example: `unity_catalog.catalogs.sales.schemas.bronze.volumes.landing` → `module.uc_catalog["sales"]` (`stacks/workspace/main.tf`) → `local.volumes["bronze.landing"]` → `databricks_volume.this["bronze.landing"]` (`modules/databricks-uc-catalog/main.tf`).

## 3. Stacks, state and cross-stack data

| Stack | State key | Reads | Key outputs |
|---|---|---|---|
| `foundation` | `<env>/foundation.tfstate` | – | `workspace{id,resource_id,url}`, `unity_catalog{access_connector_id,managed_identity_id,container_urls}`, `location` |
| `account` | `account/<region>.tfstate` | every listed env's foundation | `metastore_id`, `workspace_ids` |
| `workspace` | `<env>/workspace.tfstate` | its foundation, the regional account state | `unity_catalog`, `cluster_policy_ids`, `sql_warehouse_ids` |

The foundation outputs are a contract: renaming one breaks `account` and `workspace`.

## 4. Resource address patterns

| Object | Address |
|---|---|
| Catalog `<key>` | `module.uc_catalog["<key>"].databricks_catalog.this` |
| Schema | `module.uc_catalog["<key>"].databricks_schema.this["<schema>"]` |
| Volume | `module.uc_catalog["<key>"].databricks_volume.this["<schema>.<volume>"]` |
| Grants | `module.uc_catalog["<key>"].databricks_grants.{catalog[0] \| schema["<s>"] \| volume["<s>.<v>"]}` |
| Credential / external location | `module.uc_storage.databricks_storage_credential.this` / `.databricks_external_location.this["managed"\|"external"]` |
| Cluster policy / warehouse | `module.cluster_policy["<key>"].databricks_cluster_policy.this` / `module.sql_warehouse["<key>"].databricks_sql_endpoint.this` |
| Workspace | `module.workspace.azurerm_databricks_workspace.this` (foundation) |
| Metastore assignment | `databricks_metastore_assignment.this["<env>"]` (account) |

## 5. Useful searches

```bash
grep -rn "<name or key>" environments stacks modules   # where a name or key is used
grep -rn 'resource "databricks_' modules               # what each module creates
ls modules/*/README.md                                  # module purposes and examples
```

`stacks/workspace/moved.tf` holds historic address moves. Don't treat its old addresses (`module.unity_catalog…`) as current.

## 6. Live state (only if asked and credentials exist)

The inventory is the as-designed view. To see what is actually deployed, run read-only commands:

```bash
scripts/tf.sh workspace <env> init
terraform -chdir=stacks/workspace state list
terraform -chdir=stacks/workspace output -json unity_catalog
```

Never paste state values into files or PRs.
