variable "name" {
  description = "Full catalog name (unique in the metastore), e.g. gwd_dev_sales."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9_]*$", var.name))
    error_message = "Catalog name must be lowercase letters, digits and underscores, starting with a letter."
  }
}

variable "comment" {
  description = "Catalog comment."
  type        = string
  default     = "Managed by Terraform."
}

variable "owner" {
  description = "Owner of the catalog and default owner of its schemas and volumes. Null keeps the deploying identity; if set, the deploying identity must be a member."
  type        = string
  default     = null
}

variable "workspace_id" {
  description = "Numeric workspace ID the catalog is bound to when isolated."
  type        = number
}

variable "isolated" {
  description = "Bind the catalog to this workspace only."
  type        = bool
  default     = true
}

variable "storage_root" {
  description = "Managed storage root (abfss:// URL ending in '/') inside an external location already bound to the workspace."
  type        = string

  validation {
    condition     = startswith(var.storage_root, "abfss://") && endswith(var.storage_root, "/")
    error_message = "storage_root must start with abfss:// and end with '/'."
  }
}

variable "external_volume_root" {
  description = "Base abfss:// URL (ending in '/') under which external volume paths are created. Required only if the catalog has external volumes."
  type        = string
  default     = null

  validation {
    condition     = var.external_volume_root == null || (startswith(coalesce(var.external_volume_root, "x"), "abfss://") && endswith(coalesce(var.external_volume_root, "x"), "/"))
    error_message = "external_volume_root must start with abfss:// and end with '/'."
  }
}

variable "grants" {
  description = "Catalog grants: principal => privileges, e.g. { \"grp-analysts\" = [\"USE_CATALOG\", \"USE_SCHEMA\", \"SELECT\"] }."
  type        = map(list(string))
  default     = {}
}

variable "schemas" {
  description = <<-EOT
    Schemas in this catalog and the volumes in each schema.
      volumes.<name>.type  MANAGED (Unity Catalog chooses the location; dropping deletes data)
                           or EXTERNAL (under external_volume_root; dropping keeps files)
      volumes.<name>.path  EXTERNAL only; relative path under external_volume_root.
                           Defaults to <schema>/<volume>.
  EOT
  type = map(object({
    comment = optional(string, "Managed by Terraform.")
    owner   = optional(string)
    grants  = optional(map(list(string)), {})
    volumes = optional(map(object({
      type    = optional(string, "MANAGED")
      comment = optional(string, "Managed by Terraform.")
      owner   = optional(string)
      path    = optional(string)
      grants  = optional(map(list(string)), {})
    })), {})
  }))
  default = {}

  validation {
    condition = alltrue(flatten([
      for s in values(var.schemas) : [for v in values(s.volumes) : contains(["MANAGED", "EXTERNAL"], v.type)]
    ]))
    error_message = "Volume type must be MANAGED or EXTERNAL."
  }

  validation {
    condition = alltrue(flatten([
      for s in values(var.schemas) : [for v in values(s.volumes) : v.path == null || v.type == "EXTERNAL"]
    ]))
    error_message = "path can only be set on EXTERNAL volumes."
  }

  validation {
    condition = alltrue(flatten([
      for s in values(var.schemas) : [
        for v in values(s.volumes) :
        v.path == null || can(regex("^[A-Za-z0-9_\\-]+(/[A-Za-z0-9_\\-]+)*/?$", coalesce(v.path, "x")))
      ]
    ]))
    error_message = "Volume path must be relative (no leading '/', no '..', no scheme), e.g. vendor-x/drop."
  }
}
