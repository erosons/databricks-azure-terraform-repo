output "id" {
  description = "Cluster policy ID (use as policy_id on clusters and job clusters)."
  value       = databricks_cluster_policy.this.id
}

output "name" {
  description = "Cluster policy name."
  value       = databricks_cluster_policy.this.name
}
