# Every YAML file in policies/ is one global policy, in the Immuta V2 policy
# format. Adding a file adds a policy and deleting a file deletes it.
# Requires the GOVERNANCE permission.
resource "immuta_global_policy" "policies" {
  for_each = fileset("${path.module}/policies", "*.yaml")

  policy = file("${path.module}/policies/${each.value}")

  # The policies refer to tags, groups, attributes and domains by name, so
  # create those first.
  depends_on = [
    immuta_tag.tags,
    immuta_group.groups,
    immuta_domain.domains,
  ]
}

# Domain policies, one directory per domain in policies/domains/ (for example
# policies/domains/hospitals/). In the federated governance demo (DEMO.md)
# each domain's own data governance team owns its directory, while the central
# team owns the global policies above. Every policy here should be scoped to
# its domain with a `domains` circumstance. The fileset above does not recurse,
# so these files are not also picked up as global policies.
resource "immuta_global_policy" "domain_policies" {
  for_each = fileset("${path.module}/policies/domains", "*/*.yaml")

  policy = file("${path.module}/policies/domains/${each.value}")

  # Domain policies refine the central policies (for example a reveal policy
  # unmasks a column a central masking policy masks), so create them last.
  depends_on = [
    immuta_tag.tags,
    immuta_group.groups,
    immuta_domain.domains,
    immuta_global_policy.policies,
  ]
}
