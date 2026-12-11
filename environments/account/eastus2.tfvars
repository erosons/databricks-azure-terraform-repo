region = "eastus2"

# Azure allows one metastore per region. If one already exists, set its ID here
# (and optionally import it) instead of creating a new one.
# existing_metastore_id = "00000000-0000-0000-0000-000000000000"

# The deploying identity must be a member of this group.
metastore_owner = "grp-dbx-metastore-admins"

# Add an environment only after its foundation stack has been applied.
environments = {
  sbx = {
    workspace_admin_groups = ["grp-dbx-sbx-admins"]
    workspace_user_groups  = ["grp-dbx-engineers", "grp-dbx-analysts"]
  }
  dev = {
    workspace_admin_groups = ["grp-dbx-dev-admins"]
    workspace_user_groups  = ["grp-dbx-engineers", "grp-dbx-analysts"]
    # workload_application_id = "<entra-app-client-id>"
  }
  qa = {
    workspace_admin_groups = ["grp-dbx-qa-admins"]
    workspace_user_groups  = ["grp-dbx-engineers", "grp-dbx-analysts"]
  }
  uat = {
    workspace_admin_groups = ["grp-dbx-uat-admins"]
    workspace_user_groups  = ["grp-dbx-engineers", "grp-dbx-analysts"]
  }
  # prd = {
  #   workspace_admin_groups  = ["grp-dbx-prd-admins"]
  #   workspace_user_groups   = ["grp-dbx-analysts"]
  #   workload_application_id = "<entra-app-client-id>"
  # }
}
