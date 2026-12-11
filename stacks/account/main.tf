terraform {
  required_providers {
    databricks = { source = "databricks/databricks", version = "~> 1.0" }
  }
  backend "azurerm" {}
}
variable "databricks_account_id" { type = string }
variable "region" { type = string }
variable "existing_metastore_id" {
  type = string
  default = ""
}
variable "workspace_ids" { type = map(number) }
variable "application_ids" { type = map(string) }
provider "databricks" {
  host = "https://accounts.azuredatabricks.net"
  account_id = var.databricks_account_id
}
resource "databricks_metastore" "regional" {
  count = var.existing_metastore_id == "" ? 1 : 0
  name = "uc-${var.region}"
  region = var.region
  force_destroy = false
}
locals {
  metastore_id = var.existing_metastore_id != "" ? var.existing_metastore_id : databricks_metastore.regional[0].id
}
resource "databricks_metastore_assignment" "workspace" {
  for_each = var.workspace_ids
  workspace_id = each.value
  metastore_id = local.metastore_id
}
resource "databricks_service_principal" "workload" {
  for_each = var.application_ids
  application_id = each.value
  display_name = "workload-${each.key}"
}
resource "databricks_mws_permission_assignment" "workload" {
  for_each = databricks_service_principal.workload
  workspace_id = var.workspace_ids[each.key]
  principal_id = each.value.id
  permissions = ["USER"]
}
output "metastore_id" { value = local.metastore_id }
