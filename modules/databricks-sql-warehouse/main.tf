resource "databricks_sql_endpoint" "this" {
  name                      = var.name
  cluster_size              = var.cluster_size
  min_num_clusters          = var.min_num_clusters
  max_num_clusters          = var.max_num_clusters
  auto_stop_mins            = var.auto_stop_mins
  warehouse_type            = "PRO"
  enable_serverless_compute = var.serverless
  spot_instance_policy      = var.serverless ? null : "COST_OPTIMIZED"

  dynamic "tags" {
    for_each = length(var.tags) > 0 ? [1] : []
    content {
      dynamic "custom_tags" {
        for_each = var.tags
        content {
          key   = custom_tags.key
          value = custom_tags.value
        }
      }
    }
  }
}

resource "databricks_permissions" "this" {
  count = length(var.can_use_groups) + length(var.can_manage_groups) > 0 ? 1 : 0

  sql_endpoint_id = databricks_sql_endpoint.this.id

  dynamic "access_control" {
    for_each = toset(var.can_use_groups)
    content {
      group_name       = access_control.value
      permission_level = "CAN_USE"
    }
  }

  dynamic "access_control" {
    for_each = toset(var.can_manage_groups)
    content {
      group_name       = access_control.value
      permission_level = "CAN_MANAGE"
    }
  }
}
