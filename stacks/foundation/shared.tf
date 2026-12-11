variable "environment" {
  type = string
  validation {
    condition = contains(["sbx","dev","qa","uat","prd"], var.environment)
    error_message = "Invalid environment."
  }
}
variable "prefix" { type = string }
variable "location" { type = string }
variable "allow_public_reference" {
  type = bool
  default = false
}
locals {
  networks = { sbx=10, dev=20, qa=30, uat=40, prd=50 }
}
module "azure" {
  source = "../../modules/azure"
  name = "${var.prefix}-${var.environment}"
  environment = var.environment
  location = var.location
  network_octet = local.networks[var.environment]
  allow_public_reference = var.allow_public_reference
}
output "workspace" { value = module.azure.workspace }
output "identity" { value = module.azure.identity }
output "storage" { value = module.azure.storage }
