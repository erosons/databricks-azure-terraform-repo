resource "azurerm_virtual_network" "this" {
  name = "vnet-${var.name}"
  resource_group_name = azurerm_resource_group.this.name
  location = var.location
  address_space = ["10.${var.network_octet}.0.0/20"]
}
resource "azurerm_network_security_group" "compute" {
  name = "nsg-${var.name}"
  resource_group_name = azurerm_resource_group.this.name
  location = var.location
}
resource "azurerm_subnet" "compute" {
  for_each = { host = 0, container = 1 }
  name = "snet-${each.key}"
  resource_group_name = azurerm_resource_group.this.name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes = ["10.${var.network_octet}.${each.value}.0/24"]
  delegation {
    name = "databricks"
    service_delegation {
      name = "Microsoft.Databricks/workspaces"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}
resource "azurerm_subnet_network_security_group_association" "compute" {
  for_each = azurerm_subnet.compute
  subnet_id = each.value.id
  network_security_group_id = azurerm_network_security_group.compute.id
}
# Explicit outbound connectivity for private compute subnets.
resource "azurerm_public_ip" "nat" {
  name = "pip-${var.name}-nat"
  resource_group_name = azurerm_resource_group.this.name
  location = var.location
  allocation_method = "Static"
  sku = "Standard"
}
resource "azurerm_nat_gateway" "this" {
  name = "nat-${var.name}"
  resource_group_name = azurerm_resource_group.this.name
  location = var.location
  sku_name = "Standard"
}
resource "azurerm_nat_gateway_public_ip_association" "this" {
  nat_gateway_id = azurerm_nat_gateway.this.id
  public_ip_address_id = azurerm_public_ip.nat.id
}
resource "azurerm_subnet_nat_gateway_association" "compute" {
  for_each = azurerm_subnet.compute
  subnet_id = each.value.id
  nat_gateway_id = azurerm_nat_gateway.this.id
}
# DNS zones alone do not establish private connectivity. Private endpoints are a future hardening gate.
