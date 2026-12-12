# State moves from the single-catalog layout (module "unity_catalog") to the
# hierarchy layout (modules "uc_storage" + "uc_catalog"). They are no-ops where
# nothing has been deployed yet. Remove this file once every environment has
# been applied with the new layout.

# Storage credential and external locations keep their names: move, don't recreate.
moved {
  from = module.unity_catalog.databricks_storage_credential.this
  to   = module.uc_storage.databricks_storage_credential.this
}

moved {
  from = module.unity_catalog.databricks_workspace_binding.credential
  to   = module.uc_storage.databricks_workspace_binding.credential
}

moved {
  from = module.unity_catalog.databricks_external_location.this
  to   = module.uc_storage.databricks_external_location.this
}

moved {
  from = module.unity_catalog.databricks_workspace_binding.external_location
  to   = module.uc_storage.databricks_workspace_binding.external_location
}

moved {
  from = module.unity_catalog.databricks_grants.external_location
  to   = module.uc_storage.databricks_grants.external_location
}

# The old environment catalog (e.g. gwd_dev). If it already exists and holds
# data, keep it by adding this entry to unity_catalog.catalogs:
#
#   legacy = { name = "gwd_<env>", managed_path = "", schemas = { bronze = {}, silver = {}, gold = {} } }
#
# and uncomment the blocks below. Without them, Terraform plans to replace the catalog.
#
# moved {
#   from = module.unity_catalog.databricks_catalog.this
#   to   = module.uc_catalog["legacy"].databricks_catalog.this
# }
#
# moved {
#   from = module.unity_catalog.databricks_workspace_binding.catalog
#   to   = module.uc_catalog["legacy"].databricks_workspace_binding.catalog
# }
#
# moved {
#   from = module.unity_catalog.databricks_schema.this
#   to   = module.uc_catalog["legacy"].databricks_schema.this
# }
#
# moved {
#   from = module.unity_catalog.databricks_grants.catalog
#   to   = module.uc_catalog["legacy"].databricks_grants.catalog
# }
#
# moved {
#   from = module.unity_catalog.databricks_grants.schema
#   to   = module.uc_catalog["legacy"].databricks_grants.schema
# }
