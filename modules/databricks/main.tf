terraform {
  required_providers {
    databricks = { source = "databricks/databricks" }
  }
}
variable "name" { type = string }
variable "spark_version" { type = string }
variable "node_type_id" { type = string }
resource "databricks_cluster_policy" "job" {
  name = "policy-${var.name}"
  definition = jsonencode({
    "spark_version" = { type = "fixed", value = var.spark_version }
    "num_workers" = { type = "fixed", value = 1 }
  })
}
resource "databricks_notebook" "smoke" {
  path = "/Shared/${var.name}-smoke"
  language = "PYTHON"
  content_base64 = base64encode("assert spark.range(10).count() == 10")
}
resource "databricks_job" "smoke" {
  for_each = toset(["ingest","validate","transform","publish","audit"])
  name = "job-${var.name}-${each.key}"
  max_concurrent_runs = 1
  task {
    task_key = each.key
    new_cluster {
      spark_version = var.spark_version
      node_type_id = var.node_type_id
      num_workers = 1
      policy_id = databricks_cluster_policy.job.id
      data_security_mode = "SINGLE_USER"
    }
    notebook_task {
      notebook_path = databricks_notebook.smoke.path
    }
  }
}
resource "databricks_sql_endpoint" "warehouse" {
  for_each = toset(["analytics","operations"])
  name = "sql-${var.name}-${each.key}"
  cluster_size = "2X-Small"
  max_num_clusters = 1
  auto_stop_mins = 15
  warehouse_type = "PRO"
  enable_serverless_compute = false
}
