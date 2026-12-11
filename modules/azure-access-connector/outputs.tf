output "id" {
  description = "Access connector resource ID (used by Unity Catalog credentials)."
  value       = azurerm_databricks_access_connector.this.id
}

output "identity_id" {
  description = "User-assigned managed identity resource ID."
  value       = azurerm_user_assigned_identity.this.id
}

output "identity_principal_id" {
  description = "Object ID of the managed identity, for Azure role assignments."
  value       = azurerm_user_assigned_identity.this.principal_id
}
