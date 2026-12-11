# azure-storage

ADLS Gen2 account for Unity Catalog: identity-only access (no shared keys or local users), OAuth by default, TLS 1.2, infrastructure encryption, soft delete, and a firewall that defaults to Deny (allowed subnets, IPs and resource instances such as the access connector). Containers are created through ARM, so no data-plane access is needed.

## Usage

```hcl
module "storage" {
  source               = "../../modules/azure-storage"
  name                 = "stgwddev1a2b3c"
  resource_group_name  = azurerm_resource_group.this.name
  location             = "eastus2"
  allowed_subnet_ids   = values(module.network.subnet_ids)
  trusted_resource_ids = [module.access_connector.id]
}
```

Inputs and outputs are documented in `variables.tf` and `outputs.tf`.
