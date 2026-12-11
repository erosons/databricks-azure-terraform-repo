variable "name" {
  description = "Base name used in resource names, e.g. gwd-dev."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group for the connector and its identity."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
