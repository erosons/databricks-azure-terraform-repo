# databricks-cluster-policy

Cluster policy with sensible guardrails (node-type allowlist, worker cap, Unity Catalog access modes, auto-termination for all-purpose clusters, optional DBU ceiling, forced cost tags) and authoritative `CAN_USE` permissions. Add or override any attribute with `definition_overrides`.

## Usage

```hcl
module "jobs_policy" {
  source             = "../../modules/databricks-cluster-policy"
  name               = "gwd-dev-jobs"
  cluster_type       = "job"
  allowed_node_types = ["Standard_D4ds_v5", "Standard_D8ds_v5"]
  max_workers        = 8
  required_tags      = { cost_center = "data-platform" }
  can_use_groups     = ["grp-dbx-engineers"]
}
```

Inputs and outputs are documented in `variables.tf` and `outputs.tf`.
