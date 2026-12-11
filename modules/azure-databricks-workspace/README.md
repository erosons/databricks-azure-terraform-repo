# azure-databricks-workspace

Premium, VNet-injected Azure Databricks workspace with secure cluster connectivity (no public IPs). `public_network_access_enabled = false` requires front-end Private Link, which this repository does not deploy yet.

## Usage

```hcl
module "workspace" {
  source              = "../../modules/azure-databricks-workspace"
  name                = "gwd-dev"
  resource_group_name = azurerm_resource_group.this.name
  location            = "eastus2"
  network             = module.network.databricks_network
}
```

Inputs and outputs are documented in `variables.tf` and `outputs.tf`.
