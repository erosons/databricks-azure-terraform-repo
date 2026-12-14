#!/usr/bin/env python3
"""Generate docs/architecture/inventory.md from the Terraform configuration.

The inventory is the as-designed view of the platform: what each environment
declares in environments/*.tfvars, with names and storage paths derived the same
way the stacks derive them, plus a catalogue of the reusable modules.
It reads code only; it never touches Azure, Databricks or Terraform state.

  python scripts/docs/generate_inventory.py          # write the file
  python scripts/docs/generate_inventory.py --check  # exit 1 if the file is stale (CI)

When stack naming rules change (stacks/*/main.tf locals), update the matching
helpers below so the inventory keeps describing what Terraform builds.
"""
from __future__ import annotations

import argparse
import difflib
import sys
from pathlib import Path

import hcl2

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "docs" / "architecture" / "inventory.md"
ENV_ORDER = ["sbx", "dev", "qa", "uat", "prd"]

# Defaults mirrored from stacks/*/variables.tf
FOUNDATION_DEFAULTS = {"storage_replication_type": "ZRS", "allow_public_network_access": False}
VOLUME_TYPE_DEFAULT = "MANAGED"


# ------------------------------------------------------------------ helpers

def unquote(value):
    """Normalise parser output: some python-hcl2 builds keep the quotes around
    string literals ("x"), others strip them. Strip them everywhere, keys included."""
    if isinstance(value, str):
        if len(value) >= 2 and value[0] == value[-1] == '"':
            return value[1:-1].replace('\\"', '"')
        return value
    if isinstance(value, list):
        return [unquote(v) for v in value]
    if isinstance(value, dict):
        return {unquote(k): unquote(v) for k, v in value.items()}
    return value


def load(path: Path) -> dict:
    with path.open(encoding="utf-8") as fh:
        return unquote(hcl2.load(fh))


def top(doc: dict, key: str, default=None):
    """python-hcl2 wraps each top-level attribute in a one-item list."""
    if key not in doc:
        return default
    value = doc[key]
    if isinstance(value, list) and len(value) == 1:
        return value[0]
    return value


def first(value):
    return value[0] if isinstance(value, list) and len(value) == 1 else value


def fmt_list(items) -> str:
    return ", ".join(f"`{i}`" for i in items) if items else "–"


def fmt_bool(value) -> str:
    return "yes" if value else "no"


def table(headers: list[str], rows: list[list[str]]) -> list[str]:
    if not rows:
        return ["_None declared._", ""]
    lines = ["| " + " | ".join(headers) + " |", "|" + "|".join("---" for _ in headers) + "|"]
    lines += ["| " + " | ".join(str(c) for c in row) + " |" for row in rows]
    return lines + [""]


def envs_with(filename: str) -> list[str]:
    found = [p.parent.name for p in (ROOT / "environments").glob(f"*/{filename}")]
    return sorted(found, key=lambda e: ENV_ORDER.index(e) if e in ENV_ORDER else 99)


# ------------------------------------------------- naming (mirrors stacks)

def base_name(prefix: str, env: str) -> str:
    return f"{prefix}-{env}"


def catalog_name(prefix: str, env: str, key: str, cfg: dict) -> str:
    return cfg.get("name") or f"{base_name(prefix, env).replace('-', '_')}_{key}"


def catalog_root(key: str, cfg: dict) -> str:
    path = cfg.get("managed_path")
    path = key if path is None else path.rstrip("/")
    return "managed/" if path == "" else f"managed/{path}/"


def volume_location(cat_key: str, schema: str, name: str, vol: dict) -> str:
    if vol.get("type", VOLUME_TYPE_DEFAULT) != "EXTERNAL":
        return "chosen by Unity Catalog under the catalog root"
    rel = (vol.get("path") or f"{schema}/{name}").rstrip("/")
    return f"external/{cat_key}/{rel}/"


# ------------------------------------------------------------- sections

def section_environments(lines: list[str]) -> None:
    lines += ["## Environments", ""]
    rows = []
    for env in envs_with("foundation.tfvars"):
        f = load(ROOT / "environments" / env / "foundation.tfvars")
        prefix = top(f, "prefix")
        name = base_name(prefix, env)
        rows.append([
            f"`{env}`",
            top(f, "location"),
            f"`{top(f, 'address_space')}`",
            top(f, "storage_replication_type", FOUNDATION_DEFAULTS["storage_replication_type"]),
            fmt_bool(top(f, "allow_public_network_access", FOUNDATION_DEFAULTS["allow_public_network_access"])),
            f"`rg-{name}`",
            f"`dbw-{name}`",
            f"`st{prefix}{env}…`",
        ])
    lines += table(
        ["Env", "Region", "VNet", "Lake replication", "Public workspace access", "Resource group", "Workspace", "Lake account"],
        rows,
    )
    lines += [
        "Every environment also gets: two delegated /24 subnets, an NSG, a NAT gateway, an access connector with a "
        "user-assigned identity (`Storage Blob Data Contributor` on the lake), and lake containers `managed` and `external`.",
        "",
    ]


def section_account(lines: list[str]) -> None:
    lines += ["## Account and metastores", ""]
    files = sorted((ROOT / "environments" / "account").glob("*.tfvars"))
    if not files:
        lines += ["_No account configuration._", ""]
        return
    for path in files:
        a = load(path)
        region = top(a, "region", path.stem)
        existing = top(a, "existing_metastore_id")
        metastore = f"existing `{existing}`" if existing else f"`metastore-{region}` (created)"
        lines += [f"### {region}", "", f"- Metastore: {metastore}",
                  f"- Metastore owner: `{top(a, 'metastore_owner') or 'deploying identity'}`", ""]
        rows = []
        for env, cfg in (top(a, "environments") or {}).items():
            rows.append([
                f"`{env}`",
                fmt_list(cfg.get("workspace_admin_groups", [])),
                fmt_list(cfg.get("workspace_user_groups", [])),
                "yes" if cfg.get("workload_application_id") else "no",
            ])
        lines += table(["Env attached", "Workspace admins", "Workspace users", "Workload SP"], rows)


def section_workspace(lines: list[str], env: str) -> None:
    w = load(ROOT / "environments" / env / "workspace.tfvars")
    prefix = top(w, "prefix")
    owner = top(w, "securable_owner") or "deploying identity"
    uc = top(w, "unity_catalog") or {}
    catalogs = uc.get("catalogs", {})
    name = base_name(prefix, env)

    lines += [f"## Workspace `{env}`", ""]
    lines += [
        f"- Metastore check: {'`' + uc['metastore_id'] + '`' if uc.get('metastore_id') else 'account stack output'}",
        f"- Default owner of Unity Catalog objects: `{owner}`",
        f"- Storage credential: `sc-{name}`; external locations: `el-{name}-managed`, `el-{name}-external`",
        "",
    ]

    # Hierarchy tree
    tree = ["metastore (account stack)"]
    cat_items = list(catalogs.items())
    for ci, (ckey, ccfg) in enumerate(cat_items):
        last_c = ci == len(cat_items) - 1
        cprefix = "└── " if last_c else "├── "
        cindent = "    " if last_c else "│   "
        tree.append(f"{cprefix}{catalog_name(prefix, env, ckey, ccfg)}  [root: {catalog_root(ckey, ccfg)}]")
        schemas = list((ccfg.get("schemas") or {}).items())
        for si, (skey, scfg) in enumerate(schemas):
            last_s = si == len(schemas) - 1
            tree.append(f"{cindent}{'└── ' if last_s else '├── '}{skey}")
            sindent = cindent + ("    " if last_s else "│   ")
            volumes = list((scfg.get("volumes") or {}).items())
            for vi, (vkey, vcfg) in enumerate(volumes):
                vtype = vcfg.get("type", VOLUME_TYPE_DEFAULT)
                tree.append(f"{sindent}{'└── ' if vi == len(volumes) - 1 else '├── '}{vkey}  ({vtype.lower()} volume)")
    lines += ["### Unity Catalog hierarchy", "", "```", *tree, "```", ""]

    # Volumes
    vol_rows = []
    for ckey, ccfg in catalogs.items():
        cname = catalog_name(prefix, env, ckey, ccfg)
        cown = ccfg.get("owner") or owner
        for skey, scfg in (ccfg.get("schemas") or {}).items():
            sown = scfg.get("owner") or cown
            for vkey, vcfg in (scfg.get("volumes") or {}).items():
                vol_rows.append([
                    f"`{cname}.{skey}.{vkey}`",
                    vcfg.get("type", VOLUME_TYPE_DEFAULT),
                    f"`{volume_location(ckey, skey, vkey, vcfg)}`" if vcfg.get("type") == "EXTERNAL" else volume_location(ckey, skey, vkey, vcfg),
                    f"`{vcfg.get('owner') or sown}`",
                ])
    lines += ["### Volumes", ""] + table(["Volume", "Type", "Location", "Owner"], vol_rows)

    # Grants
    grant_rows = []
    for loc, grants in (top(w, "external_location_grants") or {}).items():
        for principal, privs in grants.items():
            grant_rows.append([f"external location `el-{name}-{loc}`", f"`{principal}`", ", ".join(privs)])
    for ckey, ccfg in catalogs.items():
        cname = catalog_name(prefix, env, ckey, ccfg)
        for principal, privs in (ccfg.get("grants") or {}).items():
            grant_rows.append([f"catalog `{cname}`", f"`{principal}`", ", ".join(privs)])
        for skey, scfg in (ccfg.get("schemas") or {}).items():
            for principal, privs in (scfg.get("grants") or {}).items():
                grant_rows.append([f"schema `{cname}.{skey}`", f"`{principal}`", ", ".join(privs)])
            for vkey, vcfg in (scfg.get("volumes") or {}).items():
                for principal, privs in (vcfg.get("grants") or {}).items():
                    grant_rows.append([f"volume `{cname}.{skey}.{vkey}`", f"`{principal}`", ", ".join(privs)])
    lines += ["### Grants", "", "Authoritative: anything not listed here is revoked on apply.", ""]
    lines += table(["Securable", "Principal", "Privileges"], grant_rows)

    # Compute
    pol_rows = []
    for key, p in (top(w, "cluster_policies") or {}).items():
        pol_rows.append([
            f"`{name}-{key}`", p.get("cluster_type", "job"), fmt_list(p.get("allowed_node_types", [])),
            str(p.get("max_workers", 4)), fmt_list(p.get("can_use_groups", [])),
        ])
    lines += ["### Cluster policies", ""] + table(["Policy", "Cluster type", "Node types", "Max workers", "CAN_USE"], pol_rows)

    wh_rows = []
    for key, wh in (top(w, "sql_warehouses") or {}).items():
        wh_rows.append([
            f"`{name}-{key}`", wh.get("cluster_size", "2X-Small"), str(wh.get("max_num_clusters", 1)),
            f"{wh.get('auto_stop_mins', 15)} min", fmt_bool(wh.get("serverless", False)),
            fmt_list(wh.get("can_use_groups", [])), fmt_list(wh.get("can_manage_groups", [])),
        ])
    lines += ["### SQL warehouses", ""] + table(
        ["Warehouse", "Size", "Max clusters", "Auto stop", "Serverless", "CAN_USE", "CAN_MANAGE"], wh_rows)


def section_modules(lines: list[str]) -> None:
    lines += ["## Module catalogue", ""]
    rows = []
    for mod in sorted(p for p in (ROOT / "modules").iterdir() if p.is_dir()):
        resources, required, optional, outputs = set(), [], [], []
        for tf in sorted(mod.glob("*.tf")):
            doc = load(tf)
            for block in doc.get("resource", []):
                resources.update(block.keys())
            for block in doc.get("variable", []):
                for vname, body in block.items():
                    (optional if "default" in body else required).append(vname)
            for block in doc.get("output", []):
                outputs.extend(block.keys())
        purpose = ""
        readme = mod / "README.md"
        if readme.exists():
            paras = [p.strip() for p in readme.read_text(encoding="utf-8").split("\n\n")]
            purpose = next((p.split(". ")[0].rstrip(".") + "." for p in paras[1:] if p and not p.startswith("#")), "")
        rows.append([
            f"[`{mod.name}`](../../modules/{mod.name}/)",
            purpose.replace("|", "\\|").replace("\n", " "),
            fmt_list(sorted(resources)),
            fmt_list(required),
            fmt_list(outputs),
        ])
    lines += table(["Module", "Purpose", "Resources", "Required inputs", "Outputs"], rows)


# ------------------------------------------------------------------ main

def render() -> str:
    lines = [
        "# Platform inventory",
        "",
        "<!-- GENERATED FILE: do not edit by hand. -->",
        "<!-- Source: environments/**/*.tfvars and modules/*. Regenerate: python scripts/docs/generate_inventory.py -->",
        "",
        "What the Terraform configuration declares for each environment, with names and paths derived the way the stacks "
        "derive them. This is the **as-designed** view; it does not read live state. For what actually exists, see the "
        "`drift` and `unmanaged-scan` workflow summaries.",
        "",
        "Contents: [Environments](#environments) · [Account and metastores](#account-and-metastores) · "
        + " · ".join(f"[Workspace `{e}`](#workspace-{e})" for e in envs_with("workspace.tfvars"))
        + " · [Module catalogue](#module-catalogue)",
        "",
    ]
    section_environments(lines)
    section_account(lines)
    for env in envs_with("workspace.tfvars"):
        section_workspace(lines, env)
    section_modules(lines)
    return "\n".join(lines).rstrip() + "\n"


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--check", action="store_true", help="fail if the committed inventory is out of date")
    args = ap.parse_args()

    content = render()
    if args.check:
        current = OUT.read_text(encoding="utf-8") if OUT.exists() else ""
        if current != content:
            sys.stdout.writelines(difflib.unified_diff(
                current.splitlines(keepends=True), content.splitlines(keepends=True),
                fromfile=str(OUT.relative_to(ROOT)), tofile="generated", n=1))
            print("\ninventory.md is out of date: run python scripts/docs/generate_inventory.py and commit.", file=sys.stderr)
            return 1
        print("inventory.md is up to date.")
        return 0

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(content, encoding="utf-8")
    print(f"wrote {OUT.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
