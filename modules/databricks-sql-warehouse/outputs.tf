output "id" {
  description = "Warehouse ID."
  value       = databricks_sql_endpoint.this.id
}

output "name" {
  description = "Warehouse name."
  value       = databricks_sql_endpoint.this.name
}
