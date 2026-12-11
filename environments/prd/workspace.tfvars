environment = "prd"
prefix      = "gwd"

# Group names are placeholders: replace with your account-level (Entra-synced) groups.
# The deploying identity must be a member of securable_owner.
securable_owner = "grp-dbx-prd-admins"

schemas = {
  bronze = { comment = "Raw ingested data." }
  silver = { comment = "Cleaned and conformed data." }
  gold   = { comment = "Business-level aggregates." }
}

catalog_grants = {
  "grp-dbx-engineers" = ["USE_CATALOG", "USE_SCHEMA", "SELECT"]
  "grp-dbx-analysts"  = ["USE_CATALOG", "USE_SCHEMA", "SELECT"]
  # Production writes come from the workload service principal, not from people:
  # "<workload-sp-application-id>" = ["USE_CATALOG", "USE_SCHEMA", "SELECT", "MODIFY", "CREATE_TABLE"]
}

external_location_grants = {
  external = {
    "grp-dbx-engineers" = ["READ_FILES", "CREATE_EXTERNAL_TABLE", "CREATE_EXTERNAL_VOLUME"]
  }
}

cluster_policies = {
  jobs = {
    cluster_type       = "job"
    allowed_node_types = ["Standard_D4ds_v5", "Standard_D8ds_v5"]
    max_workers        = 8
    can_use_groups     = ["grp-dbx-engineers"]
  }
  interactive = {
    cluster_type                = "all-purpose"
    allowed_node_types          = ["Standard_D4ds_v5"]
    max_workers                 = 2
    max_autotermination_minutes = 60
    can_use_groups              = ["grp-dbx-engineers"]
  }
}

sql_warehouses = {
  analytics = {
    cluster_size      = "Small"
    max_num_clusters  = 2
    auto_stop_mins    = 15
    can_use_groups    = ["grp-dbx-analysts", "grp-dbx-engineers"]
    can_manage_groups = ["grp-dbx-prd-admins"]
  }
}

cost_tags = {
  cost_center = "data-platform"
}
