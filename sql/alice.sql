-- ============================================================================
-- Alice Morgan: CEO
-- Executives group; Region APAC, EMEA and AMER.
--
-- CAN:     Public and Secure tables in every business unit, all regions.
-- MASKED:  Names and dates of birth hashed; email, phone and financial
--          accounts REDACTED; diagnoses hidden.
-- CANNOT:  Sensitive and Secret tables (requested instead), or bronze (raw)
--          tables.
--
-- Policies: subscription-public, subscription-secure,
-- subscription-sensitive and -secret (on request),
-- data-row-region,
-- data-mask-names-dob, data-mask-sensitive-pii, data-mask-health.
-- Run signed in to Snowflake as Alice.
-- ============================================================================

USE DATABASE OPERATIONAL;

-- WHO AM I
SELECT CURRENT_USER() AS snowflake_user, CURRENT_ROLE() AS role;

-- 1. Gold works. Expect all three regions: APAC, EMEA and AMER.
SELECT region, SUM(admissions) AS admissions
FROM hospitals.gold_daily_admissions
GROUP BY region;

-- 2. PII and diagnoses in gold stay masked. Expect hashed names, null
-- diagnoses and redacted numbers in the notes.
SELECT admission_id, first_name, last_name, primary_diagnosis_code,
       latest_note, region
FROM hospitals.gold_patient_journey
LIMIT 10;

-- 3. Silver does not. Expect an error: the table does not exist or is not
-- authorized.
SELECT *
FROM health_insurance.silver_claims
LIMIT 10;
