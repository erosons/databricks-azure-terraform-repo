# A user-assigned identity survives re-creation of the access connector, so
# storage role assignments and Unity Catalog credentials stay valid.
resource "azurerm_user_assigned_identity" "this" {
  name                = "id-${var.name}-uc"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags
}

resource "azurerm_databricks_access_connector" "this" {
  name                = "dbac-${var.name}"
  resource_group_name = var.resource_group_name
  location            = var.location

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.this.id]
  }

  tags = var.tags
}
