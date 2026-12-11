variable "name" {
  description = "Base name used in resource names, e.g. gwd-dev."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group for the workspace."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "sku" {
  description = "Workspace SKU. Unity Catalog requires premium."
  type        = string
  default     = "premium"

  validation {
    condition     = contains(["premium"], var.sku)
    error_message = "Only premium is supported (required for Unity Catalog)."
  }
}

variable "managed_resource_group_name" {
  description = "Name of the Databricks-managed resource group. Defaults to rg-<name>-dbw-managed."
  type        = string
  default     = null
}

variable "public_network_access_enabled" {
  description = "Allow workspace UI/API access over the internet. Set false only when front-end Private Link is in place."
  type        = bool
  default     = true
}

variable "network" {
  description = "VNet injection settings, normally the databricks_network output of the azure-network module."
  type = object({
    vnet_id                      = string
    host_subnet_name             = string
    container_subnet_name        = string
    host_nsg_association_id      = string
    container_nsg_association_id = string
  })
}

variable "tags" {
  description = "Tags applied to the workspace (and propagated to the managed resource group)."
  type        = map(string)
  default     = {}
}
