variable "name" {
  description = "Base name used in resource names, e.g. gwd-dev."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group that holds the network resources."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "address_space" {
  description = "VNet CIDR. A /20 gives two /24 Databricks subnets with room to grow."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.address_space))
    error_message = "address_space must be a valid IPv4 CIDR, e.g. 10.20.0.0/20."
  }
}

variable "host_subnet_cidr" {
  description = "Optional override for the host (public) subnet CIDR. Defaults to the first /24 of address_space."
  type        = string
  default     = null
}

variable "container_subnet_cidr" {
  description = "Optional override for the container (private) subnet CIDR. Defaults to the second /24 of address_space."
  type        = string
  default     = null
}

variable "service_endpoints" {
  description = "Service endpoints on the Databricks subnets. Microsoft.Storage lets the lake firewall allow these subnets."
  type        = list(string)
  default     = ["Microsoft.Storage"]
}

variable "enable_nat_gateway" {
  description = "Create a NAT gateway for outbound traffic from the Databricks subnets."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
