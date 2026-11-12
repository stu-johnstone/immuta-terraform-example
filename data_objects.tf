# Settings and tags on the Vitalis Health data objects that the Snowflake
# connection registers. Load data/vitalis_health/snowflake first (see
# data/README.md); the data objects are looked up by path, and a lookup waits
# up to 10 minutes for a data object the connection has not registered yet.
variable "snowflake_database" {
  description = "Snowflake database the Vitalis Health data was loaded into. Case-sensitive, usually upper case."
  type        = string
  default     = "OPERATIONAL"
}

# The connection registers data objects with data policies turned off
# (dataObjectDefaults.syncPolicy in connections.tf). Turn them on for the
# Vitalis database; its schemas and tables inherit the setting.
resource "immuta_data_object_settings" "snowflake_operational" {
  connection_key = immuta_connection.connections["snowflake"].connection_key
  path           = [var.snowflake_database]
  sync_policy    = true
}

locals {
  # Vitalis Health schemas, keyed by business unit (e.g. "dental"), and silver
  # and gold tables, keyed "<business unit>.<table>" (e.g.
  # "dental.GOLD_CLINIC_DAILY"), with the tag (a key from local.tags) each one
  # gets. Each table gets exactly one sensitivity tag, so it matches at most one
  # subscription policy.
  vitalis_data_object_tags = merge(
    {
      for key, unit in local.vitalis_business_units : key => {
        path = [var.snowflake_database, unit.schema]
        tag  = unit.tag
      }
    },
    {
      for table in flatten([
        for key, unit in local.vitalis_business_units : [
          for name, level in unit.sensitivity : { key = key, schema = unit.schema, name = name, level = level }
        ]
        ]) : "${table.key}.${table.name}" => {
        path = [var.snowflake_database, table.schema, table.name]
        tag  = "sensitivity_${table.level}"
      }
    },
  )
}

data "immuta_data_object" "vitalis" {
  for_each = local.vitalis_data_object_tags

  connection_key = immuta_connection.connections["snowflake"].connection_key
  path           = each.value.path
}

# Business unit tags on schemas are inherited by their tables, so subscription
# policies and domains can match on them.
resource "immuta_data_object_tag" "vitalis" {
  for_each = local.vitalis_data_object_tags

  connection_key = data.immuta_data_object.vitalis[each.key].connection_key
  data_object_id = data.immuta_data_object.vitalis[each.key].id
  tag_id         = immuta_tag.tags[each.value.tag].id
}
