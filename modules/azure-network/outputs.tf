output "vnet_id" {
  description = "VNet resource ID."
  value       = azurerm_virtual_network.this.id
}

output "subnet_ids" {
  description = "Databricks subnet IDs keyed by host / container."
  value       = { for k, s in azurerm_subnet.this : k => s.id }
}

output "databricks_network" {
  description = "Object shaped for the azure-databricks-workspace module's network input."
  value = {
    vnet_id                      = azurerm_virtual_network.this.id
    host_subnet_name             = azurerm_subnet.this["host"].name
    container_subnet_name        = azurerm_subnet.this["container"].name
    host_nsg_association_id      = azurerm_subnet_network_security_group_association.this["host"].id
    container_nsg_association_id = azurerm_subnet_network_security_group_association.this["container"].id
  }
}

output "nat_public_ip" {
  description = "Outbound public IP (null when the NAT gateway is disabled)."
  value       = try(azurerm_public_ip.nat[0].ip_address, null)
}
