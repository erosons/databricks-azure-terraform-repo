# databricks-uc-catalog

One Unity Catalog catalog with its schemas and volumes, workspace binding (isolated mode), owners and authoritative grants at every level. Call it once per catalog (`for_each`).

- **Managed volumes:** Unity Catalog chooses the location under the catalog's `storage_root`. Dropping the volume deletes its data.
- **External volumes:** stored at `external_volume_root` + `path` (default `<schema>/<volume>/`). Dropping the volume keeps the files.
- **Owners:** fall back from volume to schema to catalog (`owner`).

## Usage

```hcl
module "sales" {
  source               = "../../modules/databricks-uc-catalog"
  name                 = "gwd_dev_sales"
  workspace_id         = 1234567890123456
  owner                = "grp-dbx-dev-admins"
  storage_root         = "abfss://managed@stgwddev1a2b3c.dfs.core.windows.net/sales/"
  external_volume_root = "abfss://external@stgwddev1a2b3c.dfs.core.windows.net/sales/"
  grants               = { "grp-dbx-analysts" = ["USE_CATALOG", "USE_SCHEMA", "SELECT"] }

  schemas = {
    bronze = {
      volumes = {
        landing     = { type = "EXTERNAL", grants = { "grp-dbx-engineers" = ["READ_VOLUME", "WRITE_VOLUME"] } }
        checkpoints = { type = "MANAGED" }
      }
    }
    silver = {}
  }
}
```

The external locations covering `storage_root` and `external_volume_root` must exist and be bound to the workspace first (see `databricks-uc-storage`).

Inputs and outputs are documented in `variables.tf` and `outputs.tf`.
