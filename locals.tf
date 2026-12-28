# The Meridian Bank demo in scripts/ (Immuta in Action, episodes 1 to
# 6). Add or change entries here; the resources in the other .tf files create
# one Immuta object per entry.
#
# Map keys (for example `alex` or `card_payments`) are stable Terraform
# identifiers. Renaming a key replaces the Immuta object, so treat keys as IDs.
#
# Episodes build on each other, and each one builds some of its objects on
# camera. Set demo_episode to the episode about to be recorded: Terraform
# creates that episode's pre-production checklist, including what earlier
# episodes built on camera, and nothing the episode builds itself. Entries
# with an episode number (`from_episode`, or the numbers in the `tags`,
# `attributes`, `members` and `policy_episodes` maps below) exist only from
# that episode on.

variable "demo_episode" {
  description = "The episode about to be recorded, 1 to 6. Terraform sets up that episode's starting state."
  type        = number
  default     = 1

  validation {
    condition     = contains([1, 2, 3, 4, 5, 6], var.demo_episode)
    error_message = "demo_episode must be a whole number from 1 to 6."
  }
}

locals {
  # The Snowflake database data/ loads the demo data into. Fixed, because the
  # demo scripts' queries use this name.
  snowflake_database = "MERIDIAN"

  # Tables Terraform tags, by key. `tags` maps keys from local.tags to the
  # first episode the tag is applied in. HR.EMPLOYEES is registered but never
  # tagged, so it stays out of the Card Payments domain (E1).
  data_objects = {
    card_transactions = {
      connection = "snowflake"
      path       = [local.snowflake_database, "CARDS", "CARD_TRANSACTIONS"]
      tags = {
        domain_card_payments     = 1
        access_birthright        = 1
        sensitivity_confidential = 1
      }
    }

    customers = {
      connection = "snowflake"
      path       = [local.snowflake_database, "CARDS", "CUSTOMERS"]
      tags = {
        domain_card_payments = 1
        access_birthright    = 1
      }
    }

    # Granted only to Agents (policies/subscription-agents-merchant-categories.yaml).
    merchant_categories = {
      connection = "snowflake"
      path       = [local.snowflake_database, "REF", "MERCHANT_CATEGORIES"]
      tags = {
        data_reference = 1
      }
    }

    # The fraud tables join the Card Payments domain in E4, so the domain
    # shows only the card tables in E1 to E3. They never get
    # Access.Birthright: nobody has them without a request.
    fraud_signals = {
      connection = "snowflake"
      path       = [local.snowflake_database, "FRAUD", "FRAUD_SIGNALS"]
      tags = {
        sensitivity_confidential = 1
        domain_card_payments     = 4
      }
    }

    chargebacks = {
      connection = "snowflake"
      path       = [local.snowflake_database, "FRAUD", "CHARGEBACKS"]
      tags = {
        sensitivity_confidential = 1
        domain_card_payments     = 4
      }
    }
  }

  # Priya creates the domain on camera in E1, so Terraform manages it from E2.
  # `assignment_tags` (keys from local.tags) assign every data source with
  # one of the tags to the domain.
  domains = {
    card_payments = {
      name            = "Card Payments"
      description     = "Meridian's card business: card transactions, customers and fraud data."
      assignment_tags = ["domain_card_payments"]
      from_episode    = 2
    }
  }

  # Data products in the Request app (formerly Marketplace), managed only when
  # request_app_url is set (see data_products.tf). Each starts with the simple
  # review flow in review_flows/data-access.json, which E4 replaces on camera.
  data_products = {
    fraud_signals = {
      name        = "Fraud Signals"
      description = "Fraud signals and chargebacks, for fraud detection."

      # Key from local.domains, and keys from local.data_objects.
      domain = "card_payments"
      tables = ["fraud_signals", "chargebacks"]

      # Key from local.users.
      subject_matter_expert = "marcus"

      # Name of the request form from the E4 checklist, created in the Request
      # app (Terraform cannot create it). Used for access and masking
      # exception requests.
      request_form = "Fraud Signals Request Form"

      from_episode = 4
    }
  }

  # The first episode each policy in policies/ exists in. A policy built on
  # camera in episode N starts in episode N + 1, so the episode can build it.
  # Files not listed here exist in every episode.
  policy_episodes = {
    "subscription-guardrail-confidential.yaml"   = 2 # built in E1
    "subscription-birthright-card-payments.yaml" = 2 # built in E1
    "data-row-country.yaml"                      = 3 # built in E2
    "data-mask-customer-pii.yaml"                = 4 # built in E3
  }

  # Key => fully qualified tag name. Immuta creates missing parents (for
  # example "PII"). The policies in policies/ refer to these names.
  tags = {
    # Applied to tables in data_objects.tf.
    domain_card_payments     = "Domain.Card Payments"
    access_birthright        = "Access.Birthright"
    sensitivity_confidential = "Sensitivity.Confidential"
    data_reference           = "Data.Reference"

    # Applied to columns by identifiers.
    country         = "Country"
    pii_name        = "PII.Name"
    pii_email       = "PII.Email"
    pii_card_number = "PII.Card Number"
  }

  # Identifiers apply tags (keys from local.tags) to matching columns. Write
  # column name regexes in lower case: identifiers.tf also matches the
  # upper-case names Snowflake uses.
  identifiers = {
    customer_name = {
      name        = "Customer name columns"
      description = "Columns that hold a customer's name"
      type        = "columnNameRegex"
      regex       = "^customer_name$"
      tags        = ["pii_name"]
    }

    email = {
      name        = "Email columns"
      description = "Columns that hold an email address"
      type        = "columnNameRegex"
      regex       = "^email$"
      tags        = ["pii_email"]
    }

    card_number = {
      name        = "Card number columns"
      description = "Columns that hold a full card number"
      type        = "columnNameRegex"
      regex       = "^card_number$"
      tags        = ["pii_card_number"]
    }

    # Compared with the user's Country attribute by the E2 row filter. The
    # fraud tables use merchant_country, which this does not match.
    country = {
      name        = "Country columns"
      description = "Columns that hold the country (US, JP, GB, SG or AU) a row belongs to"
      type        = "columnNameRegex"
      regex       = "^country$"
      tags        = ["country"]
    }
  }

  # The people in the demo scripts. `attributes` maps each attribute name to
  # its values, each with the first episode it is assigned in. Surnames not
  # given in the scripts are made up.
  users = {
    # Head of Data Governance: builds the central policies, assigns
    # attributes and registers connections (E5).
    priya = {
      user_id     = "stu.johnstone+priya.shah@immuta.com"
      name        = "Priya Shah"
      email       = "stu.johnstone+priya.shah@immuta.com"
      permissions = ["GOVERNANCE", "USER_ADMIN", "APPLICATION_ADMIN"]
      attributes  = {}
    }

    # Card Payments domain steward. No global permissions: his domain
    # permissions (Manage Policies, Manage Data Products) are assigned in
    # Immuta, because the provider cannot manage them.
    marcus = {
      user_id     = "stu.johnstone+marcus.lee@immuta.com"
      name        = "Marcus Lee"
      email       = "stu.johnstone+marcus.lee@immuta.com"
      permissions = []
      attributes  = {}
    }

    # Card Payments analyst, New York.
    alex = {
      user_id     = "stu.johnstone+alex.rivera@immuta.com"
      name        = "Alex Rivera"
      email       = "stu.johnstone+alex.rivera@immuta.com"
      permissions = []
      attributes = {
        Country  = { US = 1 }
        Training = { "Data Privacy" = 1 }
      }
    }

    # Card Payments analyst, Tokyo. Completes her training at the end of E1
    # (on camera), so it is assigned from E2.
    jordan = {
      user_id     = "stu.johnstone+jordan.kim@immuta.com"
      name        = "Jordan Kim"
      email       = "stu.johnstone+jordan.kim@immuta.com"
      permissions = []
      attributes = {
        Country  = { JP = 1 }
        Training = { "Data Privacy" = 2 }
      }
    }

    # Compliance: sees every country (E2) and unmasked values (E3).
    casey = {
      user_id     = "stu.johnstone+casey.brooks@immuta.com"
      name        = "Casey Brooks"
      email       = "stu.johnstone+casey.brooks@immuta.com"
      permissions = []
      attributes = {
        Training = { "Data Privacy" = 1 }
      }
    }

    # Fraud data scientist (E4, E5). Needs a Snowflake user for the fraud
    # tables, like Alex, Jordan and Casey.
    sam = {
      user_id     = "stu.johnstone+sam.patel@immuta.com"
      name        = "Sam Patel"
      email       = "stu.johnstone+sam.patel@immuta.com"
      permissions = []
      attributes = {
        Training = { "Data Privacy" = 1 }
      }
    }

    # Intern, denied automatically (E4).
    riley = {
      user_id     = "stu.johnstone+riley.chen@immuta.com"
      name        = "Riley Chen"
      email       = "stu.johnstone+riley.chen@immuta.com"
      permissions = []
      attributes  = {}
    }
  }

  # Group names are used in policies/. `members` maps keys from local.users
  # to the first episode they are members in.
  groups = {
    # Casey joins from E2, when she first needs the card tables. In E1 the
    # group holds only Alex and Jordan.
    card_payments_analysts = {
      name        = "Card Payments Analysts"
      description = "Card Payments analysts"
      email       = "card-payments-analysts@example.com"
      members     = { alex = 1, jordan = 1, casey = 2 }
    }

    compliance = {
      name        = "Compliance"
      description = "Compliance team: exempt from country filtering and masking"
      email       = "compliance@example.com"
      members     = { casey = 1 }
    }

    fraud_analysts = {
      name        = "fraud-analysts"
      description = "Fraud data scientists"
      email       = "fraud-analysts@example.com"
      members     = { sam = 1 }
    }

    interns = {
      name        = "Interns"
      description = "Interns"
      email       = "interns@example.com"
      members     = { riley = 1 }
    }

    # The Meridian Analyst Assistant (E6). The agent is registered in
    # Authorization Connect, outside Terraform: add its Immuta user's email to
    # existing_members once it exists.
    agents = {
      name             = "Agents"
      description      = "Registered AI agents"
      email            = "agents@example.com"
      members          = {}
      existing_members = []
    }
  }
}
