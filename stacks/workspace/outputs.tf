output "workspace_url" {
  description = "Workspace URL (used by the unmanaged-resource scan)."
  value       = local.foundation.workspace.url
}

output "workspace_resource_id" {
  description = "Azure resource ID of the workspace."
  value       = local.foundation.workspace.resource_id
}

output "metastore_id" {
  description = "Metastore the workspace is attached to."
  value       = data.databricks_current_metastore.this.id
}

output "unity_catalog" {
  description = "Created hierarchy: catalog key => { name, schemas, volumes }."
  value = {
    for k, c in module.uc_catalog : k => {
      name    = c.name
      schemas = c.schemas
      volumes = c.volumes
    }
  }
}

output "cluster_policy_ids" {
  description = "Cluster policy IDs by short name."
  value       = { for k, m in module.cluster_policy : k => m.id }
}

output "sql_warehouse_ids" {
  description = "SQL warehouse IDs by short name."
  value       = { for k, m in module.sql_warehouse : k => m.id }
}
