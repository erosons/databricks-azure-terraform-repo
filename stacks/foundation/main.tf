data "azurerm_client_config" "current" {}

locals {
  name = "${var.prefix}-${var.environment}"

  tags = merge(var.tags, {
    environment = var.environment
    managed_by  = "terraform"
    stack       = "foundation"
  })

  # Deterministic and globally unique: st + prefix + env + 6 chars of a subscription hash.
  storage_account_name = substr("st${var.prefix}${var.environment}${substr(md5("${data.azurerm_client_config.current.subscription_id}/${local.name}"), 0, 6)}", 0, 24)
}

resource "azurerm_resource_group" "this" {
  name     = "rg-${local.name}"
  location = var.location
  tags     = local.tags

  lifecycle {
    precondition {
      condition     = !(var.environment == "prd" && var.allow_public_network_access)
      error_message = "Public workspace access is not allowed in prd. Add front-end Private Link first."
    }
  }
}

module "network" {
  source = "../../modules/azure-network"

  name                = local.name
  resource_group_name = azurerm_resource_group.this.name
  location            = var.location
  address_space       = var.address_space
  tags                = local.tags
}

module "access_connector" {
  source = "../../modules/azure-access-connector"

  name                = local.name
  resource_group_name = azurerm_resource_group.this.name
  location            = var.location
  tags                = local.tags
}

module "storage" {
  source = "../../modules/azure-storage"

  name                 = local.storage_account_name
  resource_group_name  = azurerm_resource_group.this.name
  location             = var.location
  replication_type     = var.storage_replication_type
  containers           = ["managed", "external"]
  allowed_subnet_ids   = values(module.network.subnet_ids)
  allowed_ip_rules     = var.storage_allowed_ip_rules
  trusted_resource_ids = [module.access_connector.id]
  tags                 = local.tags
}

# Unity Catalog reads/writes the lake through the access connector's identity.
resource "azurerm_role_assignment" "uc_lake" {
  scope                = module.storage.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = module.access_connector.identity_principal_id
  principal_type       = "ServicePrincipal"
}

module "workspace" {
  source = "../../modules/azure-databricks-workspace"

  name                          = local.name
  resource_group_name           = azurerm_resource_group.this.name
  location                      = var.location
  public_network_access_enabled = var.allow_public_network_access
  network                       = module.network.databricks_network
  tags                          = local.tags
}
