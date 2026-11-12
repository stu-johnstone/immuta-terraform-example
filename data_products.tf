# Data products from local.data_products. The Request app API needs its own
# URL and token: set request_app_url in environments/<environment>.tfvars and
# IMMUTA_REQUEST_APP_TOKEN in the environment (see README.md). Without
# request_app_url no data products are managed, so environments without the
# Request app can still plan and apply everything else.
locals {
  managed_data_products = var.request_app_url == null ? {} : local.data_products
}

# Subject matter experts, by email. The Request app identifies them by global
# user ID, which is looked up from their username and identity manager.
data "immuta_user" "data_product_experts" {
  for_each = toset([for product in local.managed_data_products : product.subject_matter_expert])

  email = each.value
}

data "immuta_global_user" "data_product_experts" {
  for_each = data.immuta_user.data_product_experts

  username = each.value.user_id
  iam_id   = each.value.iam_id
}

# Request forms, by name. Immuta requires them to create a data product.
data "immuta_request_form" "data_products" {
  for_each = toset([for product in local.managed_data_products : product.request_form])

  name = each.value
}

# The data sources in each data product's domain.
data "immuta_domain_data_sources" "data_products" {
  for_each = local.managed_data_products

  domain_id = immuta_domain.domains[each.value.domain].id

  # Data sources join a domain through their business unit tag, so read the
  # domain once the tags and assignments exist.
  depends_on = [
    immuta_domain_dynamic_assignment.assignments,
    immuta_data_object_tag.vitalis,
  ]
}

# The data product's tables: the domain's data sources whose names end in one
# of its table names, for example
# "snowflake"."OPERATIONAL"."DENTAL"."GOLD_CLINIC_DAILY".
locals {
  data_product_data_sources = {
    for key, product in local.managed_data_products : key => [
      for data_source in data.immuta_domain_data_sources.data_products[key].data_sources :
      data_source.id if contains(product.tables, trim(reverse(split(".", data_source.name))[0], "\""))
    ]
  }
}

resource "immuta_data_product" "data_products" {
  for_each = local.managed_data_products

  lifecycle {
    # Immuta assigns data sources to a new domain in the background, so on the
    # first apply the domain can still be empty when it is read. Fail rather
    # than create a data product without its tables; apply again once Immuta
    # has caught up.
    precondition {
      condition     = length(local.data_product_data_sources[each.key]) == length(each.value.tables)
      error_message = "Found ${length(local.data_product_data_sources[each.key])} of the ${length(each.value.tables)} tables for data product \"${each.value.name}\" in domain \"${each.value.domain}\". Immuta may still be assigning data sources to the domain; run terraform apply again in a minute."
    }
  }

  name                     = each.value.name
  description              = each.value.description
  domains                  = [immuta_domain.domains[each.value.domain].id]
  subject_matter_expert_id = data.immuta_global_user.data_product_experts[each.value.subject_matter_expert].global_user_id

  data_access_request_form_id       = data.immuta_request_form.data_products[each.value.request_form].id
  masking_exception_request_form_id = data.immuta_request_form.data_products[each.value.request_form].id

  data_sources = local.data_product_data_sources[each.key]
}

# Every data product's access requests use the one dynamic review flow in
# review_flows/vitalis-flow.json: requests of 5 days or less are approved,
# longer ones go to human review. Its form node's requestFormId is templated
# with the data product's request_form from locals.tf. Dynamic review flows
# must be enabled on the tenant. A data product always has a review flow:
# removing this resource leaves the last saved flow on the data product.
resource "immuta_data_product_review_flow" "data_access" {
  for_each = immuta_data_product.data_products

  data_product_id = each.value.id
  request_type    = "DATA_ACCESS"

  review_flow = templatefile("${path.module}/review_flows/vitalis-flow.json", {
    request_form_id = data.immuta_request_form.data_products[local.managed_data_products[each.key].request_form].id
  })
}
