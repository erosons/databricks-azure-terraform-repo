# Deployment and security gates

Use GitHub environment secrets ARM_CLIENT_ID, ARM_CLIENT_SECRET, ARM_TENANT_ID, ARM_SUBSCRIPTION_ID. Do not commit secrets or state. Azure subscription RBAC, Entra application creation rights, Databricks account admin and workspace/metastore permissions are separate prerequisites.

Bootstrap an Azure state account and container out of band; use Azure AD authentication and per-stack state keys. Deploy foundation for SBX first, pass outputs to account and workspace stacks. Use one regional account state, never one account state per environment. Import existing metastore assignments rather than duplicating them.

Run terraform init -backend=false and terraform validate in each stack before remote initialization. Run terraform plan with environment-specific variables and reviewed credentials. No apply workflow is included yet.

Production is intentionally blocked until private endpoints, private DNS, controlled egress, service credential bindings, federated identity, least privilege grants, diagnostics, budgets, and cross-workspace negative tests are implemented. Jobs are smoke examples, not production pipelines. No live Azure validation has been performed.

Provider references: https://registry.terraform.io/providers/databricks/databricks/latest and https://github.com/databricks/terraform-provider-databricks
