# Operations

## Deploying a change

1. Change HCL or `environments/*.tfvars` in a branch. Update the docs in the same branch: run `python scripts/docs/generate_inventory.py`, and edit the affected sections of [ARCHITECTURE.md](ARCHITECTURE.md) (the `platform-docs` skill lists which). Open a PR and wait for `ci` to pass.
2. Merge to `main`.
3. Go to **Actions → deploy**, pick the stack and target, tick **apply**, and run it.
4. Read the plan summary on the run page. An approver on the GitHub environment approves the apply job.
5. Apply re-plans and stops if anything changed since the approved plan.

Promote `sbx → dev → qa → uat`, one environment per run.

To see the full plan with attribute values, run it locally. CI deliberately shows only addresses and actions:

```bash
scripts/tf.sh workspace dev init
scripts/tf.sh workspace dev plan
```

## Bringing existing (UI-created) resources under Terraform

1. **Find them.** The weekly `unmanaged-scan` job lists them in its summary. To check one workspace now:
   ```bash
   export DATABRICKS_HOST=https://adb-xxxx.azuredatabricks.net   # az login first
   scripts/tf.sh workspace dev init
   terraform -chdir=stacks/workspace show -json \
     | jq -r '.. | .resources? // empty | .[] | select(.mode=="managed") | .values.id // empty' > /tmp/ids.txt
   python discovery/find_unmanaged.py --managed-ids /tmp/ids.txt --prefix gwd
   ```
2. **Decide who owns it.** It might be owned by another state, an Asset Bundle, or nobody. Never import into two states.
3. **Add an import block** in the owning stack, e.g. `stacks/workspace/imports.tf`:
   ```hcl
   import {
     to = module.sql_warehouse["adhoc"].databricks_sql_endpoint.this
     id = "1234567890abcdef"
   }
   ```
   Add the matching entry to tfvars (here, `sql_warehouses.adhoc`), so the module produces the resource.
4. **Plan locally** until it shows `N to import, 0 to add, 0 to change, 0 to destroy`. Adjust tfvars until the planned configuration matches the live one.
5. **Deploy through the workflow.** The summary shows the `import` actions. After apply, delete `imports.tf`.

Common import IDs: cluster policy and warehouse = their ID. Catalog, external location and storage credential = name. Schema = `catalog.schema`. Volume = `catalog.schema.volume`. Grants = `catalog/<name>`, `schema/<catalog.schema>`, `volume/<catalog.schema.volume>`, `external_location/<name>`.

Example addresses: `module.uc_catalog["sales"].databricks_volume.this["bronze.landing"]`, `module.uc_catalog["sales"].databricks_schema.this["bronze"]`.

> `databricks_grants` and `databricks_permissions` are **authoritative**: on the first apply, they remove every privilege not listed. Before importing grants, run `SHOW GRANTS ON CATALOG <name>` and copy the grants you want to keep into tfvars.

## Migrating from the single-catalog layout

Before this change, each environment had one catalog (`gwd_<env>`) rooted at the whole `managed` container. `stacks/workspace/moved.tf` moves the storage credential and external locations automatically. For the old catalog:

- **Nothing deployed yet, or the catalog is empty:** do nothing. The plan replaces it with the new catalogs.
- **The catalog holds data:** add `legacy = { name = "gwd_<env>", managed_path = "", schemas = { bronze = {}, silver = {}, gold = {} } }` to `unity_catalog.catalogs`, and uncomment the catalog `moved` blocks in `stacks/workspace/moved.tf`. Plan locally until the catalog shows as moved, not replaced.

Delete `moved.tf` once every environment has been applied.

## Drift

`drift.yml` runs a refresh-only plan for every state each day. When it finds drift, the job fails and its summary lists the affected resources. What to do next:

| Situation | Action |
|---|---|
| Unauthorised UI change | Run **deploy** for that stack. Terraform puts the code's configuration back |
| Approved change made in the UI | Update tfvars/HCL to match, then deploy (the plan should be a no-op) |
| Resource deleted outside Terraform | Investigate. Then deploy (recreates it) or remove it from code |
| Check failed (exit 1) | Usually identity, role or firewall. Run the same plan locally |

Drift detection only covers resources in state. The `unmanaged-scan` job covers everything else.

## Adding resources

- **A catalog, schema or volume:** add a key under `unity_catalog.catalogs` in the environment's `workspace.tfvars`. No HCL changes. Catalog keys become `<prefix>_<env>_<key>`. External volumes default to `<key>/<schema>/<volume>/` in the `external` container; use `path` for a custom folder.
- **More of something else that already exists** (a warehouse or policy): add an entry to the environment's `workspace.tfvars`. No HCL changes.
- **A new kind of resource:** add a module under `modules/<cloud>-<thing>/` with `main.tf`, `variables.tf`, `outputs.tf` and `versions.tf` (minimum provider versions only, no provider blocks). Call it from the stack that owns that lifecycle, add the directory to the `validate` matrix in `ci.yml`, and expose its settings as a map variable in tfvars.
- **Moving a resource between modules or addresses:** use a `moved {}` block in the same PR. Never delete and recreate.
- **Jobs and pipelines:** deploy them with Databricks Asset Bundles, not this repo. Use the cluster policy IDs from `terraform output cluster_policy_ids`.

## Troubleshooting

| Symptom | Cause / fix |
|---|---|
| `403 This request is not authorized` on the lake from CI | The storage firewall blocks the runner during refresh. Add the runner egress IP to `storage_allowed_ip_rules`, or use a self-hosted runner in a peered VNet |
| `AADSTS700213: No matching federated identity record` | The federated credential's subject doesn't match the GitHub environment name |
| `cannot read Unity Catalog ... PERMISSION_DENIED` after the first apply | `securable_owner` is set but the deploy identity isn't a member of that group |
| `metastore ... already exists in region` | Set `existing_metastore_id` (Azure allows one metastore per region) |
| `Workspace … is attached to metastore X, expected Y` | The metastore check failed. Fix `unity_catalog.metastore_id`, or the metastore assignment in the account stack |
| Workspace stack can't connect to `prd` | Expected until Private Link is implemented (see README roadmap) |
