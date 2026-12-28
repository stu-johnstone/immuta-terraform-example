# Demo data

Meridian Bank's demo data, as one SQL script you run in Snowflake before the
first `terraform apply`: `snowflake/meridian.sql`. Run it top to bottom in a
worksheet, as a role that can create databases, with a warehouse selected.

It creates database `MERIDIAN`:

| Table | Rows | Used in |
|---|---|---|
| `CARDS.CARD_TRANSACTIONS` | 6,000 | E1 to E3, E6 |
| `CARDS.CUSTOMERS` | 400 | E1 to E3 |
| `FRAUD.FRAUD_SIGNALS` | 500 | E4, E6 |
| `FRAUD.CHARGEBACKS` | 200 | E4 |
| `HR.EMPLOYEES` | 40 | E1 (stays out of the domain) |
| `REF.MERCHANT_CATEGORIES` | 10 | E6 (Agents only) |

The names are fixed, because the demo scripts' queries use them.

The script can be run again: every table is replaced. Values come from hash
functions, so every run produces the same rows; only dates move, relative to
today, so "last month" (E6) always has data.

Column names matter to the policies. Terraform's identifiers tag
`customer_name` (`PII.Name`), `email` (`PII.Email`), `card_number`
(`PII.Card Number`) and `country` (`Country`). Card numbers are 16 digits
with no spaces, which the E3 masking regex `^\d{12}` relies on. The fraud
tables use `merchant_country`, so the E2 country row filter does not apply to
them.

The card and fraud tables share the same merchants, so the E6 agent can match
the top Tokyo merchants with fraud signals.
