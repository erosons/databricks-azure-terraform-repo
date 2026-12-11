output "catalog_name" {
  description = "Catalog name."
  value       = databricks_catalog.this.name
}

output "schema_names" {
  description = "Full names (catalog.schema) of the created schemas."
  value       = [for s in databricks_schema.this : s.id]
}

output "storage_credential_name" {
  description = "Storage credential name."
  value       = databricks_storage_credential.this.name
}

output "external_location_names" {
  description = "External location names keyed by external_locations key."
  value       = { for k, l in databricks_external_location.this : k => l.name }
}
