locals {
  # Every YAML file in policies/ is a policy. Those in local.policy_episodes
  # exist only from that episode on; the others exist in every episode.
  policy_files = toset([
    for file in fileset("${path.module}/policies", "*.yaml") : file
    if var.demo_episode >= lookup(local.policy_episodes, file, 1)
  ])
}

# One global policy per file, in the Immuta V2 policy format. Adding a file
# adds a policy and deleting a file deletes it. Requires the GOVERNANCE
# permission.
resource "immuta_global_policy" "policies" {
  for_each = local.policy_files

  policy = file("${path.module}/policies/${each.value}")

  # The policies refer to tags, groups, attributes and domains by name, so
  # create those first.
  depends_on = [
    immuta_tag.tags,
    immuta_group.groups,
    immuta_domain.domains,
  ]
}
