# azure-network

VNet for Azure Databricks VNet injection: two delegated /24 subnets (host, container), a shared NSG (rules managed by Databricks), a `Microsoft.Storage` service endpoint and an optional NAT gateway for a stable egress IP.

## Usage

```hcl
module "network" {
  source              = "../../modules/azure-network"
  name                = "gwd-dev"
  resource_group_name = azurerm_resource_group.this.name
  location            = "eastus2"
  address_space       = "10.20.0.0/20"
}
# module.network.databricks_network -> azure-databricks-workspace
```

Inputs and outputs are documented in `variables.tf` and `outputs.tf`.
