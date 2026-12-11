# Azure Databricks Enterprise Landing Zone

Azure-only Premium workspaces: sbx, dev, qa, uat, prd. Deploy foundation per environment, account once per region, then workspace per environment. Separate remote state keys and deployment identities. Shared regional metastore is not a hard security boundary. This is a reference under validation, not production certified.

See docs/DEPLOYMENT.md. No automatic apply. Public network access is a sandbox baseline, not a private production topology. Do not deploy production before private endpoints, DNS, egress, identity and isolation are verified.
