@AGENTS.md

## Claude Code specifics

- Project skills are in `.claude/skills/` and load automatically. Use `repo-navigator` to answer questions, `platform-change` before editing Terraform, and `platform-docs` whenever code or configuration changes.
- Terraform may not be installed in your environment. If not, validate with the CI workflow on the PR, and say so.
