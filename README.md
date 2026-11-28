# Immuta Terraform Provider Example

Example Terraform configuration using the
[`terraform-provider-immuta`](https://github.com/stu-johnstone/terraform-provider-immuta)
provider.

The provider is currently private and this repository is intended as a simple,
working example rather than a production deployment.

## What this demonstrates

The example manages common Immuta resources:

- Domains
- Users
- Groups
- Group memberships
- User and group attributes
- Tags
- Identifiers (regex, column name regex and dictionary)
- Copying reference identifiers into a domain
- Classification frameworks (tag sensitivity and classification rules)
- A Snowflake connection, with Databricks, Redshift and Google BigQuery
  connections commented out in `connections.tf` to show how they are added
- An optional Entra ID identity connection (UAC), through which Immuta grants
  access by managing Entra group membership
- Data object settings and tags on the registered Vitalis Health data
- Dynamic domain assignment by tag
- Data and subscription policies, one YAML file each in `policies/`; the
  data policies are global, and no two subscription policies match the same
  table or Entra group securable (see Subscription policies below)
- Domain policies, owned by a domain's own governance team, in
  `policies/domains/<domain>/` (federated governance, see `DEMO.md`): a
  Hospitals reveal policy that unmasks diagnoses for Hospitals Care Managers
  in Hospitals data only, and a Health Insurance one that unmasks names and
  dates of birth for Health Insurance Claims Assessors (no members) in
  Health Insurance data only
- One dynamic review flow, `review_flows/vitalis-flow.json`, used for the
  access requests of every data product. Dynamic review flows must be
  enabled on the tenant

The users, groups, tags and policies implement the demo in `DEMO.md`, using
the Vitalis Health data (Health Insurance, Hospitals and Dental), loaded into
Snowflake (see `data/README.md`). Each business is its own domain and data
product.

- Every silver and gold table has one sensitivity level (`sensitivity` in
  `locals.tf`): Public (business figures and reference lists), Secure
  (customers and operations), Sensitive (health information) or Secret
  (free-text notes and controlled drugs). Users see the Public tables of their
  `BusinessUnit`, and its Secure tables with `Clearance` Secure. Sensitive and
  Secret tables are granted only through an approved request, and guardrail
  policies (`subscription-sensitive.yaml`, `subscription-secret.yaml`, type
  `prevent`) limit who a request can be granted for.
- **Cassandra** (Analytics group, every `BusinessUnit`, `Clearance` Secure
  and Sensitive, `Region` APAC) gets the Public and Secure tables of every business, only
  the APAC rows, with PII masked. Uncommenting her `PII Access`
  attribute in `locals.tf` plays Brian's approval of unmasked names and
  dates of birth.
- **Brian** (`Clearance` Secure and Sensitive) gets the Public and Secure tables of his
  `BusinessUnit`. Change it from `Health Insurance` to `Hospitals` in
  `locals.tf` and apply: his access changes, the policies do not.
- **Alice** (Executives group) gets the Public and Secure tables of every
  business, with PII masked.
- **Daniel** (no groups, permissions or attributes) gets no tables from any
  policy. He is for the on-behalf-of (OBO) request demo: anything he sees
  comes from an approved request.
- **Data Stewards** (an existing SSO user, added by email in `locals.tf`) are
  exempt from the region row filter and see every row. PII is still masked.
- Medicare numbers are hashed, and diagnoses and numbers in clinical notes
  are hidden except from the Clinicians group
  (`policies/data-mask-health.yaml`).

Load the Vitalis data into Snowflake before applying: its schemas and gold
tables are looked up in the connection to tag them. `sql/` has a script per
person to show the policies working.

The repository also has Harbourstone Financial Group data
(`data/harbourstone_financial`). Both companies' operational data is written
for Databricks, Snowflake, Redshift and BigQuery, with HR data on Redshift and
marketing data on BigQuery, to try the commented-out connections with.

The configuration is deliberately data-driven. Example domains, users, groups,
tags, identifiers and frameworks are defined in `locals.tf`, and connections in
`connections.tf`; each user and group lists its own attributes, and
each group lists its members by user key. Resources use `for_each`, so adding an
example means adding an entry to `locals.tf` rather than a new resource.

## Entra test users

To play the demo with identities from Microsoft Entra ID, create these test
users and groups in Entra by hand. Terraform does not manage them. They mirror
Cassandra, Brian and Alice. They have different names, user IDs and group names
so that they stay separate from the Terraform-managed users and groups in
`locals.tf`. Everything uses the `DEMO` prefix so that nobody mistakes them for
real Immuta users.

| Entra user (display name, UPN) | Plays | Groups | Attributes |
|---|---|---|---|
| `[DEMO] Diana Shaw`, `demo-diana.shaw@<tenant domain>` | Cassandra (analyst) | `DEMO-Immuta-Analytics`, `DEMO-Immuta-Users` | `BusinessUnit` Dental, Health Insurance and Hospitals, `Clearance` Secure and Sensitive, `Region` APAC. Add `PII Access` "Names and Dates of Birth" when her request is approved |
| `[DEMO] Ethan Brooks`, `demo-ethan.brooks@<tenant domain>` | Brian (manager) | `DEMO-Immuta-Users` | `BusinessUnit` Health Insurance (change to Hospitals during the demo), `Clearance` Secure and Sensitive, `Region` APAC |
| `[DEMO] Fiona Grant`, `demo-fiona.grant@<tenant domain>` | Alice (CEO) | `DEMO-Immuta-Executives`, `DEMO-Immuta-Users` | `Clearance` Sensitive, `Region` APAC, EMEA and AMER |

- Set Ethan as Diana's manager. In the story, he approves her request.
- Assign only `DEMO-Immuta-Users` to the Immuta enterprise application. Then
  provisioning and sign-in reach only the test users.
- Attribute names must match the policies exactly: `Region`, `BusinessUnit`,
  `Clearance`,
  `PII Access`. `Region` takes more than one value for Fiona. How the
  attributes reach Immuta depends on how the Entra integration is configured.
- The subscription policies match the groups `Analytics` and `Executives` by
  name. They do not match `DEMO-Immuta-Analytics` or `DEMO-Immuta-Executives`
  until those group names are added to the subscription policies in
  `policies/` that list `Analytics` or `Executives`. Attribute-based
  policies (region, business unit, PII access) apply to the Entra users as
  they are.

## Environments

Terraform workspaces represent environments.

`non-prod` is the default and is the only environment required for this example.
Each environment's configuration, including the Immuta host (`immuta_host`),
comes from `environments/<environment>.tfvars` (see Credentials below).

For example:

    make plan

or explicitly:

    ENVIRONMENT=non-prod make plan

## Credentials

The Immuta API key is supplied through:

    export IMMUTA_API_KEY="..."

Data products use the Request app (formerly Marketplace) API, which takes an
Immuta personal access token and the regional URL set as `request_app_url`:

    export IMMUTA_REQUEST_APP_TOKEN="..."

The secrets in this README can instead go in a `.env` file in the repository
root, which is gitignored, as shell lines like those above. `make plan`,
`apply` and `destroy` source it.

Non-secret settings you do not want to commit, such as the Immuta host, the
Snowflake host, user, warehouse and role, and the email of the user who owns
connection data objects, go in a per-environment variables file,
`environments/<environment>.tfvars`. These files are gitignored, and the
Makefile passes the one matching `ENVIRONMENT` with `-var-file`:

    cp environments/non-prod.tfvars.example environments/non-prod.tfvars

Set `snowflake_database` there if the Vitalis data is not in the
`OPERATIONAL` database.

Before applying, create the Immuta user in Snowflake with the connection's
setup script (a user with a key pair, a role and a warehouse), and create the
key pair as described below.

### Entra ID identity connection (UAC)

Set `uac_entra` in `environments/<environment>.tfvars` to manage an Entra ID
connection, and the app registration's client secret in the environment:

    export TF_VAR_uac_entra_client_secret="..."

Immuta crawls the groups whose display name starts with `group_prefix`
(`IMMUTA_` by default; `""` crawls every group in the tenant) and grants
access by adding and removing users in them. The app registration needs the
Microsoft Graph application permissions to read groups and manage their
members. Leave `uac_entra` unset to manage no Entra connection.

### Entra groups (UAC)

`entra_groups.tf` creates the `entra_groups` Custom connection with one
securable per Entra group in `local.entra_groups`, named
`Entra Group <name>`, and binds each group to its securable. When a user is
granted a securable, Immuta adds them to the Entra group, and removes them
when access is revoked. The groups must exist and start with `group_prefix`;
the lookup waits up to 10 minutes for the Entra connection to crawl them. A
group can be bound to only one securable. Managed only when `uac_entra` is
set. Securables cannot be added to data products. The Analytics securable
stands in for platform access: it is tagged `Sensitivity.Public` and with
every business unit, so `subscription-public.yaml` grants it to everyone.

### Subscription policies

No two subscription policies match the same table or securable, so Immuta
never merges policies on one object. Users see only their own business; only
Executives see every business:

| Policy (`policies/`) | Matches | Who (any of) |
|---|---|---|
| `subscription-public.yaml` | Tagged `Sensitivity.Public`, including the platform access securable (Entra Group Analytics), which is tagged Public in every business unit | Executives, or `BusinessUnit` matching the `Business Unit` tag |
| `subscription-secure.yaml` | Tagged `Sensitivity.Secure` | Executives, or `BusinessUnit` matching the table's `Business Unit` tag and `Clearance` Secure |
| `subscription-sensitive.yaml` | Tagged `Sensitivity.Sensitive` | Guardrail: grants nothing; an approved request can grant only users with `Clearance` Sensitive |
| `subscription-secret.yaml` | Tagged `Sensitivity.Secret` | Guardrail: grants nothing; an approved request can grant only users with `Clearance` Secret |

Each table gets one `Sensitivity.*` tag (`sensitivity` in `locals.tf`). The
Sensitive and Secret policies are guardrails (subscription type `prevent`):
they grant nothing, and prevent a data product request being granted for
anyone without the `Clearance`. Immuta requires a guardrail's entitlements to
use operator `all` with no advanced rule, so they cannot filter by business
unit: data products are per domain instead. Bronze tables are not
tagged and match no subscription policy. Masking still
applies after a request is approved; unmasking is a separate masking
exception request. Keep this rule when adding a policy: give it a tag no
other subscription policy matches.

### Other platforms

The Databricks, Redshift and BigQuery connections in `connections.tf` are
commented out. To try one, uncomment its variables, its entry in
`local.connections` and its secret in `local.connection_secrets`, and set its
settings in `environments/<environment>.tfvars` (commented out in the
example). Secrets come from `TF_VAR_` environment variables or key files:

    export TF_VAR_databricks_token="..."   # Databricks personal access token
    export TF_VAR_redshift_password="..."  # Redshift user's password

On Redshift, unlike Snowflake and Databricks, the schemas must exist before
the connection is created: load the HR data (database `hr`, one schema per
company; see `data/README.md`) first.

#### BigQuery service account

The BigQuery connection is in public preview and must be enabled for the
tenant. Immuta signs in with a Google Cloud service account's JSON key,
which Terraform reads from a file outside the repository
(`bigquery.service_account_key_file`, default
`~/.config/gcloud/immuta-bigquery-key.json`).

Before applying, follow Immuta's
[Register a Google BigQuery Connection](https://documentation.immuta.com/saas/configuration/integrations/google-bigquery/google-bigquery-viewless-integration/register-a-google-bigquery-connection)
requirements: enable the APIs it lists, create the custom role and the
service account, grant the role, and create the JSON key. The key identifies
the service account. Set `immuta_role` if the role's ID is not
`ImmutaGovernanceRole`, and `immuta_dataset` (default `immuta_metadata`) to
give each environment sharing the project its own dataset.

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
    make plan
    make apply

`apply` and `destroy` ask for confirmation. Set `AUTO_APPROVE=true` to skip
it, for example `AUTO_APPROVE=true make apply`.

No Terraform backend is configured; state is stored locally for simplicity.

## Project Structure

    .
    ├── Makefile
    ├── README.md
    ├── versions.tf     # Terraform and provider versions
    ├── provider.tf     # Provider configuration and the Immuta host variable
    ├── locals.tf       # Example data
    ├── domains.tf      # Domains, their tag assignment and copied identifiers
    ├── identifiers.tf  # Tags and identifiers
    ├── frameworks.tf   # Classification frameworks
    ├── connections.tf  # Data platform connections and their variables
    ├── data_objects.tf # Settings and tags on the Vitalis data objects
    ├── policies.tf     # Global policies, one per file in policies/
    ├── policies/       # Global policies in the Immuta V2 policy format (YAML)
    │   └── domains/    # Domain policies, one directory per domain
    ├── environments/   # <environment>.tfvars settings (gitignored) and templates
    ├── users.tf        # Users and user attributes
    ├── groups.tf       # Groups, group attributes and memberships
    ├── outputs.tf      # Outputs
    ├── sql/            # Snowflake queries to run as each person in DEMO.md
    └── data/           # Demo data and its generator
