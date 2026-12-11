#!/usr/bin/env bash
# Summarise a saved plan without printing attribute values (safe for public logs).
#
# Usage: scripts/plan-report.sh <stack> <planfile> summary|fingerprint|drift
#   summary      Markdown table of resources to create/update/replace/delete/import
#   fingerprint  sha256 of the (address, actions) set; used to check that the
#                plan applied matches the plan that was approved
#   drift        Markdown table of resources changed outside Terraform (refresh-only plans)
set -euo pipefail

[[ $# -eq 3 ]] || { sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'; exit 64; }
stack=$1 plan=$2 mode=$3
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

json=$(terraform -chdir="$root/stacks/$stack" show -json "$plan")

changes='[.resource_changes[]?
  | select(.change.actions != ["no-op"] or .change.importing != null)
  | {address, actions: (if .change.importing != null and .change.actions == ["no-op"] then ["import"] else .change.actions end)}]
  | sort_by(.address)'

case "$mode" in
  fingerprint)
    jq -c "$changes" <<<"$json" | sha256sum | cut -d' ' -f1
    ;;
  summary)
    jq -r "$changes"' as $c
      | ($c | map(select(.actions | index("delete"))) | length) as $del
      | "**\($c | length) resource change(s)**" + (if $del > 0 then " — ⚠️ \($del) destroy/replace" else "" end),
        "",
        (if ($c | length) > 0 then "| Action | Resource |\n|---|---|" else "No changes." end),
        ($c[] | "| \(.actions | join(" → ")) | `\(.address)` |")' <<<"$json"
    ;;
  drift)
    jq -r '[.resource_drift[]? | {address, actions: .change.actions}] as $d
      | "**\($d | length) resource(s) changed outside Terraform**",
        "",
        (if ($d | length) > 0 then "| Change | Resource |\n|---|---|" else "No drift." end),
        ($d[] | "| \(.actions | join(", ")) | `\(.address)` |")' <<<"$json"
    ;;
  *) echo "unknown mode: $mode" >&2; exit 64 ;;
esac
