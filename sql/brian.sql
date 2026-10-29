-- ============================================================================
-- Brian Walsh: Manager, Retail Banking
-- BusinessUnit Retail Banking; Region APAC.
--
-- CAN:     Retail Banking silver and gold tables, APAC rows only.
-- MASKED:  Names and dates of birth hashed; email, phone, government IDs and
--          financial accounts REDACTED.
-- CANNOT:  Other business units (e.g. Insurance), EMEA or AMER rows, or
--          bronze (raw) tables.
--
-- Access follows his BusinessUnit attribute (DEMO-102): change it in
-- locals.tf, for example to Hospitals, and his access moves with it.
-- Policies: subscription-business-unit-retail-banking, data-row-region,
-- data-mask-names-dob, data-mask-sensitive-pii.
-- Run signed in as Brian's service principal.
-- ============================================================================

USE CATALOG stu_catalog;

--SHOW WHO I AM
WITH personas (application_id, display_name) AS (
  VALUES
    ('0c3870ce-30b2-4e38-b1aa-599f9b6d98d6', 'Cassandra Lee (Analytics, APAC)'),
    ('06567237-b83f-4efc-a3bf-a2a8fc98d2fc', 'Brian Walsh (Manager, APAC)'),
    ('bfdf98f1-a851-45f7-bf0d-9a5b549460cb', 'Alice Morgan (CEO)')
)
SELECT
  current_user() AS principal,
  COALESCE(p.display_name, current_user()) AS display_name
FROM (SELECT 1) AS me
LEFT JOIN personas p ON p.application_id = current_user();


-- CAN ACCESS - RETAIL BANKING BUT ONLY FOR APAC
SELECT txn_date, branch_name, region, total_deposits_aud
FROM retail_banking.gold_daily_deposits
ORDER BY txn_date DESC
LIMIT 10;

-- CANNOT ACCESS - INSURANCE
SELECT product_code, region, loss_ratio_pct
FROM insurance.gold_loss_ratio
ORDER BY loss_ratio_pct DESC;


-- CANNOT ACCESS - RETAIL BANKING BUT ONLY FOR APAC
SELECT txn_date, branch_name, region, total_deposits_aud
FROM retail_banking.gold_daily_deposits
WHERE REGION = 'EMEA'
ORDER BY txn_date DESC
LIMIT 10;
