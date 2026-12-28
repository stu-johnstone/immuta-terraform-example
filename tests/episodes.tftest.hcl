# Checks what Terraform manages for each demo episode, with a mocked provider:
# no Immuta tenant or Snowflake account is contacted. Run with
# `make test` (or `terraform test`).

mock_provider "immuta" {
  # Immuta profile, group and tag IDs are numbers in strings, which other
  # resources and tonumber() in connections.tf rely on.
  mock_data "immuta_user" {
    defaults = {
      id = "1"
    }
  }

  mock_resource "immuta_user" {
    defaults = {
      id = "1"
    }
  }

  mock_resource "immuta_group" {
    defaults = {
      id = "1"
    }
  }

  mock_resource "immuta_tag" {
    defaults = {
      id = "1"
    }
  }
}

variables {
  immuta_host                = "https://example.hosted.immutacloud.com/"
  request_app_url            = "https://na.api.immutacloud.com/marketplace"
  data_owner_email           = "data.owner@example.com"
  snowflake_host             = "abc12345.us-east-1.snowflakecomputing.com"
  snowflake_warehouse        = "IMMUTA_WH"
  snowflake_role             = "IMMUTA_SYSTEM_ROLE"
  snowflake_username         = "IMMUTA_DEMO"
  snowflake_private_key_file = "tests/fake_snowflake_key.txt"
}

run "episode_1_starts_before_anything_built_on_camera" {
  command = plan

  variables {
    demo_episode = 1
  }

  assert {
    condition     = length(immuta_domain.domains) == 0
    error_message = "E1 builds the Card Payments domain on camera, so Terraform must not create it."
  }

  assert {
    condition     = toset(keys(immuta_global_policy.policies)) == toset(["subscription-agents-merchant-categories.yaml"])
    error_message = "E1 must start with only the Agents policy."
  }

  assert {
    condition     = !contains(keys(immuta_user_attribute.attributes), "jordan:Training:Data Privacy")
    error_message = "Jordan gets her training on camera in E1."
  }

  assert {
    condition     = toset(keys(immuta_group_user.memberships)) == toset(["card_payments_analysts:alex", "card_payments_analysts:jordan", "compliance:casey", "fraud_analysts:sam", "interns:riley"])
    error_message = "Unexpected group memberships in E1."
  }

  assert {
    condition     = !contains(keys(immuta_data_object_tag.tables), "fraud_signals:domain_card_payments")
    error_message = "The fraud tables must not be in the Card Payments domain before E4."
  }

  assert {
    condition     = contains(keys(immuta_data_object_tag.tables), "card_transactions:sensitivity_confidential") && contains(keys(immuta_data_object_tag.tables), "customers:domain_card_payments")
    error_message = "The card tables must be tagged as the E1 checklist says."
  }

  assert {
    condition     = length(immuta_data_product.data_products) == 0 && length(immuta_data_product_review_flow.data_access) == 0
    error_message = "The Fraud Signals data product and its review flow are E4 prerequisites."
  }
}

run "episode_2_has_episode_1_results" {
  command = plan

  variables {
    demo_episode = 2
  }

  assert {
    condition     = keys(immuta_domain.domains) == ["card_payments"] && keys(immuta_domain_dynamic_assignment.assignments) == ["card_payments"]
    error_message = "E2 needs the Card Payments domain from E1."
  }

  assert {
    condition = toset(keys(immuta_global_policy.policies)) == toset([
      "subscription-agents-merchant-categories.yaml",
      "subscription-guardrail-confidential.yaml",
      "subscription-birthright-card-payments.yaml",
    ])
    error_message = "E2 needs the E1 policies and not its own row filter."
  }

  assert {
    condition     = contains(keys(immuta_user_attribute.attributes), "jordan:Training:Data Privacy")
    error_message = "Jordan has her training from E2."
  }

  assert {
    condition     = contains(keys(immuta_group_user.memberships), "card_payments_analysts:casey")
    error_message = "Casey needs table access from E2."
  }
}

run "episode_3_has_the_row_filter" {
  command = plan

  variables {
    demo_episode = 3
  }

  assert {
    condition     = contains(keys(immuta_global_policy.policies), "data-row-country.yaml") && !contains(keys(immuta_global_policy.policies), "data-mask-customer-pii.yaml")
    error_message = "E3 needs the E2 row filter and not its own masking policy."
  }
}

run "episode_4_has_the_fraud_data_product" {
  command = plan

  variables {
    demo_episode = 4
  }

  assert {
    condition     = contains(keys(immuta_global_policy.policies), "data-mask-customer-pii.yaml") && length(immuta_global_policy.policies) == 5
    error_message = "E4 needs every policy from E1 to E3."
  }

  assert {
    condition     = contains(keys(immuta_data_object_tag.tables), "fraud_signals:domain_card_payments") && contains(keys(immuta_data_object_tag.tables), "chargebacks:domain_card_payments")
    error_message = "The fraud tables must be in the Card Payments domain in E4."
  }

  assert {
    condition     = !contains(keys(immuta_data_object_tag.tables), "fraud_signals:access_birthright") && !contains(keys(immuta_data_object_tag.tables), "chargebacks:access_birthright")
    error_message = "The fraud tables must never match the birthright policy."
  }

  assert {
    condition     = keys(immuta_data_product.data_products) == ["fraud_signals"]
    error_message = "E4 needs the Fraud Signals data product."
  }

  assert {
    condition     = keys(immuta_data_product_review_flow.data_access) == ["fraud_signals"]
    error_message = "The Fraud Signals data product needs its starting review flow."
  }
}

run "no_data_product_without_the_request_app" {
  command = plan

  variables {
    demo_episode    = 4
    request_app_url = null
  }

  assert {
    condition     = length(immuta_data_product.data_products) == 0
    error_message = "Data products need request_app_url."
  }
}

run "episode_6_has_every_policy" {
  command = plan

  variables {
    demo_episode = 6
  }

  assert {
    condition     = length(immuta_global_policy.policies) == 5
    error_message = "E6 needs every policy from E1 to E3 and the Agents policy."
  }
}

run "policy_episodes_names_existing_files" {
  command = plan

  assert {
    condition     = alltrue([for file in keys(local.policy_episodes) : fileexists("policies/${file}")])
    error_message = "Every file in local.policy_episodes must exist in policies/."
  }
}

run "rejects_an_unknown_episode" {
  command = plan

  variables {
    demo_episode = 7
  }

  expect_failures = [var.demo_episode]
}
