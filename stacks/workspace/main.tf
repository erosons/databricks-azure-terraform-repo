terraform {
  required_providers {
    databricks = { source = "databricks/databricks", version = "~> 1.0" }
  }
  backend "azurerm" {}
}
variable "workspace_url" { type = string }
variable "workspace_id" { type = number }
variable "environment" { type = string }
variable "prefix" { type = string }
variable "storage_account_name" { type = string }
variable "access_connector_id" { type = string }
variable "uami_id" { type = string }
variable "spark_version" { type = string }
variable "node_type_id" { type = string }
provider "databricks" { host = var.workspace_url }
locals {
  name = "${var.prefix}-${var.environment}"
}
resource "databricks_storage_credential" "lake" {
  name = "sc-${local.name}"
  isolation_mode = "ISOLATION_MODE_ISOLATED"
  azure_managed_identity {
    access_connector_id = var.access_connector_id
    managed_identity_id = var.uami_id
  }
}
resource "databricks_workspace_binding" "credential" {
  securable_name = databricks_storage_credential.lake.name
  securable_type = "storage_credential"
  workspace_id = var.workspace_id
}
resource "databricks_external_location" "lake" {
  for_each = toset(["external","managed"])
  name = "el-${local.name}-${each.key}"
  url = "abfss://${each.key}@${var.storage_account_name}.dfs.core.windows.net/"
  credential_name = databricks_storage_credential.lake.name
  isolation_mode = "ISOLATION_MODE_ISOLATED"
  depends_on = [databricks_workspace_binding.credential]
}
resource "databricks_workspace_binding" "location" {
  for_each = databricks_external_location.lake
  securable_name = each.value.name
  securable_type = "external_location"
  workspace_id = var.workspace_id
}
resource "databricks_catalog" "data" {
  name = replace(local.name,"-","_")
  storage_root = databricks_external_location.lake["managed"].url
  isolation_mode = "ISOLATED"
  depends_on = [databricks_workspace_binding.location]
}
resource "databricks_workspace_binding" "catalog" {
  securable_name = databricks_catalog.data.name
  securable_type = "catalog"
  workspace_id = var.workspace_id
}
resource "databricks_schema" "layer" {
  for_each = toset(["bronze","silver","gold","audit","sandbox"])
  catalog_name = databricks_catalog.data.name
  name = each.key
  depends_on = [databricks_workspace_binding.catalog]
}
resource "databricks_credential" "service" {
  name = "svc-${local.name}"
  purpose = "SERVICE"
  azure_managed_identity {
    access_connector_id = var.access_connector_id
    managed_identity_id = var.uami_id
  }
}
module "workload" {
  source = "../../modules/databricks"
  name = local.name
  spark_version = var.spark_version
  node_type_id = var.node_type_id
}
