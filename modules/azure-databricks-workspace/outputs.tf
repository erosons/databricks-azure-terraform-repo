output "resource_id" {
  description = "Azure resource ID of the workspace."
  value       = azurerm_databricks_workspace.this.id
}

output "workspace_id" {
  description = "Numeric Databricks workspace ID (used for metastore assignment and bindings)."
  value       = azurerm_databricks_workspace.this.workspace_id
}

output "url" {
  description = "Workspace URL."
  value       = "https://${azurerm_databricks_workspace.this.workspace_url}"
}
