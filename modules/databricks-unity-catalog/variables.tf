variable "catalog_name" {
  description = "Catalog name (lowercase letters, digits, underscores)."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9_]*$", var.catalog_name))
    error_message = "Catalog name must be lowercase letters, digits and underscores."
  }
}

variable "catalog_comment" {
  description = "Catalog comment."
  type        = string
  default     = "Managed by Terraform."
}

variable "workspace_id" {
  description = "Numeric workspace ID the isolated securables are bound to."
  type        = number
}

variable "isolated" {
  description = "Bind the credential, external locations and catalog to this workspace only."
  type        = bool
  default     = true
}

variable "owner" {
  description = <<-EOT
    Owner (group) of all securables. Null keeps the deploying identity as owner.
    If set, the deploying identity must be a member of this group (or a metastore
    admin), otherwise it loses the right to manage these objects after the first apply.
  EOT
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
  description = "External locations to create: key => abfss:// URL."
  type        = map(string)

  validation {
    condition     = alltrue([for u in values(var.external_locations) : startswith(u, "abfss://")])
    error_message = "External location URLs must start with abfss://."
  }
}

variable "managed_location_key" {
  description = "Key in external_locations used as the catalog's managed storage root."
  type        = string
  default     = "managed"
}

variable "schemas" {
  description = "Schemas to create, with optional comment and grants (principal => privileges)."
  type = map(object({
    comment = optional(string, "Managed by Terraform.")
    grants  = optional(map(list(string)), {})
  }))
  default = {}
}

variable "catalog_grants" {
  description = "Catalog grants: principal => privileges, e.g. { \"grp-engineers\" = [\"USE_CATALOG\", \"SELECT\"] }."
  type        = map(list(string))
  default     = {}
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
