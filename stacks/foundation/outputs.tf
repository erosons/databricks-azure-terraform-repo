# These outputs are the contract read by the account and workspace stacks
# through terraform_remote_state. Rename with care.

output "environment" {
  description = "Environment name."
  value       = var.environment
}

output "location" {
  description = "Azure region; used by the workspace stack to find the regional account state."
  value       = var.location
}

output "resource_group_name" {
  description = "Environment resource group."
  value       = azurerm_resource_group.this.name
}

output "workspace" {
  description = "Workspace identifiers: id (numeric), resource_id and url."
  value = {
    id          = module.workspace.workspace_id
    resource_id = module.workspace.resource_id
    url         = module.workspace.url
  }
}

output "unity_catalog" {
  description = "Inputs for the workspace stack's Unity Catalog module."
  value = {
    access_connector_id = module.access_connector.id
    managed_identity_id = module.access_connector.identity_id
    storage_account     = module.storage.name
    container_urls      = module.storage.container_urls
  }
}

output "nat_public_ip" {
  description = "Outbound IP of the Databricks subnets (allowlist it on external systems)."
  value       = module.network.nat_public_ip
}
