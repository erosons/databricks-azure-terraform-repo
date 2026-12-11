output "id" {
  description = "Storage account resource ID."
  value       = azurerm_storage_account.this.id
}

output "name" {
  description = "Storage account name."
  value       = azurerm_storage_account.this.name
}

output "container_urls" {
  description = "abfss:// URL of each container, keyed by container name."
  value = {
    for c in azurerm_storage_container.this :
    c.name => "abfss://${c.name}@${azurerm_storage_account.this.name}.dfs.core.windows.net/"
  }
}
