terraform {
  required_version = ">= 1.9, < 2.0"

  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = "~> 1.70"
    }
  }

  # State key convention: <environment>/workspace.tfstate
  backend "azurerm" {}
}

data "terraform_remote_state" "foundation" {
  backend = "azurerm"
  config = merge(var.state_backend, {
    key              = "${var.environment}/foundation.tfstate"
    use_azuread_auth = true
  })
}

# Auth comes from the environment: azure-cli locally, github-oidc-azure in CI.
# azure_workspace_resource_id lets an Azure identity with Contributor on the
# workspace sign in as workspace admin.
provider "databricks" {
  host                        = data.terraform_remote_state.foundation.outputs.workspace.url
  azure_workspace_resource_id = data.terraform_remote_state.foundation.outputs.workspace.resource_id
}
