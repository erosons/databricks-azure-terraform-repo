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

variable "catalog_name" {
  description = "Catalog name. Defaults to <prefix>_<environment>."
  type        = string
  default     = null
}

variable "securable_owner" {
  description = "Owner group for the catalog, schemas, credential and external locations. The deploying identity must be a member."
  type        = string
  default     = null
}

variable "schemas" {
  description = "Schemas in the environment catalog, with optional per-schema grants."
  type = map(object({
    comment = optional(string, "Managed by Terraform.")
    grants  = optional(map(list(string)), {})
  }))
  default = {
    bronze = {}
    silver = {}
    gold   = {}
  }
}

variable "catalog_grants" {
  description = "Catalog grants: group => privileges. Authoritative."
  type        = map(list(string))
  default     = {}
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
