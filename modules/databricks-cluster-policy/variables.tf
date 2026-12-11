variable "name" {
  description = "Policy name."
  type        = string
}

variable "description" {
  description = "Policy description shown in the UI."
  type        = string
  default     = "Managed by Terraform."
}

variable "cluster_type" {
  description = "Cluster type the policy applies to: job, all-purpose or dlt."
  type        = string
  default     = "job"

  validation {
    condition     = contains(["job", "all-purpose", "dlt"], var.cluster_type)
    error_message = "cluster_type must be job, all-purpose or dlt."
  }
}

variable "allowed_node_types" {
  description = "Allowed VM sizes for driver and workers. The first entry is the default."
  type        = list(string)

  validation {
    condition     = length(var.allowed_node_types) > 0
    error_message = "At least one node type is required."
  }
}

variable "max_workers" {
  description = "Upper limit for num_workers and autoscale.max_workers."
  type        = number
  default     = 4
}

variable "default_spark_version" {
  description = "Default Databricks Runtime."
  type        = string
  default     = "auto:latest-lts"
}

variable "allowed_data_security_modes" {
  description = "Allowed access modes. The first entry is the default. Unity Catalog needs USER_ISOLATION or SINGLE_USER."
  type        = list(string)
  default     = ["USER_ISOLATION", "SINGLE_USER"]

  validation {
    condition     = length(var.allowed_data_security_modes) > 0
    error_message = "At least one data security mode is required."
  }
}

variable "max_autotermination_minutes" {
  description = "Maximum auto-termination for all-purpose clusters."
  type        = number
  default     = 60
}

variable "max_dbu_per_hour" {
  description = "Optional DBU-per-hour ceiling for a single cluster."
  type        = number
  default     = null
}

variable "required_tags" {
  description = "Tags forced onto every cluster created with this policy (cost attribution)."
  type        = map(string)
  default     = {}
}

variable "definition_overrides" {
  description = "Extra or overriding policy attributes, merged last. See the Databricks cluster policy reference."
  type        = any
  default     = {}
}

variable "can_use_groups" {
  description = "Groups granted CAN_USE on the policy. This list is authoritative."
  type        = list(string)
  default     = []
}
