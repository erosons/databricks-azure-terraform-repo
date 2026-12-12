# Top of the hierarchy. The metastore itself and its assignment to this
# workspace live in the account stack; here we only verify that the workspace
# is attached to the metastore we expect before creating anything in it.

data "databricks_current_metastore" "this" {}

# Expected metastore: unity_catalog.metastore_id if set, otherwise the account
# stack's output (state key account/<region>.tfstate).
data "terraform_remote_state" "account" {
  count = var.unity_catalog.metastore_id == null && try(local.foundation.location, null) != null ? 1 : 0

  backend = "azurerm"
  config = merge(var.state_backend, {
    key              = "account/${local.foundation.location}.tfstate"
    use_azuread_auth = true
  })
}

locals {
  expected_metastore_id = (
    var.unity_catalog.metastore_id != null
    ? var.unity_catalog.metastore_id
    : try(data.terraform_remote_state.account[0].outputs.metastore_id, null)
  )
}

# Every Unity Catalog object depends on this, so a mismatch stops the plan
# before anything is created in the wrong metastore.
resource "terraform_data" "metastore_guard" {
  input = data.databricks_current_metastore.this.id

  lifecycle {
    precondition {
      condition     = local.expected_metastore_id == null || local.expected_metastore_id == data.databricks_current_metastore.this.id
      error_message = "Workspace ${local.foundation.workspace.id} is attached to metastore ${data.databricks_current_metastore.this.id}, expected ${coalesce(local.expected_metastore_id, "unknown")}. Check unity_catalog.metastore_id and the account stack's metastore assignment."
    }
  }
}
