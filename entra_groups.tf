# Entra groups (UAC) ------------------------------------------------------------
#
# Each Entra group is represented by a securable in the entra_groups Custom
# connection, bound to the group that the uac_entra connection
# (connections.tf) crawls. When a user is granted the securable, Immuta adds
# them to the Entra group; when access is revoked it removes them. The binding
# itself grants nobody access.
#
#   1. immuta_connection.entra_groups              the Custom connection
#   2. immuta_custom_data_object.entra_groups      one securable per group
#   3. data.immuta_data_object.entra_groups        the group's Immuta ID
#   4. immuta_custom_securable_access_group        binds the group to it
#   5. immuta_data_object_tag.platform_access      tags the platform access
#                                                   securable Public in every
#                                                   business unit
#
# Managed only when var.uac_entra is set.

locals {
  # Key => display name of the Entra group. It must start with
  # uac_entra.group_prefix, so the Entra connection crawls it. Each group's
  # securable is named "Entra Group <key>". A group can be bound to only one
  # securable.
  entra_groups = {
    Analytics  = "stuj-Immuta-Analytics"
    Executives = "stuj-Immuta-Executives"
    Users      = "stuj-Immuta-Users"
  }

  managed_entra_groups = var.uac_entra == null ? {} : local.entra_groups

  # The securable that stands in for analytics platform access. It is tagged
  # Sensitivity.Public and with every business unit's tag, so
  # policies/subscription-public.yaml grants it to everyone in any business
  # unit, and to Executives.
  platform_access_entra_group = "Analytics"
  platform_access_tags = contains(keys(local.managed_entra_groups), local.platform_access_entra_group) ? toset(concat(
    ["sensitivity_public"],
    [for unit in local.vitalis_business_units : unit.tag],
  )) : toset([])
}

# 1. Custom connection: a container for securables created in Immuta. It has no
# remote platform, so it takes no credential. Destroying it deletes its
# securables, and with them their group bindings.
resource "immuta_connection" "entra_groups" {
  count = var.uac_entra == null ? 0 : 1

  connection_key = "entra_groups"
  technology     = "Custom"
  configuration = jsonencode({
    dataObjectDefaults = {
      syncPolicy = true
      # Owners can add folders and securables. At least one is required.
      owners = local.connection_owners
    }
  })
}

# 2. One securable per Entra group, at the top of the Custom connection.
# Renaming it is done in place; destroying it deletes it in Immuta.
resource "immuta_custom_data_object" "entra_groups" {
  for_each = local.managed_entra_groups

  connection_key = immuta_connection.entra_groups[0].connection_key
  name           = "Entra Group ${each.key}"
  type           = "SECURABLE"
}

# 3. The Entra group's Immuta data object ID (not its Entra object ID), looked
# up by display name at the top of the Entra connection. The provider waits up
# to 10 minutes for the connection to crawl the group.
data "immuta_data_object" "entra_groups" {
  for_each = local.managed_entra_groups

  connection_key = immuta_connection.uac_entra[0].connection_key
  path           = [each.value]
}

# 4. Bind the Entra group to its securable.
resource "immuta_custom_securable_access_group" "entra_groups" {
  for_each = local.managed_entra_groups

  connection_key    = immuta_custom_data_object.entra_groups[each.key].connection_key
  securable_id      = immuta_custom_data_object.entra_groups[each.key].id
  identity_group_id = data.immuta_data_object.entra_groups[each.key].id
}

# 5. Tag the platform access securable (local.platform_access_tags, keys of
# local.tags).
resource "immuta_data_object_tag" "platform_access" {
  for_each = local.platform_access_tags

  connection_key = immuta_custom_data_object.entra_groups[local.platform_access_entra_group].connection_key
  data_object_id = immuta_custom_data_object.entra_groups[local.platform_access_entra_group].id
  tag_id         = immuta_tag.tags[each.key].id
}

# Formerly the uac_custom connection's "Analytics" access package. The new
# connection key replaces the connection and its securable.
moved {
  from = immuta_connection.uac_custom
  to   = immuta_connection.entra_groups
}

moved {
  from = immuta_custom_data_object.access_packages["analytics"]
  to   = immuta_custom_data_object.entra_groups["Analytics"]
}
