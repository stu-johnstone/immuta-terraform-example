# The connection to Snowflake, which holds all the demo data. Load the data
# first (data/README.md).
#
# Each connection's secret comes from a sensitive variable, set through a
# TF_VAR_ environment variable in .env, or from a key file outside the
# repository, and is never written to the repository. Hosts and usernames come
# from environments/<environment>.tfvars (see
# environments/non-prod.tfvars.example).
#
# The Entra ID and Power BI connections in E5 are registered on camera, so
# they are not managed here.
#
# Removing a connection that has been applied destroys it in Immuta, together
# with every data object registered through it.

variable "data_owner_email" {
  description = "Email of the existing Immuta user who owns the data objects connections register."
  type        = string
}

# Snowflake ------------------------------------------------------------------

variable "snowflake_host" {
  description = "Snowflake account host name, for example abc12345.us-east-1.snowflakecomputing.com."
  type        = string
}

variable "snowflake_warehouse" {
  description = "Snowflake warehouse Immuta runs its queries on."
  type        = string
}

variable "snowflake_role" {
  description = "Snowflake role Immuta connects with, created by the connection setup script."
  type        = string
}

variable "snowflake_username" {
  description = "Snowflake user Immuta connects with; its public key must be set in Snowflake."
  type        = string
}

variable "snowflake_private_key_file" {
  description = "Path to the Snowflake user's unencrypted PKCS#8 RSA private key (.p8). See README.md."
  type        = string
  default     = "~/.ssh/immuta_snowflake_key.p8"

  validation {
    condition     = fileexists(pathexpand(var.snowflake_private_key_file))
    error_message = "No private key at snowflake_private_key_file. Create it as described in README.md (Snowflake key pair)."
  }

  validation {
    condition     = !endswith(var.snowflake_private_key_file, ".pub")
    error_message = "snowflake_private_key_file must be the private key (.p8), not the public key (.pub)."
  }
}

# The owner of the data objects each connection registers, looked up by email
# so that no profile ID is hard-coded. Needs the USER_ADMIN permission.
data "immuta_user" "data_owner" {
  email = var.data_owner_email
}

locals {
  # id is the profile ID as a string; Immuta returns a number, so a string
  # would show as a change on every plan.
  connection_owners = [{ type = "USER", id = tonumber(data.immuta_user.data_owner.id) }]

  # Secret credential fields by connection key, merged into `credential`
  # from local.connections.
  connection_secrets = {
    snowflake = { privateKey = { filename = "immuta_snowflake_key.p8", content = sensitive(file(pathexpand(var.snowflake_private_key_file))) } }
  }

  # `configuration` is the connections API registration payload, using its key
  # names, without the credential. `credential` holds only the non-secret
  # credential fields. Changing a connection's key or technology, or a setting
  # the API cannot update (listed for each one), replaces the connection.
  #
  # Data policies are off by default and turned on for the demo database
  # only, in data_objects.tf.
  connections = {
    # MERIDIAN database (data/snowflake/meridian.sql). Run the connection's
    # setup script in Snowflake first (the Immuta user, role and key pair);
    # the Immuta API does not accept passwords for Snowflake. Cannot be
    # updated in place: host, port, immutaSystemDatabase.
    snowflake = {
      technology = "Snowflake"

      credential = {
        authenticationType = "UnencryptedKeyPair"
        username           = var.snowflake_username
      }

      configuration = {
        clientConfiguration = {
          host                 = var.snowflake_host
          port                 = 443
          warehouse            = var.snowflake_warehouse
          role                 = var.snowflake_role
          immutaSystemDatabase = "IMMUTA_MERIDIAN"
        }
        auditConfiguration = {
          enabled = false
        }
        dataObjectSync = {
          enabled   = true
          startTime = 0
          schedule  = "EVERY_24_HOURS"
        }
        syncOnCreate = true
        # owners is added below from data.immuta_user.data_owner.
        dataObjectDefaults = {
          syncPolicy = false
        }
      }
    }
  }
}

# Requires the APPLICATION_ADMIN permission.
resource "immuta_connection" "connections" {
  for_each = local.connections

  connection_key = each.key
  technology     = each.value.technology
  configuration = jsonencode(merge(each.value.configuration, {
    dataObjectDefaults = merge(each.value.configuration.dataObjectDefaults, {
      owners = local.connection_owners
    })
  }))
  credential = jsonencode(merge(each.value.credential, local.connection_secrets[each.key]))

  # Destroying or replacing a connection deletes every data object registered
  # through it in Immuta. Uncomment to guard against that.
  #lifecycle {
  #  prevent_destroy = true
  #}
}
