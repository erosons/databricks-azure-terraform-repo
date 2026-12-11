locals {
  node_types = {
    "node_type_id"        = { type = "allowlist", values = var.allowed_node_types, defaultValue = var.allowed_node_types[0] }
    "driver_node_type_id" = { type = "allowlist", values = var.allowed_node_types, defaultValue = var.allowed_node_types[0] }
  }

  sizing = {
    "num_workers"           = { type = "range", maxValue = var.max_workers }
    "autoscale.max_workers" = { type = "range", maxValue = var.max_workers }
  }

  runtime = {
    "spark_version"      = { type = "unlimited", defaultValue = var.default_spark_version }
    "data_security_mode" = { type = "allowlist", values = var.allowed_data_security_modes, defaultValue = var.allowed_data_security_modes[0] }
    "cluster_type"       = { type = "fixed", value = var.cluster_type }
  }

  # Auto-termination only applies to all-purpose clusters.
  termination = var.cluster_type == "all-purpose" ? {
    "autotermination_minutes" = { type = "range", minValue = 10, maxValue = var.max_autotermination_minutes, defaultValue = min(30, var.max_autotermination_minutes) }
  } : {}

  cost = var.max_dbu_per_hour == null ? {} : {
    "dbus_per_hour" = { type = "range", maxValue = var.max_dbu_per_hour }
  }

  tags = { for k, v in var.required_tags : "custom_tags.${k}" => { type = "fixed", value = v } }

  definition = merge(local.node_types, local.sizing, local.runtime, local.termination, local.cost, local.tags, var.definition_overrides)
}

resource "databricks_cluster_policy" "this" {
  name        = var.name
  description = var.description
  definition  = jsonencode(local.definition)
}

resource "databricks_permissions" "this" {
  count = length(var.can_use_groups) > 0 ? 1 : 0

  cluster_policy_id = databricks_cluster_policy.this.id

  dynamic "access_control" {
    for_each = toset(var.can_use_groups)
    content {
      group_name       = access_control.value
      permission_level = "CAN_USE"
    }
  }
}
