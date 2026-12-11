# azure-access-connector

Azure Databricks access connector with a user-assigned managed identity. Grant the identity storage roles (`identity_principal_id`) and pass `id` + `identity_id` to the Unity Catalog storage credential.

## Usage

```hcl
module "access_connector" {
  source              = "../../modules/azure-access-connector"
  name                = "gwd-dev"
  resource_group_name = azurerm_resource_group.this.name
  location            = "eastus2"
}
```

Inputs and outputs are documented in `variables.tf` and `outputs.tf`.
