variable "environment" {
  description = "Environment name; selects the foundation state to read."
  type        = string

  validation {
    condition     = contains(["sbx", "dev", "qa", "uat", "prd"], var.environment)
    error_message = "environment must be one of sbx, dev, qa, uat, prd."
  }
}

variable "prefix" {
  description = "Same prefix as the foundation stack."
  type        = string
}

variable "state_backend" {
  description = "Remote state location (supplied by scripts/tf.sh)."
  type = object({
    resource_group_name  = string
    storage_account_name = string
    container_name       = string
  })
}

# ------------------------------------------------------------- Unity Catalog

variable "securable_owner" {
  description = "Default owner group for every Unity Catalog object (credential, locations, catalogs, schemas, volumes). The deploying identity must be a member."
  type        = string
  default     = null
}

variable "unity_catalog" {
  description = <<-EOT
    Unity Catalog hierarchy for this workspace: metastore -> catalogs -> schemas -> volumes.

      metastore_id  Optional safety check. The plan fails if the workspace is attached to a
                    different metastore. When null, the account stack's metastore_id output is
                    used; if that is unavailable, the check is skipped.
      catalogs.<key>
        name          Optional full name override. Default: <prefix>_<environment>_<key>.
        managed_path  Folder under the managed location used as the catalog root. Default: <key>.
                      Set "" to use the container root (legacy single-catalog layout).
        owner, comment, grants
        schemas.<name>
          owner, comment, grants
          volumes.<name>
            type    MANAGED (default) or EXTERNAL
            path    EXTERNAL only, relative to external/<catalog key>/. Default: <schema>/<volume>
            owner, comment, grants (e.g. READ_VOLUME, WRITE_VOLUME)

    Owners fall back volume -> schema -> catalog -> securable_owner.
  EOT
  type = object({
    metastore_id = optional(string)
    catalogs = map(object({
      name         = optional(string)
      managed_path = optional(string)
      comment      = optional(string, "Managed by Terraform.")
      owner        = optional(string)
      grants       = optional(map(list(string)), {})
      schemas = optional(map(object({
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
      })), {})
    }))
  })

  validation {
    condition     = alltrue([for k in keys(var.unity_catalog.catalogs) : can(regex("^[a-z][a-z0-9_]*$", k))])
    error_message = "Catalog keys must be lowercase letters, digits and underscores."
  }
}

variable "external_location_grants" {
  description = "Grants per external location key (managed / external): { location => { group => privileges } }. Authoritative."
  type        = map(map(list(string)))
  default     = {}
}

# ------------------------------------------------------------------- compute

variable "cluster_policies" {
  description = "Cluster policies to create, keyed by short name."
  type = map(object({
    cluster_type                = optional(string, "job")
    allowed_node_types          = list(string)
    max_workers                 = optional(number, 4)
    max_autotermination_minutes = optional(number, 60)
    max_dbu_per_hour            = optional(number)
    can_use_groups              = optional(list(string), [])
  }))
  default = {}
}

variable "sql_warehouses" {
  description = "SQL warehouses to create, keyed by short name."
  type = map(object({
    cluster_size      = optional(string, "2X-Small")
    max_num_clusters  = optional(number, 1)
    auto_stop_mins    = optional(number, 15)
    serverless        = optional(bool, false)
    can_use_groups    = optional(list(string), [])
    can_manage_groups = optional(list(string), [])
  }))
  default = {}
}

variable "cost_tags" {
  description = "Tags forced onto clusters and warehouses (environment is always added)."
  type        = map(string)
  default     = {}
}
