# Immuta in Action, Episode 1: Policy-Based Access in Snowflake with Domains, Guardrails and Birthright Policies

**The question:** Who gets in?\
**Platform:** Snowflake\
**Runtime:** \~6 minutes\
**Cast:** Priya (central governance), Marcus (domain steward), Alex and Jordan (analysts)

## Pre-production checklist

- [ ] Snowflake tables registered in Immuta: `MERIDIAN.CARDS.CARD_TRANSACTIONS`, `MERIDIAN.CARDS.CUSTOMERS`, `MERIDIAN.HR.EMPLOYEES`
- [ ] Table tags `Domain.Card Payments` and `Access.Birthright` on the two card tables
- [ ] Table tag `Sensitivity.Confidential` on `CARD_TRANSACTIONS`
- [ ] Alex and Jordan are both in group `Card Payments Analysts`
- [ ] Alex has `Training = Data Privacy`; Jordan does **not**
- [ ] Marcus has no global `GOVERNANCE` permission
- [ ] No subscription policies on the card tables yet, and no direct Snowflake grants for Alex or Jordan
- [ ] Snowflake worksheets open as Alex and as Jordan, each with this query ready:

```sql
SELECT country, COUNT(*) AS txns, SUM(amount) AS total
FROM MERIDIAN.CARDS.CARD_TRANSACTIONS
GROUP BY country
ORDER BY txns DESC;
```

## Script

### Scene 1: Cold open (0:00 to 0:25)

**On screen:** Series title card, then the Snowflake worksheet as Alex.

**Voiceover:**

> "Welcome to Immuta in Action. In this series we follow the data team at Meridian Bank as they replace access tickets with policy. In this first episode we're answering one question: who gets in?"

### Scene 2: The problem (0:25 to 1:05)

**On screen:** Alex runs the query. Snowflake returns "Object does not exist or not authorized."

**Voiceover:**

> "Meet Alex, a Card Payments analyst. It's her first week and she can't see the data she was hired to analyse. Today that means a ticket, a role request, and a wait.
>
> Meridian has two bad options. Route every request through a central team, which becomes a bottleneck. Or hand access control to each business team, and hope they all follow the bank's rules. Let's look at a third option."

### Scene 3: Create a domain (1:05 to 1:50)

**On screen:** Log in as **Priya**. Lower third: "Priya Shah, Head of Data Governance."

1. Go to **Domains** and create a domain named `Card Payments`.
2. Choose **dynamic** assignment and select the table tag `Domain.Card Payments`.
3. Show the card tables appear in the domain. Point out that `HR.EMPLOYEES` does not.
4. Grant Marcus the `Manage Policies` permission on the Card Payments domain.

**Voiceover:**

> "Priya runs central governance. She creates a Card Payments domain. Rather than picking tables by hand, she says: any table tagged Card Payments belongs here. When a new card table is onboarded and tagged tomorrow, it joins the domain automatically.
>
> Then she hands the keys to Marcus, the domain steward. Marcus can write policies for Card Payments data, and only Card Payments data."

### Scene 4: The guardrail (1:50 to 2:50)

**On screen:** Still as Priya.

1. **Policies &gt; Subscription Policies &gt; Add Subscription Policy**
2. Name: `Confidential data requires privacy training`
3. Policy type: **Guardrail**: *Prevent users from gaining access unless user possesses attribute* `Training` = `Data Privacy`
4. Where: **on data sources tagged** `Sensitivity.Confidential`
5. Activate.

**Callout on screen:** "Guardrails don't grant access. They set the minimum bar."

**Voiceover:**

> "Before Marcus writes anything, Priya sets a guardrail. This policy doesn't give anyone access. It says that nobody, no matter who approves them, gets into confidential data without privacy training.
>
> That's the deal with delegation. Marcus is free to decide who gets access in his domain, but he can never go below this floor. Grant policies add up with OR. Guardrails stack with AND. And the guardrail always wins."

### Scene 5: The birthright policy (2:50 to 3:45)

**On screen:** Switch to **Marcus**. Lower third: "Marcus Lee, Card Payments Domain Steward."

1. **Policies &gt; Subscription Policies &gt; Add Subscription Policy**
2. Name: `Card Payments analysts: birthright access`
3. Policy type: **Grant**: *Allow users to subscribe when user is a member of group* `Card Payments Analysts`
4. Show the "where" options: Marcus can only scope this to the Card Payments domain.
5. Where: data sources in the Card Payments domain **and** tagged `Access.Birthright`.
6. Activate.

**Voiceover:**

> "Now Marcus writes the access rule for his team. Anyone in the Card Payments Analysts group gets read access to the team's everyday tables, the ones tagged for birthright access. That's a birthright policy: you get access because of who you are, not because you filed a ticket. Anything else that joins the domain later still needs a request.
>
> Notice what Marcus can't do. He can't point this policy at HR data or anything outside his domain. Delegation, with boundaries."

### Scene 6: The payoff (3:45 to 4:40)

**On screen:**

1. Alex re-runs the query. Results appear.
2. Switch to Jordan's worksheet. Lower third: "Jordan Kim, Analyst, Tokyo." Jordan runs the same query. Access is still denied.
3. Show the data source's member list in Immuta: Alex has access; Jordan is shown as prevented by the guardrail.

**On-screen table:**

| User | In Card Payments Analysts? | Privacy training? | Access |
| --- | --- | --- | --- |
| Alex | Yes | Yes | Granted |
| Jordan | Yes | No | Blocked by guardrail |

**Voiceover:**

> "Alex re-runs her query, and there's her data. No ticket, no role request. Immuta granted access natively in Snowflake.
>
> Jordan joined the same team the same week. Same group, same policy. But Jordan hasn't finished privacy training, so the guardrail holds. Marcus's policy said yes; the bank's rule said not yet."

### Scene 7: Access that follows the person (4:40 to 5:30)

**On screen:**

1. Add `Training = Data Privacy` to Jordan. (Voiceover explains this would normally sync from the learning system.)
2. Jordan re-runs the query. Results appear.
3. Remove Alex from `Card Payments Analysts`. Alex re-runs. Access is gone.
4. Add Alex back (off camera) for later episodes.

**Voiceover:**

> "On Thursday, Jordan finishes the course. The learning system updates the attribute, and Jordan's in. Nobody touched a policy.
>
> It works the other way too. If Alex moves teams, she drops out of the group and her access goes with her. Birthright access is granted automatically, and it's revoked automatically."

### Scene 8: Recap and outro (5:30 to 6:00)

**On screen:** Recap card with three bullets.

**Voiceover:**

> "So who gets in at Meridian Bank?
>
> - **Domains** let the people closest to the data manage it.
> - **Guardrails** set rules nobody can go below.
> - **Birthright policies** grant access automatically, and take it away automatically.
>
> That's 'who gets in' answered. In the next episode: now that Alex and Jordan are in, which rows should they see?"

## Objection handling

| Objection | Response |
| --- | --- |
| "We already manage this with Snowflake roles." | "Immuta still uses Snowflake's own grants underneath. The difference is that one policy replaces the roles you'd build per team, per table." |
| "Delegating to domains sounds risky." | "That's what guardrails are for. Domain stewards can only add access inside the central team's boundaries, never remove those boundaries." |
| "What if two grant policies overlap?" | "Attribute-based grant policies merge with OR, and guardrails merge with AND. You get access by meeting all the guardrails and at least one grant." |

## Reset steps

1. Remove `Training = Data Privacy` from Jordan.
2. Delete both subscription policies.
3. Delete the Card Payments domain (it must have no data sources assigned before it can be deleted).
4. Make sure Alex is back in `Card Payments Analysts`.

To set up the next episode, run `make apply EPISODE=2`: Terraform recreates the domain, both policies and Jordan's training.

## Claims to verify before publishing

- Current UI labels for the guardrail and grant options in the subscription policy builder
- How the "access prevented" status shows on the data source members page in your release
- Where domain permissions are assigned in the current UI

## Sources

- [Domains (Immuta SaaS docs)](https://documentation.immuta.com/saas/configuration/domains)
- [Subscription Policies Reference Guide (Immuta SaaS docs)](https://documentation.immuta.com/saas/govern/authoring-policies-in-secure/section-contents/reference-guides/subscription-policies)
- [Guardrail Subscription Policies Notes (internal)](https://drive.google.com/file/d/1CBNBJPPldHij58BZk9rGJe6RKUGwxR6xVZbzqH2d_hg/view)
