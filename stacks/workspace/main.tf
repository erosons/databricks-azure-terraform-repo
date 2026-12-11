locals {
  name       = "${var.prefix}-${var.environment}"
  foundation = data.terraform_remote_state.foundation.outputs
  uc         = local.foundation.unity_catalog

  cost_tags = merge(var.cost_tags, { environment = var.environment })
}

module "unity_catalog" {
  source = "../../modules/databricks-unity-catalog"

  catalog_name                  = coalesce(var.catalog_name, replace(local.name, "-", "_"))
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
  schemas                  = var.schemas
  catalog_grants           = var.catalog_grants
  external_location_grants = var.external_location_grants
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
