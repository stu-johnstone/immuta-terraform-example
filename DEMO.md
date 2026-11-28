# Immuta Govern Demo

## Story

- **Cassandra:** new analytics employee, access by request and policy.
- **Brian:** manager whose access changes when his Entra attributes change.
- **Alice:** CEO who uses AI to get governed business insights.

## Cassandra: baseline access

- Cassandra submits an access request through ServiceNow (simulated).
- Her Entra attributes establish her team and region.
- Immuta grants baseline access to her region.
- PII is masked by default.
- She cannot access data outside her region.

> “Cassandra gets productive quickly, but her access is still limited by region and data sensitivity.”

## Brian: changing business area

- Brian starts in Health Insurance and can see Health Insurance data.
- His business-unit tag changes to Hospitals.
- No Immuta policy changes are needed.
- His access automatically changes to reflect Hospitals.

> “The policy did not change. Brian’s attributes changed, so the access decision changed.”

## Cassandra: requesting unmasked PII

- Cassandra needs to reconcile duplicate patient and member records.
- She requests access to unmasked names and dates of birth.
- Brian reviews the business reason and approves the exception.
- Cassandra receives the specific access she needs, not broad privileged access.

## Alice: AI-driven access

- Alice asks: “What is driving the increase in hospital admissions?”
- She has executive entitlement to business insights, but no standing raw-data role.
- An AI agent acts on her behalf with temporary, task-specific access.
- PII remains governed and unnecessary sensitive data is not exposed.
- The audit trail shows Alice, the agent, the data accessed, and the policy applied.

> “The agent is not using Alice’s unrestricted credentials. It is acting on her behalf with governed access for this task.”


## Federated governance: central team and domain teams

- **Alice** plays the central data governance team (`GOVERNANCE`): she sees
  and edits every domain, policy, data product and request form.
- **Brian** plays the Hospitals data governance team: he manages only the
  Hospitals domain, and builds its own data products, request forms and
  policies there.
- The central team sets the guardrails every domain inherits: masking, row
  filters, sensitivity tiers and Clearance guardrails (`policies/*.yaml`).
- Domain teams add to them for their own data only
  (`policies/domains/<domain>/`). Hospitals and Health Insurance each have
  one; only the Hospitals policy is part of the demo.

> "The central team sets the guardrails once. Each business moves at its own
> speed inside them."

### Setup (not in Terraform)

The provider cannot manage domain permissions yet. In Immuta, on the
**Hospitals** domain, give Brian:

- **Manage Policies**: author policies scoped to Hospitals.
- **Manage Data Products**: create Hospitals data products and review their
  requests (the review flow already routes requests to this permission).

### New tables join their domain automatically

- Tags on a schema are inherited by its tables, and domains assign data
  sources by tag. A new table in `HOSPITALS` gets `Business Unit.Hospitals`
  and joins the Hospitals domain with no Terraform change.
- It is governed straight away: the central masking and row policies match it
  by column tags, once identification has tagged its columns.
- It has no `Sensitivity` tag, so no subscription policy grants it: nobody
  can query it until it is classified (given a `Sensitivity` tag). Secure by
  default.
- A table in a schema with no business unit tag joins no domain, so only the
  central team sees it.

### Brian builds his own data product

- Brian creates a request form and a data product in the Hospitals domain.
  He cannot change the other domains.
- Alice can see and edit Brian's data product.
- Keep Brian's data products out of `local.data_products`: Terraform would
  put back anything he changes on the ones it manages.

### Brian's reveal policy

- The central policy hides diagnoses for everyone except Clinicians.
- Brian's care managers need diagnoses for Hospitals patients only.
- Brian adds a **reveal policy** in his domain
  (`policies/domains/hospitals/data-reveal-diagnosis.yaml`): diagnoses are
  shown to Hospitals Care Managers, in Hospitals data only.
- He does not edit, or need to own, the central masking policy. The same
  columns in Dental and Health Insurance stay hidden.
- Alice can see and edit the reveal policy in the policy list.

> "Brian can open up his own data for his own people. He cannot weaken
> anyone else's."
