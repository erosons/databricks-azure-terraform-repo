variable "workspace_id" {
  description = "Numeric workspace ID the isolated credential and external locations are bound to."
  type        = number
}

variable "isolated" {
  description = "Bind the credential and external locations to this workspace only."
  type        = bool
  default     = true
}

variable "owner" {
  description = "Owner group. Null keeps the deploying identity as owner. If set, the deploying identity must be a member."
  type        = string
  default     = null
}

variable "access_connector_id" {
  description = "Azure Databricks access connector resource ID."
  type        = string
}

variable "managed_identity_id" {
  description = "User-assigned managed identity resource ID attached to the access connector."
  type        = string
}

variable "storage_credential_name" {
  description = "Storage credential name."
  type        = string
}

variable "external_location_name_prefix" {
  description = "Prefix for external location names; the map key is appended."
  type        = string
}

variable "external_locations" {
  description = "External locations to create: key => abfss:// URL ending in '/'."
  type        = map(string)

  validation {
    condition     = alltrue([for u in values(var.external_locations) : startswith(u, "abfss://") && endswith(u, "/")])
    error_message = "External location URLs must start with abfss:// and end with '/'."
  }
}

variable "external_location_grants" {
  description = <<-EOT
    Grants per external location: location key => { principal => privileges }.
    Avoid READ_FILES/WRITE_FILES on the managed location; it bypasses table-level governance.
  EOT
  type        = map(map(list(string)))
  default     = {}

  validation {
    condition     = alltrue([for k in keys(var.external_location_grants) : contains(keys(var.external_locations), k)])
    error_message = "external_location_grants keys must match keys of external_locations."
  }
}
