# Immuta in Action, Episode 4: The Request App with Dynamic Review Flows

**The question:** What if policy doesn't grant access?\
**Platform:** Snowflake\
**Runtime:** \~6 minutes\
**Cast:** Marcus (domain steward), Sam (fraud data scientist), Riley (intern), Alex (analyst)

## Pre-production checklist

- [ ] Snowflake connected to Immuta
- [ ] `MERIDIAN.FRAUD.FRAUD_SIGNALS` and `MERIDIAN.FRAUD.CHARGEBACKS` registered, in the Card Payments domain, tagged `Sensitivity.Confidential`
- [ ] **Fraud Signals** data product published in the Card Payments domain, with its starting review flow (requests of 5 days or less approved, the rest to human review), which Scene 3 replaces
- [ ] Marcus has `Manage Data Products` on the Card Payments domain
- [ ] Groups: Sam in `fraud-analysts`, Riley in `Interns`, Alex in `Card Payments Analysts`
- [ ] Sam and Alex have `Training = Data Privacy` (so the E1 guardrail doesn't block them)
- [ ] Nobody has access to the fraud tables yet
- [ ] A request form with one multiple-choice question, **"What will you use this data for?"** Options: `Fraud detection`, `Marketing analytics`, `Other`
- [ ] Snowflake worksheet open as Sam with:

```sql
SELECT signal_type, COUNT(*) AS signals
FROM MERIDIAN.FRAUD.FRAUD_SIGNALS
GROUP BY signal_type
ORDER BY signals DESC;
```

## The review flow you'll build

```text
Request initialized
  -> Request form: "What will you use this data for?"
  -> Decision 1: @consumer.groups contains "Interns"
       Yes -> Automatically deny ("Interns may not access confidential fraud data")
       No  -> Decision 2: @consumer.groups contains "fraud-analysts"
                Yes -> Decision 3: purpose == "Fraud detection"
                         Yes -> Automatically approve, expires after 30 days
                         No  -> Human review (Card Payments domain stewards)
                No  -> Review assist, falling back to human review (Card Payments domain stewards)
```

## Script

### Scene 1: Cold open (0:00 to 0:20)

**On screen:** Series title card.

**Voiceover:**

> "Welcome to Immuta in Action. So far, policy has decided everything automatically. But not every access need fits a policy. In this episode we're answering the question: what happens when policy doesn't grant access?"

### Scene 2: The problem (0:20 to 1:00)

**On screen:** Sam runs the query in Snowflake. It fails: the table does not exist or is not authorized.

**Voiceover:**

> "Meet Sam, a fraud data scientist. There's a spike in chargebacks and Sam needs the fraud signals data, today. It's confidential, so no birthright policy covers it.
>
> At most banks, this is where the ticket goes into a queue, someone emails a data owner, and the owner approves it in a hurry without much context. Slow for Sam, risky for the bank."

### Scene 3: Build the review flow (1:00 to 2:40)

**On screen:** Log in as **Marcus**. Lower third: "Marcus Lee, Card Payments Domain Steward."

1. Open the **Fraud Signals** data product and its review flow.
2. Attach the request form.
3. Add **Decision 1** (Interns), outcome **Automatically deny** with justification.
4. Add **Decision 2** (`fraud-analysts`) and **Decision 3** (purpose = `Fraud detection`), outcome **Automatically approve** with a justification and a **30-day** duration.
5. Route the remaining branches to **Human review** and **Review assist**, with Card Payments domain stewards as reviewers.
6. Save.

**Callout on screen:** zoom in on the finished decision tree.

**Voiceover:**

> "Marcus owns this data product, so he decides how requests for it get handled. Instead of reviewing every request himself, he writes down the decisions he'd make anyway.
>
> Interns never get confidential fraud data, so those requests are denied instantly. Fraud analysts asking for fraud detection are exactly who this data is for, so they're approved automatically, for thirty days. Everything else goes to a human, with review assist making a first pass based on how similar requests were handled before.
>
> This is Marcus's judgment, written once and applied every time."

### Scene 4: Three requests, three outcomes (2:40 to 4:20)

**On screen, request 1:** Log in to the **Request app** as **Sam**. Find Fraud Signals, click **Request access**, choose `Fraud detection`, submit. The request is approved instantly. Switch to Snowflake and re-run the query. Results appear.

**Voiceover:**

> "Sam finds the data product in the Request app, says it's for fraud detection, and submits. Approved in seconds, for thirty days. Sam switches to Snowflake, re-runs the query, and it works. Immuta set up the access natively in Snowflake. Nobody created a role or ran a grant by hand."

**On screen, request 2:** As **Riley**, submit a request. It's denied instantly with Marcus's justification.

**Voiceover:**

> "Riley, a summer intern, asks for the same data. Denied instantly, with a clear reason. Marcus never had to see it."

**On screen, request 3:** As **Alex**, submit a request with purpose `Marketing analytics`. Switch to Marcus: the request is waiting, with Alex's groups, attributes and answer shown. Marcus approves it with an expiry date.

**Voiceover:**

> "Alex wants the data for marketing analytics. That isn't an automatic yes, so it goes to Marcus, with the context he needs to decide: who Alex is, what she said, and what's been decided before. He approves it for a limited time."

### Scene 5: The audit trail (4:20 to 5:00)

**On screen:** Show the request history for the data product: three requests, three outcomes, each with the path through the flow and its justification.

**Voiceover:**

> "Every decision is recorded: who asked, what they said, which branch they took and why. When auditors ask how Sam got access to confidential fraud data, the answer is one click away."

### Scene 6: Recap and outro (5:00 to 5:45)

**On screen:** Recap card.

**Voiceover:**

> "So what happens when policy doesn't grant access?
>
> - **Request it in one place**, with a form that captures why.
> - **Dynamic review flows** auto-approve, auto-deny or route to the right reviewer, based on who's asking and why.
> - **Access is provisioned natively** in Snowflake, and can expire on its own.
>
> That's the exception path answered. In the next episode: everything so far has been tables. What about dashboards, apps and everything else?"

## Optional extensions (for a longer cut)

- **Masking exceptions:** Alex requests unmasked access to the `email` column from Episode 3. Note that review assist doesn't apply to masking exception requests.
- **Requests from AI agents:** show a request made on Sam's behalf by an AI assistant, routed through the same flow.

## Objection handling

| Objection | Response |
| --- | --- |
| "We already use ServiceNow for access requests." | "Keep the front door if you like. The value is the decision logic and native provisioning behind it, so approvals become grants without anyone running SQL." |
| "If Sam leaves the fraud team, does access go away?" | "Review flows decide based on entitlements at request time. For access that must track entitlements continuously, use subscription policies (Episode 1) and keep requests for exceptions. Time-limited approvals also cap the exposure." |
| "Can AI really approve access?" | "Only where you put review assist in the flow, and you choose what it falls back to. Hard rules like the intern denial never reach it." |

## Reset steps

1. Revoke Sam's and Alex's access to the data product.
2. Reset the review flow on Fraud Signals to its starting flow. Terraform does not overwrite the flow once it exists, so replace it: `terraform apply -replace='immuta_data_product_review_flow.data_access["fraud_signals"]'`

## Claims to verify before publishing

- Current Request app navigation and button labels
- Exact syntax for referencing a request form answer in a decision (it uses the question's ID)
- Whether decisions can combine conditions in one expression, or need chaining as shown
- Review assist availability on your tenant

## Sources

- [Review Flows reference guide (Immuta SaaS docs)](https://documentation.immuta.com/saas/request/review-access-requests/reference-guides/review-flows)
