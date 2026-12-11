output "metastore_id" {
  description = "Regional metastore ID."
  value       = local.metastore_id
}

output "workspace_ids" {
  description = "Workspace IDs assigned to the metastore, by environment."
  value       = local.workspace_ids
}

output "workload_service_principals" {
  description = "Databricks service principal application IDs, by environment."
  value       = { for env, sp in databricks_service_principal.workload : env => sp.application_id }
}
