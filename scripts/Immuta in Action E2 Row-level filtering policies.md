# Immuta in Action, Episode 2: Row-Level Filtering Policies

**The question:** Which rows do they see?\
**Platform:** Snowflake\
**Runtime:** \~5 minutes\
**Cast:** Alex (New York), Jordan (Tokyo), Casey (Compliance)

## Pre-production checklist

- [ ] Episode 1 state in place: Alex and Jordan both have access to `CARD_TRANSACTIONS`
- [ ] The `country` columns of `CARD_TRANSACTIONS` and `CUSTOMERS` tagged `Country`
- [ ] Attributes: Alex `Country = US`; Jordan `Country = JP`
- [ ] Casey is in groups `Compliance` and `Card Payments Analysts`, and has `Training = Data Privacy`, so she has table access
- [ ] No other row-level policy on the table
- [ ] Worksheets open as Alex, Jordan and Casey, each with the series query:

```sql
SELECT country, COUNT(*) AS txns, SUM(amount) AS total
FROM MERIDIAN.CARDS.CARD_TRANSACTIONS
GROUP BY country
ORDER BY txns DESC;
```

## Script

### Scene 1: Cold open (0:00 to 0:20)

**On screen:** Series title card.

**Voiceover:**

> "Welcome to Immuta in Action. Last episode, Alex and Jordan got access to Meridian Bank's card data. In this episode we're answering the next question: which rows should they see?"

### Scene 2: The problem (0:20 to 1:00)

**On screen:** Alex and Jordan run the same query side by side. Both see every country.

**Voiceover:**

> "Alex works in New York. Jordan works in Tokyo. Right now they both see every transaction in every country, and Meridian's regulators expect each office to see only its own customers.
>
> The usual fix is a view per country. One for the US, one for Japan, one for every market. Across hundreds of tables, that's thousands of views to build, maintain and explain to auditors."

### Scene 3: Where entitlements come from (1:00 to 1:30)

**On screen:** **People &gt; Users**, open Alex, highlight `Country = US`. Then Jordan, `Country = JP`.

**Voiceover:**

> "Immuta already knows where each person works. These attributes come from Meridian's identity provider or HR system, so the bank doesn't have to maintain them twice."

### Scene 4: Build the policy (1:30 to 2:40)

**On screen:** Log in as Priya.

1. **Policies &gt; Data Policies &gt; New data policy**
2. Name: `Country-based row access`
3. Action: **Only show rows** *where user possesses an attribute* `Country` *that matches the value in the column tagged* `Country`
4. Exception: **for everyone except** members of group `Compliance`
5. Where: **on data sources with columns tagged** `Country`
6. Activate.

**Callout on screen:** the full policy sentence.

**Voiceover:**

> "Here's the whole policy, in a sentence a regulator can read: only show rows where the user's Country attribute matches the Country column, for everyone except Compliance.
>
> Look at where it applies. Not one table, but every table with a column tagged Country. When the next card table lands in Snowflake and gets tagged, it's already covered."

### Scene 5: The payoff (2:40 to 3:30)

**On screen:** All three users re-run the query.

**On-screen table:**

| User | Attribute | Sees |
| --- | --- | --- |
| Alex | `Country = US` | US rows only |
| Jordan | `Country = JP` | JP rows only |
| Casey | Compliance exception | Every country |

**Voiceover:**

> "Same table, same query, three different answers. Alex sees the US. Jordan sees Japan. Casey in Compliance sees everything she needs to audit.
>
> Nobody switched roles or picked a special view. The filter is applied natively in Snowflake when they run the query."

### Scene 6: Access follows the person (3:30 to 4:15)

**On screen:** Add `JP` to Alex's `Country` attribute. Alex re-runs: US and JP rows. Remove `JP` afterwards (off camera).

**Voiceover:**

> "Say Alex picks up coverage for Japan for a quarter. One attribute change, and every governed table updates for her. When the assignment ends, the attribute comes off and so does the access."

### Scene 7: Recap and outro (4:15 to 4:50)

**On screen:** Recap card.

**Voiceover:**

> "So which rows do they see?
>
> - **One policy instead of thousands of views.**
> - **Driven by who people are**, using attributes from systems you already run.
> - **Readable by humans**, so compliance can review it without SQL.
>
> That's 'which rows' answered. In the next episode we go one level deeper: within the rows they can see, which values should be hidden?"

## Optional extension (for a longer cut)

Show the custom WHERE clause option, which keeps filtering dynamic while handling edge cases:

```sql
@attributeValuesContains('Country', @columnTagged('Country'))
OR @hasAttribute('Country', 'ALL')
```

**Voiceover:** "For edge cases, such as a global team that needs every market, you can drop into SQL and still keep the policy dynamic."

## Objection handling

| Objection | Response |
| --- | --- |
| "Snowflake has row access policies already." | "It does, and Immuta uses them. Immuta writes and maintains them for you from one policy, instead of hand-coding one per table." |
| "Our attributes are messy." | "Immuta can combine attributes from several sources, such as the IdP, HR systems and entitlement tables." |
| "What about performance?" | "Enforcement runs in Snowflake's own engine. No proxy sits in the query path." |

## Reset steps

1. Delete the `Country-based row access` policy.
2. Make sure Alex's `Country` attribute is back to `US` only.

To set up the next episode, run `make apply EPISODE=3`: Terraform recreates the row-level policy.

## Claims to verify before publishing

- Current wording of the row-level options in the data policy builder
- Custom WHERE clause function names in your release

## Sources

- [Author a Row-Level Policy (Immuta SaaS docs)](https://documentation.immuta.com/saas/govern/authoring-policies-in-secure/data-policies/how-to-guides/row-redaction-tutorial)
- [POV guide: Separating policy definition from role](https://github.com/immuta/documentation-site/blob/master/2024.1/quickstart-proof-of-value/scalability-and-evolvability/separating-policy-def-from-role.md)
