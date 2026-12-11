data "terraform_remote_state" "foundation" {
  for_each = var.environments

  backend = "azurerm"
  config = merge(var.state_backend, {
    key              = "${each.key}/foundation.tfstate"
    use_azuread_auth = true
  })
}

locals {
  workspace_ids = { for env, s in data.terraform_remote_state.foundation : env => s.outputs.workspace.id }
  metastore_id  = coalesce(var.existing_metastore_id, try(databricks_metastore.this[0].id, null))

  group_assignments = merge(
    { for a in flatten([
      for env, cfg in var.environments : [
        for g in cfg.workspace_admin_groups : { key = "${env}/${g}", env = env, group = g, permission = "ADMIN" }
      ]
    ]) : a.key => a },
    { for a in flatten([
      for env, cfg in var.environments : [
        for g in cfg.workspace_user_groups : { key = "${env}/${g}", env = env, group = g, permission = "USER" }
        if !contains(cfg.workspace_admin_groups, g)
      ]
    ]) : a.key => a },
  )

  workload_principals = { for env, cfg in var.environments : env => cfg.workload_application_id if cfg.workload_application_id != null }
}

# ------------------------------------------------------------------ metastore

resource "databricks_metastore" "this" {
  count = var.existing_metastore_id == null ? 1 : 0

  name          = "metastore-${var.region}"
  region        = var.region
  owner         = var.metastore_owner
  force_destroy = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "databricks_metastore_assignment" "this" {
  for_each = local.workspace_ids

  workspace_id = each.value
  metastore_id = local.metastore_id
}

# --------------------------------------------------------- workspace access

data "databricks_group" "this" {
  for_each = toset([for a in values(local.group_assignments) : a.group])

  display_name = each.value
}

resource "databricks_mws_permission_assignment" "group" {
  for_each = local.group_assignments

  workspace_id = local.workspace_ids[each.value.env]
  principal_id = data.databricks_group.this[each.value.group].id
  permissions  = [each.value.permission]

  depends_on = [databricks_metastore_assignment.this]
}

resource "databricks_service_principal" "workload" {
  for_each = local.workload_principals

  application_id = each.value
  display_name   = "sp-workload-${each.key}"
}

resource "databricks_mws_permission_assignment" "workload" {
  for_each = databricks_service_principal.workload

  workspace_id = local.workspace_ids[each.key]
  principal_id = each.value.id
  permissions  = ["USER"]

  depends_on = [databricks_metastore_assignment.this]
}
