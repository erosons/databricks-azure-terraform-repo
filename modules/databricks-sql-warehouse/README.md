# databricks-sql-warehouse

Pro SQL warehouse (classic or serverless) with auto-stop, custom tags and authoritative `CAN_USE`/`CAN_MANAGE` permissions. Serverless with a firewalled lake also needs a network connectivity configuration (not included).

## Usage

```hcl
module "warehouse" {
  source            = "../../modules/databricks-sql-warehouse"
  name              = "gwd-dev-analytics"
  cluster_size      = "2X-Small"
  can_use_groups    = ["grp-dbx-analysts"]
  can_manage_groups = ["grp-dbx-dev-admins"]
}
```

Inputs and outputs are documented in `variables.tf` and `outputs.tf`.
