output "name" {
  description = "Catalog name."
  value       = databricks_catalog.this.name
}

output "schemas" {
  description = "Full schema names (catalog.schema) keyed by schema name."
  value       = { for k, s in databricks_schema.this : k => s.id }
}

output "volumes" {
  description = "Volumes keyed by <schema>.<volume>: full name, type and storage location (external only)."
  value = {
    for k, v in databricks_volume.this : k => {
      full_name        = v.id
      type             = v.volume_type
      storage_location = v.storage_location
    }
  }
}
