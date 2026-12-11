locals {
  isolation_mode = var.isolated ? "ISOLATION_MODE_ISOLATED" : "ISOLATION_MODE_OPEN"
}

# ---------------------------------------------------------------- credential

resource "databricks_storage_credential" "this" {
  name           = var.storage_credential_name
  owner          = var.owner
  isolation_mode = local.isolation_mode
  comment        = "Managed by Terraform. Access connector for ${var.catalog_name}."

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

# ------------------------------------------------------------ catalog/schemas

resource "databricks_catalog" "this" {
  name           = var.catalog_name
  storage_root   = var.external_locations[var.managed_location_key]
  owner          = var.owner
  isolation_mode = var.isolated ? "ISOLATED" : "OPEN"
  comment        = var.catalog_comment

  depends_on = [databricks_workspace_binding.external_location]
}

resource "databricks_workspace_binding" "catalog" {
  count = var.isolated ? 1 : 0

  securable_name = databricks_catalog.this.name
  securable_type = "catalog"
  workspace_id   = var.workspace_id
}

resource "databricks_schema" "this" {
  for_each = var.schemas

  catalog_name = databricks_catalog.this.name
  name         = each.key
  owner        = var.owner
  comment      = each.value.comment

  depends_on = [databricks_workspace_binding.catalog]
}

# ---------------------------------------------------------------------- grants
# databricks_grants is authoritative for each securable: privileges not listed
# here are revoked on apply. Ownership is set via `owner`, not via grants.

resource "databricks_grants" "catalog" {
  count = length(var.catalog_grants) > 0 ? 1 : 0

  catalog = databricks_catalog.this.name

  dynamic "grant" {
    for_each = var.catalog_grants
    content {
      principal  = grant.key
      privileges = grant.value
    }
  }
}

resource "databricks_grants" "schema" {
  for_each = { for k, s in var.schemas : k => s if length(s.grants) > 0 }

  schema = databricks_schema.this[each.key].id

  dynamic "grant" {
    for_each = each.value.grants
    content {
      principal  = grant.key
      privileges = grant.value
    }
  }
}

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
