#!/usr/bin/env bash
# Run Terraform for one stack/target with the right backend key and tfvars.
#
# Usage: scripts/tf.sh <stack> <target> <terraform-command> [args...]
#   stack   foundation | workspace | account
#   target  sbx|dev|qa|uat|prd for foundation/workspace; a region (e.g. eastus2) for account
#
# Required environment:
#   TF_STATE_RESOURCE_GROUP, TF_STATE_STORAGE_ACCOUNT, TF_STATE_CONTAINER
#   account stack only: TF_VAR_databricks_account_id
#
# Examples:
#   scripts/tf.sh foundation dev init
#   scripts/tf.sh foundation dev plan -out=tfplan
#   scripts/tf.sh foundation dev apply tfplan
#   scripts/tf.sh workspace  dev import 'module.unity_catalog.databricks_catalog.this' gwd_dev
#   scripts/tf.sh account eastus2 plan
set -euo pipefail

usage() { sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'; exit 64; }
[[ $# -ge 3 ]] || usage

stack=$1 target=$2 cmd=$3
shift 3
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

: "${TF_STATE_RESOURCE_GROUP:?set TF_STATE_RESOURCE_GROUP}"
: "${TF_STATE_STORAGE_ACCOUNT:?set TF_STATE_STORAGE_ACCOUNT}"
: "${TF_STATE_CONTAINER:?set TF_STATE_CONTAINER}"

case "$stack" in
  foundation | workspace)
    [[ $target =~ ^(sbx|dev|qa|uat|prd)$ ]] || { echo "unknown environment: $target" >&2; exit 64; }
    key="${target}/${stack}.tfstate"
    varfile="$root/environments/${target}/${stack}.tfvars"
    ;;
  account)
    key="account/${target}.tfstate"
    varfile="$root/environments/account/${target}.tfvars"
    ;;
  *) echo "unknown stack: $stack" >&2; exit 64 ;;
esac
[[ -f $varfile ]] || { echo "missing $varfile" >&2; exit 66; }

# Read by the account/workspace stacks to locate foundation state.
export TF_VAR_state_backend="{resource_group_name=\"${TF_STATE_RESOURCE_GROUP}\",storage_account_name=\"${TF_STATE_STORAGE_ACCOUNT}\",container_name=\"${TF_STATE_CONTAINER}\"}"
export TF_IN_AUTOMATION=${TF_IN_AUTOMATION:-1}

cd "$root/stacks/$stack"

case "$cmd" in
  init)
    exec terraform init -input=false -reconfigure \
      -backend-config="resource_group_name=${TF_STATE_RESOURCE_GROUP}" \
      -backend-config="storage_account_name=${TF_STATE_STORAGE_ACCOUNT}" \
      -backend-config="container_name=${TF_STATE_CONTAINER}" \
      -backend-config="key=${key}" \
      -backend-config="use_azuread_auth=true" \
      "$@"
    ;;
  apply)
    # A saved plan already contains its variables; -var-file is not allowed with it.
    if [[ $# -gt 0 && -f ${!#} ]]; then
      exec terraform apply -input=false "$@"
    fi
    exec terraform apply -input=false -var-file="$varfile" "$@"
    ;;
  plan | import | refresh | destroy)
    exec terraform "$cmd" -input=false -var-file="$varfile" "$@"
    ;;
  console)
    exec terraform console -var-file="$varfile" "$@"
    ;;
  *)
    exec terraform "$cmd" "$@"
    ;;
esac
