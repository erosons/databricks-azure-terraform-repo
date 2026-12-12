#!/usr/bin/env python3
"""List Databricks objects in a workspace that no Terraform state manages.

Read-only. Prints a Markdown report to stdout and exits 0; the caller decides
whether findings should fail a job.

  python discovery/find_unmanaged.py --managed-ids managed_ids.txt --prefix gwd

Authentication uses the standard Databricks SDK chain (DATABRICKS_HOST plus
azure-cli locally, or DATABRICKS_AUTH_TYPE=github-oidc-azure in CI).
"""
from __future__ import annotations

import argparse
import re
import sys

from databricks.sdk import WorkspaceClient

ENVIRONMENTS = "sbx|dev|qa|uat|prd"
SYSTEM_CATALOGS = {"system", "samples", "hive_metastore", "__databricks_internal"}
BUILTIN_POLICIES = {"Personal Compute", "Power User Compute", "Shared Compute", "Legacy Shared Compute", "Job Compute"}


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--managed-ids", required=True, help="File with one Terraform-managed resource ID per line")
    ap.add_argument("--prefix", required=True, help="Naming prefix used by this repo, e.g. gwd")
    args = ap.parse_args()

    with open(args.managed_ids, encoding="utf-8") as fh:
        managed = set(fh.read().split())

    # Unity Catalog objects are metastore-wide: objects named for this repo's other
    # environments are managed in their own state and are not reported here.
    repo_named = re.compile(
        rf"^(?:{args.prefix}_(?:{ENVIRONMENTS})(?:_[a-z0-9_]+)?|(?:sc|el)-{args.prefix}-(?:{ENVIRONMENTS})(?:-.*)?)$"
    )

    w = WorkspaceClient()
    findings: list[tuple[str, str, str, str]] = []
    errors: list[str] = []

    def check(kind, list_fn, to_row):
        try:
            for obj in list_fn():
                row = to_row(obj)
                if row and str(row[0]) not in managed:
                    findings.append((kind, str(row[0]), row[1] or "", row[2] if len(row) > 2 else ""))
        except Exception as exc:  # permission or API errors must not hide other categories
            errors.append(f"{kind}: {exc}")

    def cluster(c):
        source = getattr(c.cluster_source, "value", "")
        if source in ("UI", "API"):  # job and pipeline clusters are ephemeral
            return c.cluster_id, c.cluster_name, f"source {source}, creator {c.creator_user_name}"
        return None

    def policy(p):
        if p.is_default or p.name in BUILTIN_POLICIES:
            return None
        return p.policy_id, p.name, ""

    def job(j):
        settings = j.settings
        if settings is not None and settings.deployment is not None:  # Asset Bundle owned
            return None
        return j.job_id, settings.name if settings else "", f"creator {j.creator_user_name}"

    def uc(obj):
        if obj.name in SYSTEM_CATALOGS or repo_named.match(obj.name):
            return None
        return obj.name, obj.name, f"owner {getattr(obj, 'owner', '')}"

    check("cluster", w.clusters.list, cluster)
    check("cluster_policy", w.cluster_policies.list, policy)
    check("sql_warehouse", w.warehouses.list, lambda x: (x.id, x.name, f"creator {x.creator_name}"))
    check("job", w.jobs.list, job)
    check("pipeline", w.pipelines.list_pipelines, lambda p: (p.pipeline_id, p.name, "check whether a bundle deploys it"))
    check("catalog", w.catalogs.list, uc)
    check("external_location", w.external_locations.list, uc)
    check("storage_credential", w.storage_credentials.list, uc)

    print(f"### Unmanaged objects in {w.config.host}\n")
    if findings:
        print(f"**{len(findings)} object(s) not in Terraform state.** "
              "Unity Catalog objects are metastore-wide: confirm ownership before importing.\n")
        print("| Type | ID | Name | Notes |\n|---|---|---|---|")
        for kind, rid, name, note in sorted(findings):
            print(f"| {kind} | `{rid}` | {name} | {note} |")
    else:
        print("No unmanaged objects found.")
    if errors:
        print("\n**Could not check:**\n")
        for e in errors:
            print(f"- {e}")

    return 0


if __name__ == "__main__":
    sys.exit(main())
