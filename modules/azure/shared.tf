variable "name" { type = string }
variable "environment" { type = string }
variable "location" { type = string }
variable "network_octet" { type = number }
variable "allow_public_reference" { type = bool }
resource "azurerm_resource_group" "this" {
  name = "rg-${var.name}"
  location = var.location
  tags = { environment = var.environment, managed_by = "terraform" }
  lifecycle {
    precondition {
      condition = var.allow_public_reference && var.environment != "prd"
      error_message = "Public reference deployment requires opt-in and is prohibited in PRD."
    }
  }
}
resource "azurerm_storage_account" "lake" {
  name = substr(lower(replace("st${var.name}${substr(md5(azurerm_resource_group.this.id),0,8)}","-","")),0,24)
  resource_group_name = azurerm_resource_group.this.name
  location = var.location
  account_tier = "Standard"
  account_replication_type = "LRS"
  is_hns_enabled = true
  min_tls_version = "TLS1_2"
  allow_nested_items_to_be_public = false
}
resource "azurerm_storage_data_lake_gen2_filesystem" "layers" {
  for_each = toset(["bronze","silver","gold","external","managed"])
  name = each.key
  storage_account_id = azurerm_storage_account.lake.id
}
resource "azurerm_user_assigned_identity" "uc" {
  name = "uami-${var.name}"
  resource_group_name = azurerm_resource_group.this.name
  location = var.location
}
resource "azurerm_databricks_access_connector" "uc" {
  name = "ac-${var.name}"
  resource_group_name = azurerm_resource_group.this.name
  location = var.location
  identity {
    type = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.uc.id]
  }
}
resource "azurerm_role_assignment" "lake" {
  scope = azurerm_storage_account.lake.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id = azurerm_user_assigned_identity.uc.principal_id
}
resource "azuread_application" "workload" {
  display_name = "app-${var.name}"
}
resource "azuread_service_principal" "workload" {
  client_id = azuread_application.workload.client_id
}
resource "azurerm_databricks_workspace" "this" {
  name = "dbw-${var.name}"
  resource_group_name = azurerm_resource_group.this.name
  location = var.location
  sku = "premium"
  managed_resource_group_name = "rg-${var.name}-managed"
  public_network_access_enabled = true
  custom_parameters {
    no_public_ip = true
    virtual_network_id = azurerm_virtual_network.this.id
    public_subnet_name = azurerm_subnet.compute["host"].name
    private_subnet_name = azurerm_subnet.compute["container"].name
    public_subnet_network_security_group_association_id = azurerm_subnet_network_security_group_association.compute["host"].id
    private_subnet_network_security_group_association_id = azurerm_subnet_network_security_group_association.compute["container"].id
  }
}
output "workspace" {
  value = { id = azurerm_databricks_workspace.this.workspace_id, url = "https://${azurerm_databricks_workspace.this.workspace_url}" }
}
output "identity" {
  value = { connector = azurerm_databricks_access_connector.uc.id, uami = azurerm_user_assigned_identity.uc.id, application = azuread_application.workload.client_id }
}
output "storage" { value = azurerm_storage_account.lake.name }
