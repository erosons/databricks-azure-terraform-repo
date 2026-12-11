environment   = "prd"
prefix        = "gwd"
location      = "eastus2"
address_space = "10.50.0.0/20"

storage_replication_type    = "ZRS"
allow_public_network_access = false

# Production keeps the workspace off the public internet (enforced by a precondition).
# This requires front-end Private Link + private DNS, which this repo does not deploy yet:
# the workspace stack cannot reach a prd workspace until that is in place.
tags = {
  cost_center = "data-platform"
  owner       = "platform-team"
}
