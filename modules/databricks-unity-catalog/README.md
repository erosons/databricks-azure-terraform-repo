# databricks-unity-catalog

One environment's Unity Catalog footprint: a storage credential, external locations, a catalog (managed root on one of them), schemas, workspace bindings (isolated mode) and authoritative grants. Use with a workspace-level Databricks provider. The metastore must already be assigned to the workspace.

> If `owner` is set, the deploying identity must belong to that group. `databricks_grants` revokes privileges not listed.

## Usage

```hcl
module "unity_catalog" {
  source                        = "../../modules/databricks-unity-catalog"
  catalog_name                  = "gwd_dev"
  workspace_id                  = 1234567890123456
  owner                         = "grp-dbx-dev-admins"
  access_connector_id           = "/subscriptions/.../accessConnectors/dbac-gwd-dev"
  managed_identity_id           = "/subscriptions/.../userAssignedIdentities/id-gwd-dev-uc"
  storage_credential_name       = "sc-gwd-dev"
  external_location_name_prefix = "el-gwd-dev"
  external_locations = {
    managed  = "abfss://managed@stgwddev1a2b3c.dfs.core.windows.net/"
    external = "abfss://external@stgwddev1a2b3c.dfs.core.windows.net/"
  }
  schemas        = { bronze = {}, silver = {}, gold = {} }
  catalog_grants = { "grp-dbx-analysts" = ["USE_CATALOG", "USE_SCHEMA", "SELECT"] }
}
```

Inputs and outputs are documented in `variables.tf` and `outputs.tf`.
