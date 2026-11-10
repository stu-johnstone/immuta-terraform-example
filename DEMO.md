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

