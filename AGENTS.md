# Guide for AI agents

Read this file before working in this repository. It applies to any coding or documentation agent. Claude Code also loads it through `CLAUDE.md`.

## What this repository is

Terraform for an Azure Databricks platform: three stacks (`foundation` → `account` → `workspace`), seven modules, five environments, deployed only through GitHub Actions. Start with [README.md](README.md) for the high-level view and [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for the design.

## Skills

Step-by-step guides for common tasks are in `.claude/skills/`. Claude Code loads them automatically; other agents should open the matching `SKILL.md` and follow it.

| Task | Skill |
|---|---|
| Find where something is defined, what an environment contains, or how a value flows from tfvars to a resource | [`repo-navigator`](.claude/skills/repo-navigator/SKILL.md) |
| Change the platform: add a catalog, schema, volume, grant, policy, warehouse, environment or module; rename safely | [`platform-change`](.claude/skills/platform-change/SKILL.md) |
| Create, refresh or review the platform documentation (architecture, inventory, as-built) | [`platform-docs`](.claude/skills/platform-docs/SKILL.md) |

## Rules

1. **Never run `terraform apply`, `destroy`, `import` or `state` commands that write**, and never call Azure or Databricks APIs that change anything. Deployment happens only through the `deploy` workflow with human approval. Read-only `plan` runs are allowed when credentials exist.
2. **Configuration belongs in `environments/`.** Stacks and modules stay free of environment-specific values. Most changes are tfvars-only.
3. **Never rename or move a resource address without a `moved {}` block** in the same change. A renamed address otherwise destroys and recreates the resource, which for catalogs and volumes means data loss.
4. **Grants and permissions are authoritative.** Removing a principal from tfvars revokes its access on the next apply. Call this out explicitly in the PR description.
5. **Never edit generated files.** `docs/architecture/inventory.md` is generated: run `python scripts/docs/generate_inventory.py` instead.
6. **Update the docs in the same change.** Follow the `platform-docs` skill: regenerate the inventory, update the affected sections of `docs/ARCHITECTURE.md`, and add a change-log row.
7. **Never commit secrets, state files, plan files or live identifiers** (subscription IDs, account IDs, client IDs). They belong in GitHub variables.
8. **Work on a branch and open a PR.** Never push to `main`.

## Verify before you finish

```bash
terraform fmt -recursive                                   # or check with: terraform fmt -check -recursive
for d in stacks/* modules/*; do terraform -chdir="$d" init -backend=false -input=false >/dev/null && terraform -chdir="$d" validate; done
python scripts/docs/generate_inventory.py --check          # pip install -r scripts/docs/requirements.txt
shellcheck scripts/*.sh
```

If Terraform isn't available, say so in the PR. CI runs the same checks (`.github/workflows/ci.yml`).

## Conventions at a glance

| Thing | Convention |
|---|---|
| Base name | `<prefix>-<env>`, e.g. `gwd-dev` |
| Azure resources | `rg-`, `vnet-`, `snet-`, `nsg-`, `nat-`, `pip-`, `dbw-`, `dbac-`, `id-` + base name; lake `st<prefix><env><hash6>` |
| Unity Catalog | catalog `<prefix>_<env>_<key>`; credential `sc-<base>`; external locations `el-<base>-managed` / `-external` |
| Storage paths | catalog root `managed/<key>/`; external volume `external/<key>/<schema>/<volume>/` |
| State keys | `<env>/foundation.tfstate`, `<env>/workspace.tfstate`, `account/<region>.tfstate` |
| Modules | `modules/<azure\|databricks>-<thing>/` with `main.tf`, `variables.tf`, `outputs.tf`, `versions.tf`, `README.md`; minimum provider versions capped at the major version; no provider blocks |
| Variables | Every variable has `type` and `description`; validate input where a bad value would fail late |
| Commits | Imperative subject, body explains why |
