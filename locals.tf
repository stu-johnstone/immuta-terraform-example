# Example data for the demo in DEMO.md, using the Vitalis Health data in
# data/vitalis_health, loaded into Snowflake. Add or change entries here; the
# resources in the other .tf files create one Immuta object per entry.
#
# Map keys (for example `cassandra` or `analytics`) are stable Terraform
# identifiers. Renaming a key replaces the Immuta object, so treat keys as IDs.

locals {
  # Vitalis Health's businesses: one Snowflake schema each (in
  # var.snowflake_database). Each schema is tagged with `tag` (a key from
  # local.tags), which business unit subscription policies and domains match
  # on. `gold_tables` make up the business unit's data product.
  #
  # `sensitivity` gives every silver and gold table exactly one level, applied
  # as the tag "Sensitivity.<Level>" (data_objects.tf):
  #   public     business figures and reference lists      automatic
  #   secure     customers and operations (PII masked)     automatic
  #   sensitive  health information: diagnoses, identifiers,
  #              medical alerts                            request, guardrail
  #   secret     free-text notes and controlled drugs      request, guardrail
  # A user's Clearance lists every level they hold (Secure, Sensitive, Secret).
  # See policies/subscription-*.yaml. Bronze tables are not tagged, so no
  # policy grants them. Snowflake names are upper case.
  vitalis_business_units = {
    health_insurance = {
      schema      = "HEALTH_INSURANCE"
      tag         = "bu_health_insurance"
      gold_tables = ["GOLD_CLAIMS_MONTHLY", "GOLD_COVER_MIX", "GOLD_MEMBER_360"]

      sensitivity = {
        GOLD_CLAIMS_MONTHLY        = "public"
        GOLD_COVER_MIX             = "public"
        SILVER_PROVIDERS           = "public"
        GOLD_MEMBER_360            = "secure"
        SILVER_MEMBERS             = "secure"
        SILVER_POLICIES            = "secure"
        SILVER_CLAIMS              = "sensitive"
        SILVER_MEMBER_INTERACTIONS = "secret"
      }
    }

    hospitals = {
      schema      = "HOSPITALS"
      tag         = "bu_hospitals"
      gold_tables = ["GOLD_DAILY_ADMISSIONS", "GOLD_HOSPITAL_CENSUS", "GOLD_LENGTH_OF_STAY", "GOLD_PATIENT_JOURNEY"]

      sensitivity = {
        GOLD_DAILY_ADMISSIONS    = "public"
        GOLD_HOSPITAL_CENSUS     = "public"
        GOLD_LENGTH_OF_STAY      = "public"
        SILVER_HOSPITALS         = "public"
        SILVER_PATIENTS          = "sensitive"
        SILVER_ADMISSIONS        = "sensitive"
        GOLD_PATIENT_JOURNEY     = "sensitive"
        SILVER_CLINICAL_NOTES    = "secret"
        SILVER_MEDICATION_ORDERS = "secret"
      }
    }

    dental = {
      schema      = "DENTAL"
      tag         = "bu_dental"
      gold_tables = ["GOLD_CLINIC_DAILY", "GOLD_PATIENT_RECALL", "GOLD_TREATMENT_MIX"]

      sensitivity = {
        GOLD_CLINIC_DAILY      = "public"
        GOLD_TREATMENT_MIX     = "public"
        SILVER_CLINICS         = "public"
        SILVER_APPOINTMENTS    = "secure"
        SILVER_TREATMENTS      = "secure"
        SILVER_DENTAL_PATIENTS = "sensitive"
        GOLD_PATIENT_RECALL    = "sensitive"
        SILVER_DENTAL_NOTES    = "secret"
      }
    }
  }

  # One domain per business unit. `assignment_tags` (keys from local.tags)
  # assign every data source with one of the tags to the domain.
  domains = {
    health_insurance = {
      name            = "Health Insurance"
      description     = "Vitalis private health insurance: members, policies, claims, providers and interactions"
      assignment_tags = ["bu_health_insurance"]

      # Keys from local.identifiers. Immuta copies each reference identifier
      # into the domain; the original is left untouched.
      reference_identifiers = ["name", "date_of_birth", "contact_details", "financial_account", "region", "health_identifier", "diagnosis", "clinical_notes"]
    }

    hospitals = {
      name                  = "Hospitals"
      description           = "Vitalis private hospitals: patients, admissions, clinical notes and medication orders"
      assignment_tags       = ["bu_hospitals"]
      reference_identifiers = ["name", "date_of_birth", "contact_details", "financial_account", "region", "health_identifier", "diagnosis", "clinical_notes"]
    }

    dental = {
      name                  = "Dental"
      description           = "Vitalis dental clinics: patients, appointments, treatments and dental notes"
      assignment_tags       = ["bu_dental"]
      reference_identifiers = ["name", "date_of_birth", "contact_details", "financial_account", "region", "health_identifier", "diagnosis", "clinical_notes"]
    }
  }

  # Data products in the Request app (formerly Marketplace), managed only when
  # request_app_url is set (see data_products.tf). Who can use the tables is
  # still decided by the subscription policies.
  data_products = {
    health_insurance_insights = {
      name        = "Health Insurance Insights"
      description = "Gold (business insight) tables for Vitalis Health Insurance."

      # Key from local.domains. The data product's data sources are the tables
      # in this domain with these names.
      domain = "health_insurance"
      tables = local.vitalis_business_units.health_insurance.gold_tables

      # Email of an existing Immuta user.
      subject_matter_expert = "stu.johnstone@immuta.com"

      # Name of an existing Request app request form, used both for access
      # requests and masking exception requests.
      request_form = "Standard Request Form"
    }

    hospitals_insights = {
      name                  = "Hospitals Insights"
      description           = "Gold (business insight) tables for Vitalis Hospitals."
      domain                = "hospitals"
      tables                = local.vitalis_business_units.hospitals.gold_tables
      subject_matter_expert = "stu.johnstone@immuta.com"
      request_form          = "Standard Request Form"
    }

    dental_insights = {
      name                  = "Dental Insights"
      description           = "Gold (business insight) tables for Vitalis Dental."
      domain                = "dental"
      tables                = local.vitalis_business_units.dental.gold_tables
      subject_matter_expert = "stu.johnstone@immuta.com"
      request_form          = "Standard Request Form"
    }
  }

  # Key => fully qualified tag name. Tags are hierarchical, and Immuta creates
  # missing parents (for example "PII"). The policies in policies/ refer to
  # these names.
  tags = {
    # Applied to columns by identifiers.
    pii_name              = "PII.Name"
    pii_date_of_birth     = "PII.Date of Birth"
    pii_contact_details   = "PII.Contact Details"
    pii_financial_account = "PII.Financial Account"
    region                = "Data.Region"
    phi_health_identifier = "PHI.Health Identifier"
    phi_diagnosis         = "PHI.Diagnosis"
    phi_clinical_notes    = "PHI.Clinical Notes"

    # Applied to schemas and tables in data_objects.tf.
    bu_health_insurance = "Business Unit.Health Insurance"
    bu_hospitals        = "Business Unit.Hospitals"
    bu_dental           = "Business Unit.Dental"

    # One per table, from vitalis_business_units sensitivity.
    sensitivity_public    = "Sensitivity.Public"
    sensitivity_secure    = "Sensitivity.Secure"
    sensitivity_sensitive = "Sensitivity.Sensitive"
    sensitivity_secret    = "Sensitivity.Secret"

    # Used by the HR framework.
    employee_name          = "Discovered.Employee Name"
    internal_employee_data = "HR Framework.Internal Employee Data"
  }

  # Classification frameworks apply a tag to columns based on tags already
  # found on the column, its neighbouring columns or its data source.
  frameworks = {
    hr = {
      short_name  = "HR Information v2"
      name        = "HR Information Framework v2"
      description = "Finds internal employee information and tags it for HR."
      active      = true

      # Tags used by the framework (keys from local.tags) => confidentiality
      # sensitivity: 0 non-sensitive, 1 sensitive, 2 highly sensitive, or null
      # for none.
      tags = {
        internal_employee_data = 1
      }

      # Each rule applies `classification_tag` when one of its criteria tags
      # is found. Criteria are `column_tags` (same column),
      # `neighbor_column_tags` (any column in the data source) and
      # `table_tags` (the data source); omit the ones a rule does not use.
      rules = {
        employee_data = {
          name                 = "Employee data"
          classification_tag   = "internal_employee_data"
          neighbor_column_tags = ["employee_name"]
        }
      }
    }
  }

  # Identifiers apply tags (keys from local.tags) to matching columns. These
  # match the Vitalis column names, in bronze, silver and
  # gold. Write column name regexes in lower case: identifiers.tf also
  # matches the upper-case names Snowflake uses.
  # `domain = null` makes a tenant-wide reference identifier; set it to a key
  # from local.domains to create the identifier inside that domain.
  identifiers = {
    # Names and dates of birth are masked unless a user is approved to see
    # them (see policies/data-mask-names-dob.yaml).
    name = {
      name        = "Person name columns"
      description = "Columns that hold a person's name"
      type        = "columnNameRegex"
      regex       = "^(first_name|last_name|guardian_name|next_of_kin_name)$"
      tags        = ["pii_name"]
      domain      = null
    }

    date_of_birth = {
      name        = "Date of birth columns"
      description = "Columns that hold a date of birth"
      type        = "columnNameRegex"
      regex       = "^date_of_birth$"
      tags        = ["pii_date_of_birth"]
      domain      = null
    }

    contact_details = {
      name        = "Contact detail columns"
      description = "Columns that hold an email address, phone number or street address"
      type        = "columnNameRegex"
      regex       = "^(email|phone|mobile_phone|address_line|next_of_kin_phone)$"
      tags        = ["pii_contact_details"]
      domain      = null
    }

    financial_account = {
      name        = "Financial account columns"
      description = "Columns that hold a card number, BSB or account number"
      type        = "columnNameRegex"
      regex       = "^(card_number|bsb|debit_bsb|debit_account_number)$"
      tags        = ["pii_financial_account"]
      domain      = null
    }

    # Every silver and gold table has a `region` column (APAC, EMEA or AMER),
    # which the row-level policy compares with the user's Region attribute.
    region = {
      name        = "Region columns"
      description = "Columns that hold the region (APAC, EMEA or AMER) a row belongs to"
      type        = "columnNameRegex"
      regex       = "^region$"
      tags        = ["region"]
      domain      = null
    }

    # Vitalis health data (see policies/data-mask-health.yaml).
    health_identifier = {
      name        = "Health identifier columns"
      description = "Columns that hold a Medicare number, IHI or NHI number"
      type        = "columnNameRegex"
      regex       = "^(medicare_number|health_identifier)$"
      tags        = ["phi_health_identifier"]
      domain      = null
    }

    diagnosis = {
      name        = "Diagnosis columns"
      description = "Columns that hold a diagnosis code or description"
      type        = "columnNameRegex"
      regex       = "^(diagnosis_code|primary_diagnosis_code|diagnosis_description)$"
      tags        = ["phi_diagnosis"]
      domain      = null
    }

    clinical_notes = {
      name        = "Clinical note columns"
      description = "Free-text clinical and contact notes, which can contain phone and Medicare numbers"
      type        = "columnNameRegex"
      regex       = "^(notes|note_text|latest_note|last_contact_note)$"
      tags        = ["phi_clinical_notes"]
      domain      = null
    }

    # Created directly inside the Dental domain: a dental patient's medical
    # alerts (allergies, anticoagulants, pregnancy) are treated as diagnoses.
    dental_medical_alerts = {
      name        = "Medical alert columns"
      description = "Columns that hold a dental patient's medical alerts"
      type        = "columnNameRegex"
      regex       = "^medical_alerts$"
      tags        = ["phi_diagnosis"]
      domain      = "dental"
    }
  }

  # The people in DEMO.md. In the demo their attributes come from Entra; here
  # they are set directly so the story can be replayed with Terraform.
  users = {
    # New analytics employee. Her BusinessUnit values give her the public
    # tables of every business, and Clearance Secure their secure tables;
    # Clearance Sensitive lets her request health information;
    # her Region limits the rows she sees, and PII is masked.
    cassandra = {
      user_id     = "stu.johnstone+cassandra.lee@immuta.com"
      name        = "Cassandra Lee"
      email       = "stu.johnstone+cassandra.lee@immuta.com"
      permissions = []

      # Attribute name => list of values.
      attributes = {
        BusinessUnit = ["Dental", "Health Insurance", "Hospitals"]
        Clearance    = ["Secure", "Sensitive"]
        Region       = ["APAC"]

        # Brian's approval of unmasked names and dates of birth (DEMO.md):
        # uncomment when her request is approved. Until then all PII is
        # masked for her.
        # "PII Access" = ["Names and Dates of Birth"]
      }
    }

    # Manager. His BusinessUnit decides which business's data he sees: moved
    # from Health Insurance to Hospitals (DEMO.md), with no policy change.
    brian = {
      user_id     = "stu.johnstone+brian.walsh@immuta.com"
      name        = "Brian Walsh"
      email       = "stu.johnstone+brian.walsh@immuta.com"
      permissions = []

      attributes = {
        BusinessUnit = ["Hospitals"]
        Clearance    = ["Secure", "Sensitive"]
        Region       = ["APAC"]
      }
    }

    # CEO. The Executives group entitles her to the public and secure tables
    # of every business, with no standing access to person-level data;
    # Clearance Sensitive lets her be granted health information on request.
    #
    # She also plays the central data governance team in the federated
    # governance demo (DEMO.md): GOVERNANCE lets her see and edit every
    # domain, policy and data product. It grants no data access.
    alice = {
      user_id     = "stu.johnstone+alice.morgan@immuta.com"
      name        = "Alice Morgan"
      email       = "stu.johnstone+alice.morgan@immuta.com"
      permissions = ["GOVERNANCE"]

      attributes = {
        Clearance = ["Sensitive"]
        Region    = ["APAC", "EMEA", "AMER"]
      }
    }

    # On-behalf-of (OBO) demo user. No permissions, attributes or groups, so
    # no policy grants him any table: anything he sees comes from an approved
    # request.
    #
    # Granted tables are still row-filtered by Region
    # (policies/data-row-region.yaml): without a Region he would see the
    # tables of an approved request but no rows. Sensitive tables can only be
    # granted with Clearance Sensitive (policies/subscription-sensitive.yaml);
    # uncomment it when a request should cover Sensitive tables. Neither
    # attribute grants a table on its own.
    daniel = {
      user_id     = "stu.johnstone+daniel.park@immuta.com"
      name        = "Daniel Park"
      email       = "stu.johnstone+daniel.park@immuta.com"
      permissions = []

      attributes = {
        # Clearance = ["Sensitive"]
        Region = ["APAC"]
      }
    }
  }

  # Group names are used in policies/ subscription policies.
  groups = {
    analytics = {
      name        = "Analytics"
      description = "Analytics team"
      email       = "analytics@example.com"

      # Keys from local.users.
      members = ["cassandra"]

      # Attribute name => value.
      attributes = {
        Department = "Analytics"
      }
    }

    executives = {
      name        = "Executives"
      description = "Executive team"
      email       = "executives@example.com"
      members     = ["alice"]

      attributes = {
        Department = "Executive"
      }
    }

    # Vitalis treating clinicians: see diagnoses and unredacted clinical notes
    # (policies/data-mask-health.yaml). Add members as needed.
    clinicians = {
      name        = "Clinicians"
      description = "Vitalis treating clinicians"
      email       = "clinicians@example.com"
      members     = []
      attributes  = {}
    }

    # Hospitals care managers: diagnoses are revealed to them in Hospitals
    # data only, by the Hospitals domain's own reveal policy
    # (policies/domains/hospitals/data-reveal-diagnosis.yaml).
    hospitals_care_managers = {
      name        = "Hospitals Care Managers"
      description = "Vitalis Hospitals care managers"
      email       = "hospitals-care-managers@example.com"
      members     = ["brian"]
      attributes  = {}
    }

    # Health Insurance claims assessors: names and dates of birth are revealed
    # to them in Health Insurance data only, by that domain's reveal policy
    # (policies/domains/health_insurance/data-reveal-names-dob.yaml). No
    # members: a second domain policy example, not used in the demo.
    health_insurance_claims_assessors = {
      name        = "Health Insurance Claims Assessors"
      description = "Vitalis Health Insurance claims assessors"
      email       = "health-insurance-claims-assessors@example.com"
      members     = []
      attributes  = {}
    }

    # Exempt from the region row filter (policies/data-row-region.yaml), so
    # members see rows from every region. PII masking still applies.
    data_stewards = {
      name        = "Data Stewards"
      description = "Sees rows from every region"
      email       = "data-stewards@example.com"
      members     = []

      # Existing Immuta users that are not in local.users (for example SSO
      # users), by email.
      existing_members = ["stu.johnstone@immuta.com"]

      attributes = {}
    }
  }
}
