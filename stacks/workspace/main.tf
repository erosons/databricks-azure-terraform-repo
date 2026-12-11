locals {
  name       = "${var.prefix}-${var.environment}"
  foundation = data.terraform_remote_state.foundation.outputs
  uc         = local.foundation.unity_catalog

  cost_tags = merge(var.cost_tags, { environment = var.environment })

  # Managed root per catalog. coalesce() is avoided on purpose: it treats "" as empty.
  catalog_managed_path = {
    for k, c in var.unity_catalog.catalogs : k => trimsuffix(c.managed_path == null ? k : c.managed_path, "/")
  }
  catalog_roots = {
    for k, p in local.catalog_managed_path :
    k => p == "" ? module.uc_storage.external_location_urls["managed"] : "${module.uc_storage.external_location_urls["managed"]}${p}/"
  }
}

# ------------------------------------------------------------- Unity Catalog
# metastore (account stack) -> credential + external locations -> catalogs -> schemas -> volumes

module "uc_storage" {
  source = "../../modules/databricks-uc-storage"

  workspace_id                  = local.foundation.workspace.id
  owner                         = var.securable_owner
  access_connector_id           = local.uc.access_connector_id
  managed_identity_id           = local.uc.managed_identity_id
  storage_credential_name       = "sc-${local.name}"
  external_location_name_prefix = "el-${local.name}"
  external_locations = {
    managed  = local.uc.container_urls["managed"]
    external = local.uc.container_urls["external"]
  }
  external_location_grants = var.external_location_grants

  depends_on = [terraform_data.metastore_guard]
}

module "uc_catalog" {
  source   = "../../modules/databricks-uc-catalog"
  for_each = var.unity_catalog.catalogs

  name         = coalesce(each.value.name, "${replace(local.name, "-", "_")}_${each.key}")
  comment      = each.value.comment
  owner        = each.value.owner != null ? each.value.owner : var.securable_owner
  workspace_id = local.foundation.workspace.id
  grants       = each.value.grants
  schemas      = each.value.schemas

  # Each catalog gets its own folder in the managed container ("" = container root).
  storage_root         = local.catalog_roots[each.key]
  external_volume_root = "${module.uc_storage.external_location_urls["external"]}${each.key}/"
}

module "cluster_policy" {
  source   = "../../modules/databricks-cluster-policy"
  for_each = var.cluster_policies

  name                        = "${local.name}-${each.key}"
  cluster_type                = each.value.cluster_type
  allowed_node_types          = each.value.allowed_node_types
  max_workers                 = each.value.max_workers
  max_autotermination_minutes = each.value.max_autotermination_minutes
  max_dbu_per_hour            = each.value.max_dbu_per_hour
  required_tags               = local.cost_tags
  can_use_groups              = each.value.can_use_groups
}

module "sql_warehouse" {
  source   = "../../modules/databricks-sql-warehouse"
  for_each = var.sql_warehouses

  name              = "${local.name}-${each.key}"
  cluster_size      = each.value.cluster_size
  max_num_clusters  = each.value.max_num_clusters
  auto_stop_mins    = each.value.auto_stop_mins
  serverless        = each.value.serverless
  tags              = local.cost_tags
  can_use_groups    = each.value.can_use_groups
  can_manage_groups = each.value.can_manage_groups
}
