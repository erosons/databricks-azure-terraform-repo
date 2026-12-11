resource "azurerm_databricks_workspace" "this" {
  name                        = "dbw-${var.name}"
  resource_group_name         = var.resource_group_name
  location                    = var.location
  sku                         = var.sku
  managed_resource_group_name = coalesce(var.managed_resource_group_name, "rg-${var.name}-dbw-managed")

  public_network_access_enabled = var.public_network_access_enabled
  # With public access disabled, front-end Private Link is required and Databricks
  # must not add its own NSG rules.
  network_security_group_rules_required = var.public_network_access_enabled ? "AllRules" : "NoAzureDatabricksRules"

  custom_parameters {
    no_public_ip                                         = true # secure cluster connectivity
    virtual_network_id                                   = var.network.vnet_id
    public_subnet_name                                   = var.network.host_subnet_name
    private_subnet_name                                  = var.network.container_subnet_name
    public_subnet_network_security_group_association_id  = var.network.host_nsg_association_id
    private_subnet_network_security_group_association_id = var.network.container_nsg_association_id
  }

  tags = var.tags
}
