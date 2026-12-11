variable "databricks_account_id" {
  description = "Databricks account ID. Supplied via TF_VAR_databricks_account_id (GitHub variable DATABRICKS_ACCOUNT_ID)."
  type        = string
}

variable "region" {
  description = "Azure region served by this metastore, e.g. eastus2."
  type        = string
}

variable "existing_metastore_id" {
  description = "Use an existing regional metastore instead of creating one (Azure allows one per region). Import it if you want Terraform to manage it."
  type        = string
  default     = null
}

variable "metastore_owner" {
  description = "Owner group of a newly created metastore. The deploying identity must belong to it."
  type        = string
  default     = null
}

variable "state_backend" {
  description = "Remote state location (supplied by scripts/tf.sh). Used to read each environment's foundation outputs."
  type = object({
    resource_group_name  = string
    storage_account_name = string
    container_name       = string
  })
}

variable "environments" {
  description = <<-EOT
    Environments attached to this regional metastore. Each must already have a deployed foundation stack.
      workspace_admin_groups / workspace_user_groups: account-level groups (e.g. synced from Entra ID) assigned to the workspace.
      workload_application_id: optional Entra application (client) ID registered as a Databricks service principal with USER access.
  EOT
  type = map(object({
    workspace_admin_groups  = optional(list(string), [])
    workspace_user_groups   = optional(list(string), [])
    workload_application_id = optional(string)
  }))
}
