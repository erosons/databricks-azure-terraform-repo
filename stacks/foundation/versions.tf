terraform {
  required_version = ">= 1.9, < 2.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.20"
    }
  }

  # Partial configuration; scripts/tf.sh supplies the rest.
  # State key convention: <environment>/foundation.tfstate
  backend "azurerm" {}
}

provider "azurerm" {
  features {}
  storage_use_azuread = true # the lake has shared keys disabled
}
