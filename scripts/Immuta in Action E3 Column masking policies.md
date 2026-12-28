# Immuta in Action, Episode 3: Column Masking Policies

**The question:** Which values do they see?\
**Platform:** Snowflake\
**Runtime:** \~5 minutes\
**Cast:** Priya (central governance), Alex (analyst), Casey (Compliance)

## Pre-production checklist

- [ ] Episodes 1 and 2 policies in place (Alex has access and sees US rows only)
- [ ] Column tags: `customer_name` = `PII.Name`, `email` = `PII.Email`, `card_number` = `PII.Card Number`
- [ ] Card numbers stored as 16 digits with no spaces or dashes (the regex below depends on it)
- [ ] Casey in group `Compliance`
- [ ] Worksheets open as Alex and Casey with these queries:

```sql
-- Query A: what the data looks like
SELECT txn_id, customer_name, email, card_number, merchant, amount, txn_date
FROM MERIDIAN.CARDS.CARD_TRANSACTIONS
LIMIT 10;

-- Query B: is masked data still useful? (Alex only sees US rows, from E2)
SELECT country,
       COUNT(DISTINCT email) AS unique_customers,
       COUNT(*) AS txns
FROM MERIDIAN.CARDS.CARD_TRANSACTIONS
GROUP BY country
ORDER BY country;
```

## Script

### Scene 1: Cold open (0:00 to 0:20)

**On screen:** Series title card.

**Voiceover:**

> "Welcome to Immuta in Action. So far, Alex has the right access and sees the right rows. In this episode we're answering the next question: within those rows, which values should she see?"

### Scene 2: The problem (0:20 to 0:55)

**On screen:** Alex runs Query A. Full names, emails and card numbers are all visible.

**Voiceover:**

> "Alex analyses spending patterns. She needs merchants, amounts and dates. She doesn't need customers' names, email addresses or full card numbers, but right now she can see all of them.
>
> Block the whole column and her analysis breaks. Copy the table without the sensitive columns and you've got two datasets to keep in sync. Masking gives you a third option."

### Scene 3: Build the masking policy (0:55 to 2:30)

**On screen:** Log in as Priya.

1. **Policies &gt; Data Policies &gt; New data policy**
2. Name: `Mask customer PII`
3. Rule 1: **Mask** columns tagged `PII.Name` and `PII.Email` **using hashing**, for everyone except members of group `Compliance`
4. Rule 2: **Mask** columns tagged `PII.Card Number` **using a regex**: pattern `^\d{12}`, replacement `XXXXXXXXXXXX`, for everyone except members of group `Compliance`
5. Where: **on data sources with columns tagged** `PII.Name`, `PII.Email` or `PII.Card Number`
6. Activate.

**Voiceover:**

> "Priya writes one policy with two rules.
>
> Names and emails are hashed. A hash is consistent: the same email always becomes the same value. So Alex can't see who the customer is, but she can still count customers and follow their behaviour across transactions.
>
> Card numbers get a regular expression that hides the first twelve digits and keeps the last four. That's enough for support and reconciliation, and nothing more.
>
> And like every policy in this series, it isn't attached to a table. It's attached to the tags. Any column, in any table, tagged as a name, an email or a card number is covered."

### Scene 4: The payoff (2:30 to 3:30)

**On screen:**

1. Alex runs Query A. Names and emails are hashes; card numbers read `XXXXXXXXXXXX1234`. Merchant, amount and date are untouched.
2. Casey runs Query A. Everything is in the clear.
3. Alex and Casey both run Query B. Alex gets the US row only, Casey every country. **The US counts match.**

**Voiceover:**

> "Alex re-runs her query. Names and emails are hashed, card numbers show only the last four digits, and everything she actually needs is untouched.
>
> Casey in Compliance runs the same query and sees the real values, because investigating customers is her job.
>
> Here's the important part. Ask both of them how many unique US customers there are, and they get the same answer, even though Alex only ever sees hashes. The data is protected, and it's still useful."

### Scene 5: Policies stack (3:30 to 4:10)

**On screen:** Open the `CARD_TRANSACTIONS` data source and its **Policies** tab. Show the subscription policies (E1), the row-level policy (E2) and the masking policy (E3) together.

**Voiceover:**

> "Step back and look at this one table. Episode one decided who gets in. Episode two decided which rows. This episode decided which values. Three policies, written by different people, applied together on every query, and all visible in one place."

### Scene 6: Recap and outro (4:10 to 4:50)

**On screen:** Recap card.

**Voiceover:**

> "So which values do they see?
>
> - **Mask the value, not the column**, so analysis keeps working.
> - **Choose the technique for the job:** hashing, regex, null, constants or rounding.
> - **Tag-driven**, so new sensitive columns are covered the moment they're tagged.
>
> That's 'which values' answered. But what if Alex genuinely needs something a policy doesn't give her? In the next episode, we move to the Request app."

## Optional extensions (for a longer cut)

- **Rounding:** round `txn_date` to the month for everyone except `Compliance`, to show precision reduction instead of hiding.
- **Conditional masking:** mask a column only when another column meets a condition, for example only for rows where the country tagged column equals `US`.
- **Unmasking requests:** tease that Alex can request a masking exception through the Request app (covered in E4).

## Objection handling

| Objection | Response |
| --- | --- |
| "Can analysts join on hashed columns?" | "Hashes are consistent within a data source, but deliberately differ across sources to prevent linkage attacks. Masked joins can be enabled inside a project when there's a legitimate need." |
| "Snowflake has masking policies." | "Immuta generates and manages Snowflake's native masking for you, from one tag-based policy, instead of you writing one per column." |
| "What if someone needs the raw value?" | "Exceptions are part of the policy. One-off needs go through a request and approval, which is our next episode." |

## Reset steps

1. Delete the `Mask customer PII` policy.

To set up the next episode, run `make apply EPISODE=4`: Terraform recreates the masking policy and adds the fraud tables and the Fraud Signals data product.

## Claims to verify before publishing

- Regex support and syntax on your Snowflake integration (the pattern above avoids lookaheads on purpose)
- Current list of masking techniques in your release (format-preserving masking is deprecated, so don't show it)

## Sources

- [Data Policies Reference Guide (Immuta docs)](https://github.com/immuta/documentation-site/blob/master/2024.3/secure-your-data/authoring-policies-in-secure/data-policies/reference-guides/data-policies.md)
- [V2 API policy examples, including conditional masking (Immuta docs)](https://github.com/immuta/documentation-site/blob/master/SaaS/developer-guides/api-intro/immuta-v2-api/policies.md)
