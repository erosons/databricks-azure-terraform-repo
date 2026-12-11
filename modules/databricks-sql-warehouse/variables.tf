variable "name" {
  description = "Warehouse name."
  type        = string
}

variable "cluster_size" {
  description = "Warehouse size."
  type        = string
  default     = "2X-Small"

  validation {
    condition     = contains(["2X-Small", "X-Small", "Small", "Medium", "Large", "X-Large", "2X-Large", "3X-Large", "4X-Large"], var.cluster_size)
    error_message = "Unsupported cluster_size."
  }
}

variable "min_num_clusters" {
  description = "Minimum clusters (scale-out floor)."
  type        = number
  default     = 1
}

variable "max_num_clusters" {
  description = "Maximum clusters (scale-out ceiling)."
  type        = number
  default     = 1
}

variable "auto_stop_mins" {
  description = "Minutes of inactivity before the warehouse stops."
  type        = number
  default     = 15

  validation {
    condition     = var.auto_stop_mins >= 1
    error_message = "auto_stop_mins must be at least 1 (0 means never stop)."
  }
}

variable "serverless" {
  description = "Use serverless compute. Requires serverless to be enabled and, with a locked-down lake, a network connectivity configuration."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Custom tags for cost attribution."
  type        = map(string)
  default     = {}
}

variable "can_use_groups" {
  description = "Groups granted CAN_USE. Authoritative together with can_manage_groups."
  type        = list(string)
  default     = []
}

variable "can_manage_groups" {
  description = "Groups granted CAN_MANAGE."
  type        = list(string)
  default     = []
}
