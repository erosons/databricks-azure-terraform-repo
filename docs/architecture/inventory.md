# Platform inventory

<!-- GENERATED FILE: do not edit by hand. -->
<!-- Source: environments/**/*.tfvars and modules/*. Regenerate: python scripts/docs/generate_inventory.py -->

What the Terraform configuration declares for each environment, with names and paths derived the way the stacks derive them. This is the **as-designed** view; it does not read live state. For what actually exists, see the `drift` and `unmanaged-scan` workflow summaries.

Contents: [Environments](#environments) · [Account and metastores](#account-and-metastores) · [Workspace `sbx`](#workspace-sbx) · [Workspace `dev`](#workspace-dev) · [Workspace `qa`](#workspace-qa) · [Workspace `uat`](#workspace-uat) · [Workspace `prd`](#workspace-prd) · [Module catalogue](#module-catalogue)

## Environments

| Env | Region | VNet | Lake replication | Public workspace access | Resource group | Workspace | Lake account |
|---|---|---|---|---|---|---|---|
| `sbx` | eastus2 | `10.10.0.0/20` | LRS | yes | `rg-gwd-sbx` | `dbw-gwd-sbx` | `stgwdsbx…` |
| `dev` | eastus2 | `10.20.0.0/20` | ZRS | yes | `rg-gwd-dev` | `dbw-gwd-dev` | `stgwddev…` |
| `qa` | eastus2 | `10.30.0.0/20` | ZRS | yes | `rg-gwd-qa` | `dbw-gwd-qa` | `stgwdqa…` |
| `uat` | eastus2 | `10.40.0.0/20` | ZRS | yes | `rg-gwd-uat` | `dbw-gwd-uat` | `stgwduat…` |
| `prd` | eastus2 | `10.50.0.0/20` | ZRS | no | `rg-gwd-prd` | `dbw-gwd-prd` | `stgwdprd…` |

Every environment also gets: two delegated /24 subnets, an NSG, a NAT gateway, an access connector with a user-assigned identity (`Storage Blob Data Contributor` on the lake), and lake containers `managed` and `external`.

## Account and metastores

### eastus2

- Metastore: `metastore-eastus2` (created)
- Metastore owner: `grp-dbx-metastore-admins`

| Env attached | Workspace admins | Workspace users | Workload SP |
|---|---|---|---|
| `sbx` | `grp-dbx-sbx-admins` | `grp-dbx-engineers`, `grp-dbx-analysts` | no |
| `dev` | `grp-dbx-dev-admins` | `grp-dbx-engineers`, `grp-dbx-analysts` | no |
| `qa` | `grp-dbx-qa-admins` | `grp-dbx-engineers`, `grp-dbx-analysts` | no |
| `uat` | `grp-dbx-uat-admins` | `grp-dbx-engineers`, `grp-dbx-analysts` | no |

## Workspace `sbx`

- Metastore check: account stack output
- Default owner of Unity Catalog objects: `grp-dbx-sbx-admins`
- Storage credential: `sc-gwd-sbx`; external locations: `el-gwd-sbx-managed`, `el-gwd-sbx-external`

### Unity Catalog hierarchy

```
metastore (account stack)
├── gwd_sbx_sales  [root: managed/sales/]
│   ├── bronze
│   │   ├── landing  (external volume)
│   │   └── checkpoints  (managed volume)
│   ├── silver
│   └── gold
└── gwd_sbx_finance  [root: managed/finance/]
    ├── raw
    │   └── erp_exports  (external volume)
    └── curated
```

### Volumes

| Volume | Type | Location | Owner |
|---|---|---|---|
| `gwd_sbx_sales.bronze.landing` | EXTERNAL | `external/sales/bronze/landing/` | `grp-dbx-sbx-admins` |
| `gwd_sbx_sales.bronze.checkpoints` | MANAGED | chosen by Unity Catalog under the catalog root | `grp-dbx-sbx-admins` |
| `gwd_sbx_finance.raw.erp_exports` | EXTERNAL | `external/finance/erp/exports/` | `grp-dbx-sbx-admins` |

### Grants

Authoritative: anything not listed here is revoked on apply.

| Securable | Principal | Privileges |
|---|---|---|
| external location `el-gwd-sbx-external` | `grp-dbx-engineers` | READ_FILES, CREATE_EXTERNAL_TABLE, CREATE_EXTERNAL_VOLUME |
| catalog `gwd_sbx_sales` | `grp-dbx-engineers` | USE_CATALOG, USE_SCHEMA, SELECT, MODIFY, CREATE_TABLE, CREATE_VOLUME, READ_VOLUME |
| catalog `gwd_sbx_sales` | `grp-dbx-analysts` | USE_CATALOG, USE_SCHEMA, SELECT |
| volume `gwd_sbx_sales.bronze.landing` | `grp-dbx-engineers` | READ_VOLUME, WRITE_VOLUME |
| catalog `gwd_sbx_finance` | `grp-dbx-engineers` | USE_CATALOG, USE_SCHEMA, SELECT, MODIFY, CREATE_TABLE, CREATE_VOLUME, READ_VOLUME |

### Cluster policies

| Policy | Cluster type | Node types | Max workers | CAN_USE |
|---|---|---|---|---|
| `gwd-sbx-jobs` | job | `Standard_D4ds_v5`, `Standard_D8ds_v5` | 8 | `grp-dbx-engineers` |
| `gwd-sbx-interactive` | all-purpose | `Standard_D4ds_v5` | 2 | `grp-dbx-engineers` |

### SQL warehouses

| Warehouse | Size | Max clusters | Auto stop | Serverless | CAN_USE | CAN_MANAGE |
|---|---|---|---|---|---|---|
| `gwd-sbx-analytics` | 2X-Small | 1 | 15 min | no | `grp-dbx-analysts`, `grp-dbx-engineers` | `grp-dbx-sbx-admins` |

## Workspace `dev`

- Metastore check: account stack output
- Default owner of Unity Catalog objects: `grp-dbx-dev-admins`
- Storage credential: `sc-gwd-dev`; external locations: `el-gwd-dev-managed`, `el-gwd-dev-external`

### Unity Catalog hierarchy

```
metastore (account stack)
├── gwd_dev_sales  [root: managed/sales/]
│   ├── bronze
│   │   ├── landing  (external volume)
│   │   └── checkpoints  (managed volume)
│   ├── silver
│   └── gold
└── gwd_dev_finance  [root: managed/finance/]
    ├── raw
    │   └── erp_exports  (external volume)
    └── curated
```

### Volumes

| Volume | Type | Location | Owner |
|---|---|---|---|
| `gwd_dev_sales.bronze.landing` | EXTERNAL | `external/sales/bronze/landing/` | `grp-dbx-dev-admins` |
| `gwd_dev_sales.bronze.checkpoints` | MANAGED | chosen by Unity Catalog under the catalog root | `grp-dbx-dev-admins` |
| `gwd_dev_finance.raw.erp_exports` | EXTERNAL | `external/finance/erp/exports/` | `grp-dbx-dev-admins` |

### Grants

Authoritative: anything not listed here is revoked on apply.

| Securable | Principal | Privileges |
|---|---|---|
| external location `el-gwd-dev-external` | `grp-dbx-engineers` | READ_FILES, CREATE_EXTERNAL_TABLE, CREATE_EXTERNAL_VOLUME |
| catalog `gwd_dev_sales` | `grp-dbx-engineers` | USE_CATALOG, USE_SCHEMA, SELECT, MODIFY, CREATE_TABLE, CREATE_VOLUME, READ_VOLUME |
| catalog `gwd_dev_sales` | `grp-dbx-analysts` | USE_CATALOG, USE_SCHEMA, SELECT |
| volume `gwd_dev_sales.bronze.landing` | `grp-dbx-engineers` | READ_VOLUME, WRITE_VOLUME |
| catalog `gwd_dev_finance` | `grp-dbx-engineers` | USE_CATALOG, USE_SCHEMA, SELECT, MODIFY, CREATE_TABLE, CREATE_VOLUME, READ_VOLUME |

### Cluster policies

| Policy | Cluster type | Node types | Max workers | CAN_USE |
|---|---|---|---|---|
| `gwd-dev-jobs` | job | `Standard_D4ds_v5`, `Standard_D8ds_v5` | 8 | `grp-dbx-engineers` |
| `gwd-dev-interactive` | all-purpose | `Standard_D4ds_v5` | 2 | `grp-dbx-engineers` |

### SQL warehouses

| Warehouse | Size | Max clusters | Auto stop | Serverless | CAN_USE | CAN_MANAGE |
|---|---|---|---|---|---|---|
| `gwd-dev-analytics` | 2X-Small | 1 | 15 min | no | `grp-dbx-analysts`, `grp-dbx-engineers` | `grp-dbx-dev-admins` |

## Workspace `qa`

- Metastore check: account stack output
- Default owner of Unity Catalog objects: `grp-dbx-qa-admins`
- Storage credential: `sc-gwd-qa`; external locations: `el-gwd-qa-managed`, `el-gwd-qa-external`

### Unity Catalog hierarchy

```
metastore (account stack)
├── gwd_qa_sales  [root: managed/sales/]
│   ├── bronze
│   │   ├── landing  (external volume)
│   │   └── checkpoints  (managed volume)
│   ├── silver
│   └── gold
└── gwd_qa_finance  [root: managed/finance/]
    ├── raw
    │   └── erp_exports  (external volume)
    └── curated
```

### Volumes

| Volume | Type | Location | Owner |
|---|---|---|---|
| `gwd_qa_sales.bronze.landing` | EXTERNAL | `external/sales/bronze/landing/` | `grp-dbx-qa-admins` |
| `gwd_qa_sales.bronze.checkpoints` | MANAGED | chosen by Unity Catalog under the catalog root | `grp-dbx-qa-admins` |
| `gwd_qa_finance.raw.erp_exports` | EXTERNAL | `external/finance/erp/exports/` | `grp-dbx-qa-admins` |

### Grants

Authoritative: anything not listed here is revoked on apply.

| Securable | Principal | Privileges |
|---|---|---|
| external location `el-gwd-qa-external` | `grp-dbx-engineers` | READ_FILES, CREATE_EXTERNAL_TABLE, CREATE_EXTERNAL_VOLUME |
| catalog `gwd_qa_sales` | `grp-dbx-engineers` | USE_CATALOG, USE_SCHEMA, SELECT, MODIFY, CREATE_TABLE, CREATE_VOLUME, READ_VOLUME |
| catalog `gwd_qa_sales` | `grp-dbx-analysts` | USE_CATALOG, USE_SCHEMA, SELECT |
| volume `gwd_qa_sales.bronze.landing` | `grp-dbx-engineers` | READ_VOLUME, WRITE_VOLUME |
| catalog `gwd_qa_finance` | `grp-dbx-engineers` | USE_CATALOG, USE_SCHEMA, SELECT, MODIFY, CREATE_TABLE, CREATE_VOLUME, READ_VOLUME |

### Cluster policies

| Policy | Cluster type | Node types | Max workers | CAN_USE |
|---|---|---|---|---|
| `gwd-qa-jobs` | job | `Standard_D4ds_v5`, `Standard_D8ds_v5` | 8 | `grp-dbx-engineers` |
| `gwd-qa-interactive` | all-purpose | `Standard_D4ds_v5` | 2 | `grp-dbx-engineers` |

### SQL warehouses

| Warehouse | Size | Max clusters | Auto stop | Serverless | CAN_USE | CAN_MANAGE |
|---|---|---|---|---|---|---|
| `gwd-qa-analytics` | 2X-Small | 1 | 15 min | no | `grp-dbx-analysts`, `grp-dbx-engineers` | `grp-dbx-qa-admins` |

## Workspace `uat`

- Metastore check: account stack output
- Default owner of Unity Catalog objects: `grp-dbx-uat-admins`
- Storage credential: `sc-gwd-uat`; external locations: `el-gwd-uat-managed`, `el-gwd-uat-external`

### Unity Catalog hierarchy

```
metastore (account stack)
├── gwd_uat_sales  [root: managed/sales/]
│   ├── bronze
│   │   ├── landing  (external volume)
│   │   └── checkpoints  (managed volume)
│   ├── silver
│   └── gold
└── gwd_uat_finance  [root: managed/finance/]
    ├── raw
    │   └── erp_exports  (external volume)
    └── curated
```

### Volumes

| Volume | Type | Location | Owner |
|---|---|---|---|
| `gwd_uat_sales.bronze.landing` | EXTERNAL | `external/sales/bronze/landing/` | `grp-dbx-uat-admins` |
| `gwd_uat_sales.bronze.checkpoints` | MANAGED | chosen by Unity Catalog under the catalog root | `grp-dbx-uat-admins` |
| `gwd_uat_finance.raw.erp_exports` | EXTERNAL | `external/finance/erp/exports/` | `grp-dbx-uat-admins` |

### Grants

Authoritative: anything not listed here is revoked on apply.

| Securable | Principal | Privileges |
|---|---|---|
| external location `el-gwd-uat-external` | `grp-dbx-engineers` | READ_FILES, CREATE_EXTERNAL_TABLE, CREATE_EXTERNAL_VOLUME |
| catalog `gwd_uat_sales` | `grp-dbx-engineers` | USE_CATALOG, USE_SCHEMA, SELECT, MODIFY, CREATE_TABLE, CREATE_VOLUME, READ_VOLUME |
| catalog `gwd_uat_sales` | `grp-dbx-analysts` | USE_CATALOG, USE_SCHEMA, SELECT |
| volume `gwd_uat_sales.bronze.landing` | `grp-dbx-engineers` | READ_VOLUME, WRITE_VOLUME |
| catalog `gwd_uat_finance` | `grp-dbx-engineers` | USE_CATALOG, USE_SCHEMA, SELECT, MODIFY, CREATE_TABLE, CREATE_VOLUME, READ_VOLUME |

### Cluster policies

| Policy | Cluster type | Node types | Max workers | CAN_USE |
|---|---|---|---|---|
| `gwd-uat-jobs` | job | `Standard_D4ds_v5`, `Standard_D8ds_v5` | 8 | `grp-dbx-engineers` |
| `gwd-uat-interactive` | all-purpose | `Standard_D4ds_v5` | 2 | `grp-dbx-engineers` |

### SQL warehouses

| Warehouse | Size | Max clusters | Auto stop | Serverless | CAN_USE | CAN_MANAGE |
|---|---|---|---|---|---|---|
| `gwd-uat-analytics` | 2X-Small | 1 | 15 min | no | `grp-dbx-analysts`, `grp-dbx-engineers` | `grp-dbx-uat-admins` |

## Workspace `prd`

- Metastore check: account stack output
- Default owner of Unity Catalog objects: `grp-dbx-prd-admins`
- Storage credential: `sc-gwd-prd`; external locations: `el-gwd-prd-managed`, `el-gwd-prd-external`

### Unity Catalog hierarchy

```
metastore (account stack)
├── gwd_prd_sales  [root: managed/sales/]
│   ├── bronze
│   │   ├── landing  (external volume)
│   │   └── checkpoints  (managed volume)
│   ├── silver
│   └── gold
└── gwd_prd_finance  [root: managed/finance/]
    ├── raw
    │   └── erp_exports  (external volume)
    └── curated
```

### Volumes

| Volume | Type | Location | Owner |
|---|---|---|---|
| `gwd_prd_sales.bronze.landing` | EXTERNAL | `external/sales/bronze/landing/` | `grp-dbx-prd-admins` |
| `gwd_prd_sales.bronze.checkpoints` | MANAGED | chosen by Unity Catalog under the catalog root | `grp-dbx-prd-admins` |
| `gwd_prd_finance.raw.erp_exports` | EXTERNAL | `external/finance/erp/exports/` | `grp-dbx-prd-admins` |

### Grants

Authoritative: anything not listed here is revoked on apply.

| Securable | Principal | Privileges |
|---|---|---|
| external location `el-gwd-prd-external` | `grp-dbx-engineers` | READ_FILES, CREATE_EXTERNAL_TABLE, CREATE_EXTERNAL_VOLUME |
| catalog `gwd_prd_sales` | `grp-dbx-engineers` | USE_CATALOG, USE_SCHEMA, SELECT |
| catalog `gwd_prd_sales` | `grp-dbx-analysts` | USE_CATALOG, USE_SCHEMA, SELECT |
| volume `gwd_prd_sales.bronze.landing` | `grp-dbx-engineers` | READ_VOLUME |
| catalog `gwd_prd_finance` | `grp-dbx-engineers` | USE_CATALOG, USE_SCHEMA, SELECT |

### Cluster policies

| Policy | Cluster type | Node types | Max workers | CAN_USE |
|---|---|---|---|---|
| `gwd-prd-jobs` | job | `Standard_D4ds_v5`, `Standard_D8ds_v5` | 8 | `grp-dbx-engineers` |
| `gwd-prd-interactive` | all-purpose | `Standard_D4ds_v5` | 2 | `grp-dbx-engineers` |

### SQL warehouses

| Warehouse | Size | Max clusters | Auto stop | Serverless | CAN_USE | CAN_MANAGE |
|---|---|---|---|---|---|---|
| `gwd-prd-analytics` | Small | 2 | 15 min | no | `grp-dbx-analysts`, `grp-dbx-engineers` | `grp-dbx-prd-admins` |

## Module catalogue

| Module | Purpose | Resources | Required inputs | Outputs |
|---|---|---|---|---|
| [`azure-access-connector`](../../modules/azure-access-connector/) | Azure Databricks access connector with a user-assigned managed identity. | `azurerm_databricks_access_connector`, `azurerm_user_assigned_identity` | `name`, `resource_group_name`, `location` | `id`, `identity_id`, `identity_principal_id` |
| [`azure-databricks-workspace`](../../modules/azure-databricks-workspace/) | Premium, VNet-injected Azure Databricks workspace with secure cluster connectivity (no public IPs). | `azurerm_databricks_workspace` | `name`, `resource_group_name`, `location`, `network` | `resource_id`, `workspace_id`, `url` |
| [`azure-network`](../../modules/azure-network/) | VNet for Azure Databricks VNet injection: two delegated /24 subnets (host, container), a shared NSG (rules managed by Databricks), a `Microsoft.Storage` service endpoint and an optional NAT gateway for a stable egress IP. | `azurerm_nat_gateway`, `azurerm_nat_gateway_public_ip_association`, `azurerm_network_security_group`, `azurerm_public_ip`, `azurerm_subnet`, `azurerm_subnet_nat_gateway_association`, `azurerm_subnet_network_security_group_association`, `azurerm_virtual_network` | `name`, `resource_group_name`, `location`, `address_space` | `vnet_id`, `subnet_ids`, `databricks_network`, `nat_public_ip` |
| [`azure-storage`](../../modules/azure-storage/) | ADLS Gen2 account for Unity Catalog: identity-only access (no shared keys or local users), OAuth by default, TLS 1.2, infrastructure encryption, soft delete, and a firewall that defaults to Deny (allowed subnets, IPs and resource instances such as the access connector). | `azurerm_storage_account`, `azurerm_storage_container` | `name`, `resource_group_name`, `location` | `id`, `name`, `container_urls` |
| [`databricks-cluster-policy`](../../modules/databricks-cluster-policy/) | Cluster policy with sensible guardrails (node-type allowlist, worker cap, Unity Catalog access modes, auto-termination for all-purpose clusters, optional DBU ceiling, forced cost tags) and authoritative `CAN_USE` permissions. | `databricks_cluster_policy`, `databricks_permissions` | `name`, `allowed_node_types` | `id`, `name` |
| [`databricks-sql-warehouse`](../../modules/databricks-sql-warehouse/) | Pro SQL warehouse (classic or serverless) with auto-stop, custom tags and authoritative `CAN_USE`/`CAN_MANAGE` permissions. | `databricks_permissions`, `databricks_sql_endpoint` | `name` | `id`, `name` |
| [`databricks-uc-catalog`](../../modules/databricks-uc-catalog/) | One Unity Catalog catalog with its schemas and volumes, workspace binding (isolated mode), owners and authoritative grants at every level. | `databricks_catalog`, `databricks_grants`, `databricks_schema`, `databricks_volume`, `databricks_workspace_binding` | `name`, `workspace_id`, `storage_root` | `name`, `schemas`, `volumes` |
| [`databricks-uc-storage`](../../modules/databricks-uc-storage/) | Storage access for one workspace's Unity Catalog objects: a storage credential backed by the Azure access connector, external locations (for example `managed` and `external`), workspace bindings for isolated mode, and authoritative grants for each location. | `databricks_external_location`, `databricks_grants`, `databricks_storage_credential`, `databricks_workspace_binding` | `workspace_id`, `access_connector_id`, `managed_identity_id`, `storage_credential_name`, `external_location_name_prefix`, `external_locations` | `storage_credential_name`, `external_location_names`, `external_location_urls` |
