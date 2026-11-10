# Demo SQL

Short Snowflake SQL scripts that show the `DEMO.md` policies working on the
Vitalis Health data. Run each one as the persona in its name, in a Snowflake
worksheet or DBeaver signed in as that persona.

| Script | Persona | Shows |
|---|---|---|
| `cassandra.sql` | Cassandra | Silver and gold access, APAC rows only, no bronze, PII and health data masked |
| `brian.sql` | Brian | Access follows his `BusinessUnit` attribute (Hospitals, not Health Insurance) |
| `alice.sql` | Alice | Gold in all regions, PII masked, no silver |

Before running:

- The scripts use the `OPERATIONAL` database. Change `USE DATABASE` if the
  data is somewhere else (`snowflake_database` in Terraform).
- Each persona needs a Snowflake user mapped to their Immuta user.
- After an attribute changes (Brian's business unit, Cassandra's PII
  access), give Immuta a moment to update Snowflake before re-running.
