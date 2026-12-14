---
name: platform-docs
description: Build, refresh or review the platform documentation for this Azure Databricks Terraform repo - the generated inventory, docs/ARCHITECTURE.md (as-built architecture, diagrams, key decisions, roadmap, change log), README and runbooks. Use after any code or tfvars change, when asked to document or describe the platform architecture, or to check the docs against the code.
---

# Maintaining the platform documentation

The documentation has two layers. Keep both in step with the code in the **same PR** as the change.

| Layer | File | Maintained by | Describes |
|---|---|---|---|
| Inventory (as designed) | `docs/architecture/inventory.md` | `scripts/docs/generate_inventory.py`; **never edit by hand** | Per environment: names, network, hierarchy, volumes, grants, policies, warehouses; module catalogue |
| Narrative | `docs/ARCHITECTURE.md` | You | Structure, flows, reasons, decisions, gaps, change log |
| Entry points | `README.md`, `docs/SETUP.md`, `docs/OPERATIONS.md`, `modules/*/README.md` | You | High-level overview, setup, runbooks, module usage |

## Workflow

1. **Find what changed:** `git diff --stat origin/main`, then read each changed `.tf` and `.tfvars` file.
2. **Regenerate the inventory:**
   ```bash
   pip install -r scripts/docs/requirements.txt
   python scripts/docs/generate_inventory.py
   ```
   If the change alters naming or path rules (`locals` in `stacks/*/main.tf`) or adds a tfvars key the inventory should show, update the generator's helpers (`catalog_name`, `catalog_root`, `volume_location`, the `section_*` functions) **first**, so the inventory keeps matching what Terraform builds.
3. **Update the narrative** sections using the map below. Change only what the code change affects.
4. **Add a change-log row** to `docs/ARCHITECTURE.md` §10: date, one-line change, PR number (or `–` until known).
5. **Verify** (see the checklist at the end).

## Which sections a change affects

| Code change | ARCHITECTURE.md | Other docs |
|---|---|---|
| tfvars values only (catalogs, grants, sizes, groups) | None (the inventory covers it) | – |
| New or changed module | §2 if the layering changes; the section for its domain (§3–§6) | The module's `README.md`; README "Where do I change…?" if users edit it |
| Network or lake settings in `modules/azure-*` | §3 Network | – |
| Identities, OIDC, roles, workspace access | §4 Identity and access | `docs/SETUP.md` |
| Unity Catalog modules or the `unity_catalog` variable | §5 Data and Unity Catalog | README hierarchy, `platform-change` recipes |
| Cluster policy or warehouse modules | §6 Compute governance | – |
| Workflows or `scripts/` | §7 Delivery and operations | `docs/OPERATIONS.md` |
| A design choice with alternatives | §8: add a row `Dn`; never rewrite old rows (mark them "superseded by Dn") | – |
| Gap closed or accepted (`.checkov.yaml` skip added or removed) | §9 roadmap | README status line |
| New environment or region | §1 table, §2 if needed | README "At a glance"; `docs/SETUP.md` environment list |

## Writing rules

- **Describe what the code does now,** in present tense. Plans belong in §9 only.
- **Every claim must be traceable to a file.** If you can't find the code behind a statement, remove or correct the statement. Don't invent it.
- **Keep per-environment values out of the narrative.** Names, CIDRs and grants change often; link to the inventory instead.
- **Diagrams are Mermaid** (they render on GitHub). Use `{env}`-style placeholders, not angle brackets, inside node labels. Keep each diagram under about 15 nodes.
- **Keep section numbers and headings stable.** Other docs and the skills link to them.
- **Write short sentences.** Use tables for comparisons, and backticks for names, paths and keys.

## Building documentation from scratch, or for another repository

To produce an as-built document for a platform whose docs are missing or stale:

1. **Inventory the code:** stacks (root modules with a `backend`), modules, environment configuration, workflows. Use the `repo-navigator` skill.
2. **Map the layers:** for each root, its provider scope, state key, inputs (`terraform_remote_state`, variables) and outputs. Draw the §2 diagram from this.
3. **Fill §1–§7** from the code, one domain at a time: network, identity, data governance, compute, delivery.
4. **Extract decisions (§8):** for each non-obvious choice (state split, isolation model, naming, auth), record what was chosen, why (from comments, PRs or commit messages) and the trade-off. Mark unknown reasons as "reason not recorded" rather than inventing one.
5. **Record gaps (§9)** from security-scanner skip lists, TODOs, preconditions that block environments, and missing controls.
6. **If live access is available and requested:** compare with read-only `terraform state list` / `output`, plus the `unmanaged-scan` and `drift` workflow summaries. Note differences in §9. Never copy state values.

## Verify

- [ ] `python scripts/docs/generate_inventory.py --check` passes
- [ ] Every section in the map above that applies to the change was reviewed
- [ ] Change-log row added
- [ ] No hand edits in `inventory.md`; no secrets or live identifiers anywhere
- [ ] Links and anchors resolve (`docs/ARCHITECTURE.md#5-data-and-unity-catalog` style)
- [ ] Mermaid blocks are syntactically valid (balanced brackets and quotes)
