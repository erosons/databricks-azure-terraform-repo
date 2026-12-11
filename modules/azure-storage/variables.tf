variable "name" {
  description = "Storage account name (3-24 lowercase letters and digits, globally unique)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.name))
    error_message = "Storage account name must be 3-24 lowercase letters and digits."
  }
}

variable "resource_group_name" {
  description = "Resource group for the storage account."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "replication_type" {
  description = "Replication: LRS, ZRS, GRS, RAGRS, GZRS or RAGZRS. Use ZRS or higher outside sandboxes."
  type        = string
  default     = "ZRS"

  validation {
    condition     = contains(["LRS", "ZRS", "GRS", "RAGRS", "GZRS", "RAGZRS"], var.replication_type)
    error_message = "Unsupported replication type."
  }
}

variable "containers" {
  description = "ADLS Gen2 containers to create."
  type        = set(string)
  default     = ["managed", "external"]
}

variable "allowed_subnet_ids" {
  description = "Subnets allowed through the storage firewall (Databricks compute subnets)."
  type        = list(string)
  default     = []
}

variable "allowed_ip_rules" {
  description = "Public IPs or CIDRs allowed through the storage firewall (e.g. admin egress IPs). Keep empty where possible."
  type        = list(string)
  default     = []
}

variable "trusted_resource_ids" {
  description = "Azure resource IDs granted resource-instance access (e.g. the Databricks access connector)."
  type        = list(string)
  default     = []
}

variable "soft_delete_retention_days" {
  description = "Blob and container soft-delete retention in days."
  type        = number
  default     = 14

  validation {
    condition     = var.soft_delete_retention_days >= 1 && var.soft_delete_retention_days <= 365
    error_message = "Retention must be between 1 and 365 days."
  }
}

variable "tags" {
  description = "Tags applied to the storage account."
  type        = map(string)
  default     = {}
}
