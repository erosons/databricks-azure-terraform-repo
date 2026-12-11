locals {
  isolation_mode = var.isolated ? "ISOLATION_MODE_ISOLATED" : "ISOLATION_MODE_OPEN"
}

# ---------------------------------------------------------------- credential

resource "databricks_storage_credential" "this" {
  name           = var.storage_credential_name
  owner          = var.owner
  isolation_mode = local.isolation_mode
  comment        = "Managed by Terraform."

  azure_managed_identity {
    access_connector_id = var.access_connector_id
    managed_identity_id = var.managed_identity_id
  }
}

resource "databricks_workspace_binding" "credential" {
  count = var.isolated ? 1 : 0

  securable_name = databricks_storage_credential.this.name
  securable_type = "storage_credential"
  workspace_id   = var.workspace_id
}

# --------------------------------------------------------- external locations

resource "databricks_external_location" "this" {
  for_each = var.external_locations

  name            = "${var.external_location_name_prefix}-${each.key}"
  url             = each.value
  credential_name = databricks_storage_credential.this.name
  owner           = var.owner
  isolation_mode  = local.isolation_mode
  comment         = "Managed by Terraform."

  depends_on = [databricks_workspace_binding.credential]
}

resource "databricks_workspace_binding" "external_location" {
  for_each = var.isolated ? databricks_external_location.this : {}

  securable_name = each.value.name
  securable_type = "external_location"
  workspace_id   = var.workspace_id
}

# ---------------------------------------------------------------------- grants
# Authoritative per external location: privileges not listed are revoked.

resource "databricks_grants" "external_location" {
  for_each = { for k, g in var.external_location_grants : k => g if length(g) > 0 }

  external_location = databricks_external_location.this[each.key].name

  dynamic "grant" {
    for_each = each.value
    content {
      principal  = grant.key
      privileges = grant.value
    }
  }
}
