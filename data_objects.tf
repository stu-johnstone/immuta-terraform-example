# Settings and tags on the Meridian data objects that the connections
# register. Load the data first (see data/README.md); the data objects are
# looked up by path, and a lookup waits up to 10 minutes for a data object the
# connection has not registered yet.

# The connections register data objects with data policies turned off
# (dataObjectDefaults.syncPolicy in connections.tf). Turn them on for the demo
# database; its schemas and tables inherit the setting.
resource "immuta_data_object_settings" "meridian" {
  connection_key = immuta_connection.connections["snowflake"].connection_key
  path           = [local.snowflake_database]
  sync_policy    = true
}

locals {
  # One entry per tag on a table in demo_episode, keyed "<table>:<tag>" (e.g.
  # "customers:access_birthright"). Tags whose first episode is after
  # demo_episode are left out.
  data_object_tags = {
    for tag in flatten([
      for object_key, object in local.data_objects : [
        for tag_key, from_episode in object.tags : {
          object = object_key
          tag    = tag_key
        } if var.demo_episode >= from_episode
      ]
    ]) : "${tag.object}:${tag.tag}" => tag
  }
}

data "immuta_data_object" "tables" {
  for_each = local.data_objects

  connection_key = immuta_connection.connections[each.value.connection].connection_key
  path           = each.value.path
}

# Domain.Card Payments puts a table in the Card Payments domain, so
# subscription and data policies can match on the domain as well as the tags.
resource "immuta_data_object_tag" "tables" {
  for_each = local.data_object_tags

  connection_key = data.immuta_data_object.tables[each.value.object].connection_key
  data_object_id = data.immuta_data_object.tables[each.value.object].id
  tag_id         = immuta_tag.tags[each.value.tag].id
}
