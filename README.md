# Azure Databricks Enterprise Landing Zone

Azure-only Premium workspaces: sbx, dev, qa, uat, prd. Deploy foundation per environment, account once per region, then workspace per environment. Separate remote state keys and deployment identities. Shared regional metastore is not a hard security boundary. This is a reference under validation, not production certified.

See docs/DEPLOYMENT.md. No automatic apply. Public network access is a sandbox baseline, not a private production topology. Do not deploy production before private endpoints, DNS, egress, identity and isolation are verified.


## 1. Repository structure

```text
databricks-azure-terraform-repo/
├── .github/workflows/
│   ├── terraform-validate.yml
│   └── terraform-drift.yml
├── docs/
│   └── DEPLOYMENT.md
├── environments/
│   ├── sbx.foundation.tfvars.example
│   ├── dev.foundation.tfvars.example
│   ├── qa.foundation.tfvars.example
│   ├── uat.foundation.tfvars.example
│   └── prd.foundation.tfvars.example
├── modules/
│   ├── azure/
│   │   ├── shared.tf
│   │   ├── network-dns.tf
│   │   └── versions.tf
│   └── databricks/
│       └── main.tf
├── stacks/
│   ├── account/main.tf
│   ├── foundation/
│   │   ├── shared.tf
│   │   └── versions.tf
│   └── workspace/main.tf
├── .gitignore
└── README.md
```

## 2. Resource and module strategy

Azure resources belong in shared.tf; networking and DNS stay together in network-dns.tf. Databricks resources belong in main.tf. Root stacks own provider configuration and remote state; child modules declare provider requirements but inherit provider configuration. Keep account governance regional, and foundation/workspace states independent for each environment.

To add a reusable Databricks module, create modules/sql-warehouse/main.tf, variables.tf, outputs.tf and versions.tf. Example main.tf:

```hcl
resource "databricks_sql_endpoint" "this" {
  name                      = var.name
  cluster_size              = "2X-Small"
  max_num_clusters          = 1
  auto_stop_mins            = 15
  warehouse_type            = "PRO"
  enable_serverless_compute = false
}
```

Declare name as a string variable and expose the warehouse ID. In versions.tf declare databricks/databricks as the required provider. Invoke the module from stacks/workspace/main.tf:

```hcl
module "reporting_sql" {
  source = "../../modules/sql-warehouse"
  name   = "${local.name}-reporting"
}
```

Use stable for_each keys for multiple instances, environment-specific inputs, and explicit outputs. Do not duplicate resources already owned by another module. When refactoring an existing resource into a module, use a moved block or reviewed state migration to avoid replacement. Run fmt, init, validate and plan before merging. Promote SBX → DEV → QA → UAT → PRD with approvals. PRD remains blocked until security hardening is complete.

## 3. Terraform state and drift management

Drift is a difference between previously recorded Terraform state and actual Azure or Databricks infrastructure. A normal plan additionally detects differences between configuration and infrastructure, including intentional code changes. Unmanaged resources are not automatically discovered by a refresh-only plan.

| Scenario | Action |
|---|---|
| UI change is unauthorized | Review normal plan and restore desired configuration through approved apply |
| UI change is approved | Update HCL, review plan and reconcile state through approved apply |
| Existing unmanaged resource | Add HCL and import into its owning state using an import block |
| Resource deleted outside Terraform | Investigate, then review recreation or intentional removal |
| Resource moved between modules | Use moved blocks and verify no unintended replacement |

Example commands (run from the owning stack with the correct backend and inputs):

```bash
terraform plan -refresh-only -detailed-exitcode -var-file=environment.tfvars
terraform plan -detailed-exitcode -var-file=environment.tfvars
terraform state list
```

Exit 0 means no changes, 2 means changes detected, 1 means an error. Never automatically apply a refresh-only plan or normal plan in response to drift. Avoid blanket ignore_changes; document exceptions and ownership. State and plan files may contain sensitive data. Never publish them in this public repository.

## 4. Automated drift detection

[Terraform drift detection](.github/workflows/terraform-drift.yml) runs daily at 12:00 UTC and supports manual dispatch from main. It checks 11 independent state scopes: five foundation, five workspace and one regional account. It runs refresh-only plans, fails on detected drift or errors, and never applies changes. Disabled environments are explicitly skipped. No raw plan or state is uploaded or printed.

Configure GitHub environments sbx, dev, qa, uat, prd and account. For each, set:

| Type | Name | Purpose |
|---|---|---|
| Secret | ARM_CLIENT_ID | Deployment identity |
| Secret | ARM_CLIENT_SECRET | Azure client secret |
| Secret | ARM_TENANT_ID | Entra tenant |
| Secret | ARM_SUBSCRIPTION_ID | Azure subscription |
| Variable | TF_STATE_RESOURCE_GROUP | Backend resource group |
| Variable | TF_STATE_STORAGE_ACCOUNT | Backend storage account |
| Variable | TF_STATE_CONTAINER | Backend container |
| Variable | TF_STATE_KEY_foundation | Existing foundation state key |
| Variable | TF_STATE_KEY_workspace | Existing workspace state key |
| Variable | TF_STATE_KEY_account | Existing regional account state key (account only) |
| Secret | TF_INPUT_JSON_foundation | JSON object matching foundation variables |
| Secret | TF_INPUT_JSON_workspace | JSON object matching workspace variables |
| Secret | TF_INPUT_JSON_account | JSON object matching account variables (account only) |
| Variable | DRIFT_ENABLED | Set true only after both applicable stacks have existing state |

Example foundation input JSON (illustrative only):

```json
{"environment":"sbx","prefix":"gwd","location":"eastus2","allow_public_reference":true}
```

Workspace inputs must include workspace_url, workspace_id, environment, prefix, storage_account_name, access_connector_id, uami_id, spark_version and node_type_id. Account inputs must include databricks_account_id, region, workspace_ids and application_ids; existing_metastore_id is optional. Use actual deployed values, not placeholders. The identity requires backend data access and sufficient Azure/Databricks read permissions; private endpoints require a runner with network connectivity. Coordinate the same concurrency group with future deployment workflows. GitHub environment approval rules may delay scheduled jobs.

Enable GitHub Actions failure notifications and assign drift triage ownership to the platform team. Review errors securely with an authorized local plan. The workflow has been added but not live-tested against Azure. It does not detect all unmanaged resources or configuration changes; use Azure Resource Graph and Databricks inventory APIs for complementary discovery.

## 5. Provider references

- [Databricks Terraform Registry](https://registry.terraform.io/providers/databricks/databricks/latest)
- [Databricks provider source](https://github.com/databricks/terraform-provider-databricks)
- [Terraform refresh-only planning](https://developer.hashicorp.com/terraform/cli/commands/plan)
