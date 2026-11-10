# Connections to data platforms. Only Snowflake, which holds the Vitalis
# Health data, is managed. Databricks, Redshift and Google BigQuery are
# commented out to show how other platforms are connected. To add one,
# uncomment its variables, its entry in local.connections and its secret in
# local.connection_secrets, then set its values in
# environments/<environment>.tfvars.
#
# Each connection's secret comes from a sensitive variable, set through a
# TF_VAR_ environment variable, or from a key file outside the repository, and
# is never written to the repository. Non-secret settings you do not want to
# commit, such as hosts and usernames, come from
# environments/<environment>.tfvars (see environments/non-prod.tfvars.example).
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

# Databricks (commented out) -------------------------------------------------

# variable "databricks_host" {
#   description = "Databricks workspace host name, for example dbc-1234abcd-5678.cloud.databricks.com."
#   type        = string
# }
#
# variable "databricks_path" {
#   description = "HTTP path of the Databricks SQL warehouse, for example /sql/1.0/warehouses/1234abcd5678efgh."
#   type        = string
# }
#
# # export TF_VAR_databricks_token="..."
# variable "databricks_token" {
#   description = "Databricks personal access token Immuta connects with."
#   type        = string
#   sensitive   = true
# }

# Redshift (commented out) ---------------------------------------------------

# variable "redshift_host" {
#   description = "Redshift cluster or workgroup endpoint host name, without the port or database."
#   type        = string
# }
#
# variable "redshift_username" {
#   description = "Redshift user Immuta connects with."
#   type        = string
# }
#
# # export TF_VAR_redshift_password="..."
# variable "redshift_password" {
#   description = "Password of the Redshift user Immuta connects with."
#   type        = string
#   sensitive   = true
# }

# Google BigQuery (commented out) --------------------------------------------

# # In public preview; must be enabled for the tenant. Create the Google Cloud
# # service account, custom role and JSON key as described in README.md first.
# variable "bigquery" {
#   description = "Google BigQuery connection settings."
#   type = object({
#     # Google Cloud project with the BigQuery data.
#     project_id = string
#     # BigQuery location of the datasets, for example US or australia-southeast1.
#     location = string
#     # Google Workspace customer ID of the project's organization.
#     directory_customer_id = string
#     # Path to the service account's JSON key file, outside the repository.
#     service_account_key_file = optional(string, "~/.config/gcloud/immuta-bigquery-key.json")
#     # ID of the custom role created for Immuta in Google Cloud.
#     immuta_role = optional(string, "ImmutaGovernanceRole")
#     # Dataset Immuta creates in the project; use one per environment.
#     immuta_dataset = optional(string, "immuta_metadata")
#   })
# }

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
    # databricks = { token = var.databricks_token }
    # redshift   = { password = var.redshift_password }
    # bigquery   = { serviceAccountJsonKey = sensitive(file(pathexpand(var.bigquery.service_account_key_file))) }
  }

  # `configuration` is the connections API registration payload, using its key
  # names, without the credential. `credential` holds only the non-secret
  # credential fields. Changing a connection's key or technology, or a setting
  # the API cannot update (listed for each one), replaces the connection.
  connections = {
    # Vitalis Health data. Run the connection's setup script in Snowflake
    # first (the Immuta user, role and key pair); the Immuta API does not
    # accept passwords for Snowflake. Cannot be updated in place: host, port,
    # immutaSystemDatabase.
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
          immutaSystemDatabase = "IMMUTA_STU_J"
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
        # owners is added below from data.immuta_user.data_owner. Data
        # policies are turned on for the Vitalis database only, in
        # data_objects.tf.
        dataObjectDefaults = {
          syncPolicy = false
        }
      }
    }

    # Operational data for either company (data/<company>/databricks).
    # Cannot be updated in place: host, port, immutaSystemCatalog,
    # excludeGroupPattern.
    # databricks = {
    #   technology = "Databricks"
    #
    #   credential = {
    #     authenticationType = "Token"
    #   }
    #
    #   configuration = {
    #     clientConfiguration = {
    #       host                = var.databricks_host
    #       path                = var.databricks_path
    #       port                = 443
    #       immutaSystemCatalog = "immuta_stu_j"
    #     }
    #     policyConfiguration = {
    #       excludeGroupPattern = "admins"
    #     }
    #     auditConfiguration = {
    #       enabled      = false
    #       workspaceIds = ["0000000000000000"]
    #     }
    #     dataObjectSync = {
    #       enabled   = true
    #       startTime = 0
    #       schedule  = "EVERY_24_HOURS"
    #     }
    #     syncOnCreate = true
    #     dataObjectDefaults = {
    #       syncPolicy = false
    #     }
    #   }
    # }

    # HR data for every company (database hr), or a company's operational
    # data (database <company>). On Redshift the schemas must
    # exist before the connection is created. Cannot be updated in place:
    # host, port, immutaSystemDatabase.
    # redshift = {
    #   technology = "Redshift"
    #
    #   credential = {
    #     authenticationType = "UsernamePassword"
    #     username           = var.redshift_username
    #   }
    #
    #   configuration = {
    #     clientConfiguration = {
    #       host                 = var.redshift_host
    #       port                 = 5439
    #       sslMode              = "REQUIRE"
    #       immutaSystemDatabase = "immuta_stu_j"
    #     }
    #     dataObjectSync = {
    #       enabled   = true
    #       startTime = 0
    #       schedule  = "EVERY_24_HOURS"
    #     }
    #     syncOnCreate = true
    #     dataObjectDefaults = {
    #       syncPolicy = false
    #     }
    #   }
    # }

    # Marketing data for every company, and a company's operational data.
    # Cannot be updated in place:
    # projectId, location, immutaDataset, directoryCustomerId.
    # bigquery = {
    #   technology = "BigQuery"
    #
    #   credential = {
    #     authenticationType = "ServiceAccountJsonKey"
    #   }
    #
    #   configuration = {
    #     clientConfiguration = {
    #       projectId           = var.bigquery.project_id
    #       location            = var.bigquery.location
    #       directoryCustomerId = var.bigquery.directory_customer_id
    #       immutaDataset       = var.bigquery.immuta_dataset
    #       immutaRole          = var.bigquery.immuta_role
    #     }
    #     dataObjectSync = {
    #       enabled   = true
    #       startTime = 0
    #       schedule  = "EVERY_24_HOURS"
    #     }
    #     syncOnCreate = true
    #     dataObjectDefaults = {
    #       syncPolicy = false
    #     }
    #   }
    # }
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
