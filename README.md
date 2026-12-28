# Immuta in Action: Meridian Bank demo

Terraform for the demo environment of the six-episode "Immuta in Action"
series in [`scripts/`](scripts/), using the
[`terraform-provider-immuta`](https://github.com/stu-johnstone/terraform-provider-immuta)
provider. The provider is currently private.

All of Meridian Bank's data, card and fraud, is in Snowflake.
Terraform sets up the users, groups, attributes, tags, connections and
starting state for each episode, so you can record the episodes in order or
jump to any one of them.

## How episodes work

Each episode builds some objects on camera, and later episodes start from
them. Set `demo_episode` to the episode you are about to record. Terraform
then creates that episode's pre-production checklist, including everything
earlier episodes built on camera, and nothing the episode builds itself.

| `demo_episode` | Terraform adds | Built on camera, so not managed |
|---|---|---|
| 1 | Users, groups, attributes, tags, identifiers, the Snowflake connection, table tags, the Agents policy (E6) | Card Payments domain, guardrail and birthright policies, Jordan's training |
| 2 | Card Payments domain, the E1 guardrail and birthright policies, Jordan's training, Casey in Card Payments Analysts | Country row filter |
| 3 | The E2 row filter | PII masking policy |
| 4 | The E3 masking policy, fraud tables in the domain, the Fraud Signals data product with a simple review flow | The Fraud Signals review flow, which replaces the simple one |
| 5 | Nothing new | Entra ID and Power BI connections, the dashboard policy |
| 6 | Nothing new | Everything in the agent portal |

Set it in `environments/<environment>.tfvars`, or per command:

    make plan EPISODE=3
    make apply EPISODE=3

Before moving to another episode, run the reset steps at the end of the
episode's script. They delete what was built on camera; otherwise Terraform
fails creating objects that already exist with the same names, such as the
Card Payments domain or the E1 policies. Moving back to an earlier episode
deletes what Terraform added for later ones.

The Terraform version of the E1 birthright policy also requires the
`Access.Birthright` tag, which only the card tables have. Without it the
policy would cover the whole domain, including the fraud tables added in E4,
that nobody may have without a request.

### Not managed by Terraform

The provider has no resources for these, so set them up in Immuta or on the
platform:

- **Every episode:** passwords or SSO for the demo users, and a Snowflake
  user for each person who queries data (Alex, Jordan, Casey, Sam), mapped
  to their Immuta user. For E6, hide Alex's and Jordan's Snowflake users:
  the point is that they don't need one.
- **From E2:** give Marcus Manage Policies on the Card Payments domain.
- **E4:** give Marcus Manage Data Products on the domain, and create the
  request form `Fraud Signals Request Form` in the Request app before
  applying (the name is in `locals.tf`). Its one multiple-choice question is
  "What will you use this data for?": Fraud detection, Marketing analytics,
  Other. Dynamic review flows and review assist must be enabled.
- **E5:** the Immuta system account in Entra ID (`GroupMember.ReadWrite.All`,
  `Group.Read.All`, `User.Read.All`), the empty Entra group
  `immuta-uac-fraud-dashboard`, and the Power BI report shared only with
  that group. Sam keeps his E4 access to Fraud Signals.
- **E6:** register the Meridian Analyst Assistant in Authorization Connect
  and add it to the `Agents` group (add its email to `existing_members` in
  `locals.tf`). E5 and E6 need the E4 review flow: keep it after recording
  E4, or build it again.

### Review flows

Each data product starts with the simple dynamic review flow in
`review_flows/data-access.json`: requests of 5 days or less are approved,
longer ones go to human review. Terraform sets it when it creates the data
product and then ignores changes to it, so the flow Marcus builds in E4 is not
overwritten by later applies. To apply a change to the JSON, replace the
resource:

    terraform apply -replace='immuta_data_product_review_flow.data_access["fraud_signals"]'

## Demo data

Load the data before the first apply. See [`data/README.md`](data/README.md).

## Environments

Terraform workspaces represent environments. `non-prod` is the default and the
only one this demo needs. Each environment's settings come from
`environments/<environment>.tfvars`, which is gitignored and passed by the
Makefile with `-var-file`:

    cp environments/non-prod.tfvars.example environments/non-prod.tfvars

## Credentials

Secrets go in a `.env` file in the repository root. It is gitignored, and
`make plan`, `apply` and `destroy` load it:

    cp .env.example .env

| Variable | What it is |
|---|---|
| `IMMUTA_API_KEY` | Immuta API key |
| `IMMUTA_REQUEST_APP_TOKEN` | Immuta personal access token for the Request app API, for the data product (E4) |

A blank value in `.env` overrides one already exported in your shell.

Before applying, create the Immuta user in Snowflake with the connection's
setup script (a user with a key pair, a role and a warehouse), and create the
key pair as described below.

### Snowflake key pair

Immuta's API does not accept a password or programmatic access token for
Snowflake, so the Immuta user signs in with a key pair. Terraform reads the
private key from a file; it is not an environment variable.

| File | What it is | Used by |
|---|---|---|
| `~/.ssh/immuta_snowflake_key.p8` | Private key: unencrypted PKCS#8 RSA, 2048-bit | Terraform (`snowflake_private_key_file`, which defaults to this path) |
| `~/.ssh/immuta_snowflake_key.pub` | Public key | Snowflake (`ALTER USER ... SET RSA_PUBLIC_KEY`) |

Snowflake only supports RSA keys, so an `id_ed25519` key will not work. Create
the pair and give Snowflake the public key:

    openssl genrsa 2048 | openssl pkcs8 -topk8 -inform PEM -nocrypt -out ~/.ssh/immuta_snowflake_key.p8
    openssl rsa -in ~/.ssh/immuta_snowflake_key.p8 -pubout -out ~/.ssh/immuta_snowflake_key.pub
    chmod 600 ~/.ssh/immuta_snowflake_key.p8

    # The public key as one line, for RSA_PUBLIC_KEY
    grep -v -- '-----' ~/.ssh/immuta_snowflake_key.pub | tr -d '\n'

Then, in Snowflake:

    ALTER USER <immuta user> SET RSA_PUBLIC_KEY = '<that line>';

To keep the key somewhere else, set `snowflake_private_key_file` in
`environments/<environment>.tfvars`. The key ends up in the Terraform state, as
all connection credentials do.

Secrets must never be committed to the repository or printed by scripts.

Destroying a connection deletes every data object registered through it.
Uncomment `prevent_destroy` in `connections.tf` to guard against that.

## Usage

    make init
    make validate
    make test
    make plan
    make apply

`apply` and `destroy` ask for confirmation. Set `AUTO_APPROVE=true` to skip
it, for example `AUTO_APPROVE=true make apply`.

`make test` runs `tests/episodes.tftest.hcl`, which checks what is managed in
each episode against a mocked provider, without contacting Immuta.

No Terraform backend is configured; state is stored locally for simplicity.

## Project structure

| Path | What it holds |
|---|---|
| `locals.tf` | `demo_episode`, and every user, group, tag, identifier, table, domain and data product, with the episode each one starts in |
| `connections.tf` | The Snowflake connection |
| `data_objects.tf` | Data policy settings and tags on the demo tables |
| `users.tf`, `groups.tf`, `identifiers.tf`, `domains.tf`, `data_products.tf` | One resource per entry in `locals.tf` |
| `policies.tf`, `policies/` | Global policies, one YAML file each; `policy_episodes` in `locals.tf` sets the episode each starts in |
| `review_flows/` | The simple dynamic review flow data products start with |
| `data/` | SQL that loads the demo data |
| `tests/` | `terraform test` suite |
| `scripts/` | The episode scripts |
