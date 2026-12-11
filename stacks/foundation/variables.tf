variable "environment" {
  description = "Environment name."
  type        = string

  validation {
    condition     = contains(["sbx", "dev", "qa", "uat", "prd"], var.environment)
    error_message = "environment must be one of sbx, dev, qa, uat, prd."
  }
}

variable "prefix" {
  description = "Short organisation/platform prefix used in every name (2-6 lowercase letters/digits)."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{1,5}$", var.prefix))
    error_message = "prefix must be 2-6 lowercase letters/digits, starting with a letter."
  }
}

variable "location" {
  description = "Azure region, e.g. eastus2."
  type        = string
}

variable "address_space" {
  description = "VNet CIDR for this environment. Must not overlap other environments or on-prem ranges."
  type        = string
}

variable "storage_replication_type" {
  description = "Lake storage replication. LRS is acceptable for sbx only."
  type        = string
  default     = "ZRS"
}

variable "storage_allowed_ip_rules" {
  description = "Public IPs/CIDRs allowed through the lake firewall. Keep empty unless strictly required."
  type        = list(string)
  default     = []
}

variable "allow_public_network_access" {
  description = <<-EOT
    Allow workspace UI/API access over the internet. Blocked for prd by a precondition:
    production requires front-end Private Link, which this repository does not deploy yet.
  EOT
  type        = bool
  default     = false
}

variable "tags" {
  description = "Extra tags merged into the standard tags (environment, managed_by, stack)."
  type        = map(string)
  default     = {}
}
