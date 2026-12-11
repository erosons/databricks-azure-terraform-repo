output "storage_credential_name" {
  description = "Storage credential name."
  value       = databricks_storage_credential.this.name
}

output "external_location_names" {
  description = "External location names keyed by external_locations key."
  value       = { for k, l in databricks_external_location.this : k => l.name }
}

# Consumers (catalogs, external volumes) must not be created before the
# external locations are bound to the workspace, hence the depends_on.
output "external_location_urls" {
  description = "External location URLs keyed by external_locations key, available once bound to the workspace."
  value       = { for k, l in databricks_external_location.this : k => l.url }
  depends_on  = [databricks_workspace_binding.external_location]
}
