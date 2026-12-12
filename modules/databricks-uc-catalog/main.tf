locals {
  # Owner falls back catalog -> module default (null keeps the deploying identity).
  schema_owner = { for s, cfg in var.schemas : s => cfg.owner != null ? cfg.owner : var.owner }

  volumes = {
    for v in flatten([
      for s, cfg in var.schemas : [
        for name, vol in cfg.volumes : {
          key     = "${s}.${name}"
          schema  = s
          name    = name
          type    = vol.type
          comment = vol.comment
          owner   = vol.owner != null ? vol.owner : local.schema_owner[s]
          grants  = vol.grants

          # External volumes: <external_volume_root><path>, path defaulting to <schema>/<volume>/
          storage_location = vol.type == "EXTERNAL" ? "${coalesce(var.external_volume_root, "")}${trimsuffix(coalesce(vol.path, "${s}/${name}"), "/")}/" : null
        }
      ]
    ]) : v.key => v
  }
}

# --------------------------------------------------------------------- catalog

resource "databricks_catalog" "this" {
  name           = var.name
  storage_root   = var.storage_root
  owner          = var.owner
  isolation_mode = var.isolated ? "ISOLATED" : "OPEN"
  comment        = var.comment
  force_destroy  = false
}

resource "databricks_workspace_binding" "catalog" {
  count = var.isolated ? 1 : 0

  securable_name = databricks_catalog.this.name
  securable_type = "catalog"
  workspace_id   = var.workspace_id
}

# --------------------------------------------------------------------- schemas

resource "databricks_schema" "this" {
  for_each = var.schemas

  catalog_name  = databricks_catalog.this.name
  name          = each.key
  owner         = local.schema_owner[each.key]
  comment       = each.value.comment
  force_destroy = false

  depends_on = [databricks_workspace_binding.catalog]
}

# --------------------------------------------------------------------- volumes

resource "databricks_volume" "this" {
  for_each = local.volumes

  catalog_name     = databricks_catalog.this.name
  schema_name      = databricks_schema.this[each.value.schema].name
  name             = each.value.name
  volume_type      = each.value.type
  storage_location = each.value.storage_location
  owner            = each.value.owner
  comment          = each.value.comment

  lifecycle {
    precondition {
      condition     = each.value.type == "MANAGED" || var.external_volume_root != null
      error_message = "External volume ${each.key} needs external_volume_root to be set."
    }
  }
}

# ---------------------------------------------------------------------- grants
# databricks_grants is authoritative per securable: privileges not listed are revoked.

resource "databricks_grants" "catalog" {
  count = length(var.grants) > 0 ? 1 : 0

  catalog = databricks_catalog.this.name

  dynamic "grant" {
    for_each = var.grants
    content {
      principal  = grant.key
      privileges = grant.value
    }
  }
}

resource "databricks_grants" "schema" {
  for_each = { for s, cfg in var.schemas : s => cfg.grants if length(cfg.grants) > 0 }

  schema = databricks_schema.this[each.key].id

  dynamic "grant" {
    for_each = each.value
    content {
      principal  = grant.key
      privileges = grant.value
    }
  }
}

resource "databricks_grants" "volume" {
  for_each = { for k, v in local.volumes : k => v.grants if length(v.grants) > 0 }

  volume = databricks_volume.this[each.key].id

  dynamic "grant" {
    for_each = each.value
    content {
      principal  = grant.key
      privileges = grant.value
    }
  }
}
