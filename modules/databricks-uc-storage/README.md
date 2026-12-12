# databricks-uc-storage

Storage access for one workspace's Unity Catalog objects: a storage credential backed by the Azure access connector, external locations (for example `managed` and `external`), workspace bindings for isolated mode, and authoritative grants for each location. Create it once per workspace and pass `external_location_urls` to `databricks-uc-catalog`.

## Usage

```hcl
module "uc_storage" {
  source                        = "../../modules/databricks-uc-storage"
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
}
```

`external_location_urls` becomes available only after the locations are bound to the workspace, so catalogs and volumes that use it are created in the right order.

Inputs and outputs are documented in `variables.tf` and `outputs.tf`.
