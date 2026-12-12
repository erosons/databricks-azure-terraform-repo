# One-time setup

Do this once per tenant. Everything here happens outside Terraform: it is what Terraform needs in order to run.

## 1. State storage

Create a storage account for Terraform state in a separate resource group, with shared keys disabled and versioning plus soft delete enabled:

```bash
az group create -n rg-tfstate -l eastus2
az storage account create -n <sttfstate> -g rg-tfstate -l eastus2 \
  --sku Standard_ZRS --min-tls-version TLS1_2 \
  --allow-shared-key-access false --allow-blob-public-access false
az storage account blob-service-properties update -n <sttfstate> -g rg-tfstate \
  --enable-versioning true --enable-delete-retention true --delete-retention-days 30
az storage container create -n tfstate --account-name <sttfstate> --auth-mode login
```

## 2. Identities (Entra ID)

Create one app registration per environment and role. Two is the minimum: you can reuse one identity for both roles in `sbx`.

| Identity | Used by GitHub environment | Azure roles | Databricks |
|---|---|---|---|
| `tf-<env>-plan` | `<env>-plan` | **Reader** on the subscription or RG; **Storage Blob Data Reader** on the state container | Workspace user; read access to the objects it plans |
| `tf-<env>-deploy` | `<env>` | **Contributor** + **User Access Administrator** (role assignments) on the environment RG scope; **Storage Blob Data Contributor** on the state container | Workspace admin (it gets this automatically through Contributor on the workspace); member of `securable_owner` |
| `tf-account-plan` / `tf-account-deploy` | `account-plan` / `account` | State container access as above | **Account admin**; member of `metastore_owner` |

Notes:
- The plan identities also need **Storage Blob Data Contributor** on the state container if you plan with locking enabled (Terraform takes a lease). Read-only works if you add `-lock=false` to plan runs.
- Each foundation deploy identity creates a role assignment on the lake, so it needs `Microsoft.Authorization/roleAssignments/write`. Scope **User Access Administrator** to the environment RG, or use a custom role.
- Both identities must be able to read every foundation state, because the account and workspace stacks read it. Workspace identities also read `account/<region>.tfstate` for the metastore check.

### Federated credentials (no secrets)

On each app registration, add a federated credential for GitHub Actions with entity type **Environment**:

| App | Subject |
|---|---|
| `tf-dev-plan` | `repo:<org>/<repo>:environment:dev-plan` |
| `tf-dev-deploy` | `repo:<org>/<repo>:environment:dev` |
| `tf-account-plan` | `repo:<org>/<repo>:environment:account-plan` |
| … | … |

```bash
az ad app federated-credential create --id <app-object-id> --parameters '{
  "name": "github-dev",
  "issuer": "https://token.actions.githubusercontent.com",
  "subject": "repo:<org>/<repo>:environment:dev",
  "audiences": ["api://AzureADTokenExchange"]
}'
```

## 3. Databricks account

- Turn on **automatic identity management**, or SCIM provisioning from Entra ID, so the groups in `environments/*` exist at account level.
- Add `tf-account-deploy` as an **account admin**, and add it to `metastore_owner`.
- If the region already has a metastore, put its ID in `existing_metastore_id`.

## 4. GitHub

Create these **environments**: `sbx-plan`, `sbx`, `dev-plan`, `dev`, `qa-plan`, `qa`, `uat-plan`, `uat`, `prd-plan`, `prd`, `account-plan`, `account`.

- On `dev`, `qa`, `uat`, `prd` and `account`, add **required reviewers** and restrict deployment to the `main` branch.
- `*-plan` environments have no reviewers.

**Variables** (all non-secret). Set them per environment, or set the shared ones at repository level:

| Variable | Where | Example |
|---|---|---|
| `ARM_CLIENT_ID` | each environment | client ID of that environment's identity |
| `ARM_TENANT_ID` | repository | tenant GUID |
| `ARM_SUBSCRIPTION_ID` | repository or environment | subscription GUID |
| `TF_STATE_RESOURCE_GROUP` | repository | `rg-tfstate` |
| `TF_STATE_STORAGE_ACCOUNT` | repository | `sttfstate` |
| `TF_STATE_CONTAINER` | repository | `tfstate` |
| `DATABRICKS_ACCOUNT_ID` | `account`, `account-plan` | account GUID |
| `DRIFT_ENABLED` | each `*-plan` environment | `true` once that environment's states exist |

There are **no repository or environment secrets**.

## 5. Configuration

Edit `environments/`:
- `prefix` (default `gwd`). Also update `PREFIX` in `.github/workflows/unmanaged-scan.yml`.
- `location` and `address_space`: these must not overlap with each other or with on-prem ranges.
- Group names (`grp-dbx-*`).
- `environments/account/eastus2.tfvars`: list only environments whose foundation is already deployed. For another region, add `environments/account/<region>.tfvars` and a matching drift matrix entry.

Then commit, open a PR, and let `ci` pass.
