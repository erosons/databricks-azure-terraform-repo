---
name: platform-change
description: Make a safe change to the Azure Databricks platform defined in this repo - add or change catalogs, schemas, volumes, grants, cluster policies, SQL warehouses, workspace access, environments or modules, or rename resources without data loss. Use before editing any .tf or .tfvars file.
---

# Changing the platform safely

Every change follows the same five steps: **classify → edit → protect → verify → document**. You prepare a PR; a human deploys it through the `deploy` workflow. Never apply anything yourself.

## 1. Classify the change

| Change | Files | Stack to deploy | Risk |
|---|---|---|---|
| Catalog, schema or volume added | `environments/<env>/workspace.tfvars` → `unity_catalog` | workspace | Low |
| Grant added | Same tfvars, `grants` at the right level | workspace | Low |
| **Grant or principal removed** | Same | workspace | **Access revoked on apply.** Say so in the PR |
| **Catalog, schema or volume removed or renamed** | Same | workspace | **Data loss.** Managed volumes delete their files. Needs explicit human confirmation |
| Cluster policy or warehouse | `workspace.tfvars` → `cluster_policies` / `sql_warehouses` | workspace | Low; a policy change affects running clusters at their next restart |
| Workspace group access | `environments/account/<region>.tfvars` | account | Medium: affects who can log in |
| Network, lake, workspace settings | `environments/<env>/foundation.tfvars` | foundation | **High**: many settings force replacement (VNet, subnets, lake name) |
| New environment | New `environments/<env>/` + account tfvars + workflow matrices + `scripts/tf.sh` and stack validations if the name is new | all, in order | Medium |
| New kind of resource | New module + stack wiring + CI matrix | the owning stack | Medium |

Repeat a change for every environment that needs it. Promotion order is `sbx → dev → qa → uat → prd`. Unless asked, change lower environments first and leave `prd` for a follow-up.

## 2. Edit: recipes

**Catalog with a schema and volumes** (`environments/<env>/workspace.tfvars`):

```hcl
unity_catalog = {
  metastore_id = null
  catalogs = {
    marketing = {                                  # becomes <prefix>_<env>_marketing, root managed/marketing/
      comment = "Marketing domain."
      grants  = { "grp-dbx-analysts" = ["USE_CATALOG", "USE_SCHEMA", "SELECT"] }
      schemas = {
        raw = {
          volumes = {
            drops = { type = "EXTERNAL" }          # external/marketing/raw/drops/
            tmp   = { type = "MANAGED" }
            feed  = { type = "EXTERNAL", path = "vendor-x/feed" }  # custom: external/marketing/vendor-x/feed/
          }
        }
      }
    }
  }
}
```

Rules enforced by validation:
- Catalog keys use `[a-z][a-z0-9_]*`.
- Volume `type` is `MANAGED` or `EXTERNAL`.
- `path` is only allowed on external volumes. It must be relative, with no leading `/` and no `..`.

Valid privileges:
- **Catalog:** `USE_CATALOG`, `USE_SCHEMA`, `SELECT`, `MODIFY`, `CREATE_SCHEMA`, `CREATE_TABLE`, `CREATE_VOLUME`, `READ_VOLUME`, `WRITE_VOLUME`, `ALL_PRIVILEGES`, …
- **Volume:** `READ_VOLUME`, `WRITE_VOLUME`.

**Workspace access:** add groups to `environments.<env>.workspace_admin_groups` or `workspace_user_groups` in the account tfvars. The groups must already exist at Databricks account level.

**New module:**
1. Create `modules/<azure|databricks>-<thing>/` with `main.tf`, `variables.tf` (typed and described), `outputs.tf`, `versions.tf` and `README.md`. In `versions.tf`, copy a sibling module's version constraints: a minimum version capped below the next major, and no provider block.
2. Call the module from the stack that owns that lifecycle, and expose its settings as a map variable in the stack and the tfvars.
3. Add the module directory to the `validate` matrix in `.github/workflows/ci.yml`.

## 3. Protect: no accidental destroy

- **Renaming a map key** (catalog, schema, volume, policy, warehouse) changes the resource address. Add a `moved` block in `stacks/<stack>/moved.tf`:
  ```hcl
  moved {
    from = module.uc_catalog["sales"]
    to   = module.uc_catalog["commercial"]
  }
  ```
  A key rename also changes derived names (catalog `<prefix>_<env>_<key>`, root `managed/<key>/`). A changed name or path still forces replacement, so to rename the key only, pin the old values: `name = "<old full name>"` and `managed_path = "<old key>"`.
- **Moving resources between modules:** also a `moved` block. Look at `stacks/workspace/moved.tf` for examples.
- **Removing anything** that holds data: stop and ask a human. Mention `force_destroy = false` (the default), which makes a non-empty catalog or schema fail to delete rather than lose data.

## 4. Verify

Run the commands under "Verify before you finish" in `AGENTS.md`. If credentials exist, also run a read-only plan:

```bash
scripts/tf.sh <stack> <env> init && scripts/tf.sh <stack> <env> plan
```

Check that the plan shows no unexpected `destroy` or `replace`. In the PR, list every delete or replace and every revoked grant.

## 5. Document

Follow the `platform-docs` skill. At minimum, regenerate the inventory and add a change-log row to `docs/ARCHITECTURE.md`.

## PR checklist

- [ ] Configuration changed only in `environments/` (or a module/stack change justified in the description)
- [ ] `moved` blocks for every rename; no unintended destroy or replace
- [ ] Revoked grants or access listed explicitly
- [ ] `fmt`, `validate` and the inventory check pass
- [ ] Docs updated (`platform-docs`)
- [ ] Deploy order stated (stack, then environments)
