locals {
  # Domains that exist in demo_episode. The domain is built on camera in E1,
  # so it is managed from E2.
  managed_domains = {
    for key, domain in local.domains : key => domain
    if var.demo_episode >= domain.from_episode
  }
}

resource "immuta_domain" "domains" {
  for_each = local.managed_domains

  name        = each.value.name
  description = each.value.description

  # Going back to an earlier episode deletes the domain. Data sources added
  # by the dynamic assignment stay in it after the assignment is destroyed,
  # so remove them first rather than failing.
  force_destroy = true
}

# Every data source with one of the domain's tags is in the domain. The tags
# are applied to the tables in data_objects.tf.
resource "immuta_domain_dynamic_assignment" "assignments" {
  for_each = { for key, domain in local.managed_domains : key => domain if length(domain.assignment_tags) > 0 }

  domain_id = immuta_domain.domains[each.key].id
  tags      = [for tag in each.value.assignment_tags : immuta_tag.tags[tag].name]
}
