-- ============================================================================
-- Brian Walsh: Manager, Hospitals
-- BusinessUnit Hospitals; Clearance Secure and Sensitive; Region APAC.
--
-- CAN:     Hospitals Public and Secure tables, APAC rows only.
-- MASKED:  Names and dates of birth hashed; email, phone and financial
--          accounts REDACTED; diagnoses hidden, except in Hospitals data,
--          where the Hospitals reveal policy shows them to Hospitals Care
--          Managers (policies/domains/hospitals/data-reveal-diagnosis.yaml).
-- CANNOT:  Other business units (e.g. Health Insurance), Sensitive and
--          Secret tables (requested instead), EMEA or AMER rows, or bronze
--          (raw) tables.
--
-- Access follows his BusinessUnit attribute (DEMO.md): change it in
-- locals.tf, for example to Dental, and his access moves with it.
-- Policies: subscription-public, subscription-secure,
-- subscription-sensitive and -secret (on request),
-- data-row-region,
-- data-mask-names-dob, data-mask-sensitive-pii, data-mask-health.
-- Run signed in to Snowflake as Brian.
-- ============================================================================

USE DATABASE OPERATIONAL;

-- WHO AM I
SELECT CURRENT_USER() AS snowflake_user, CURRENT_ROLE() AS role;

-- CAN ACCESS: HOSPITALS, APAC ONLY
SELECT admit_date, hospital_name, region, admissions, emergency_admissions
FROM hospitals.gold_daily_admissions
ORDER BY admit_date DESC
LIMIT 10;

-- NO ROWS: HOSPITALS OUTSIDE APAC
SELECT admit_date, hospital_name, region, admissions
FROM hospitals.gold_daily_admissions
WHERE region = 'EMEA'
LIMIT 10;

-- FAILS: HEALTH INSURANCE (his old business unit)
SELECT service_month, claim_type, region, benefits_paid_aud
FROM health_insurance.gold_claims_monthly
LIMIT 10;

-- REVEALED: HOSPITALS DIAGNOSES (federated governance, DEMO.md)
-- Needs an approved request for Hospitals Insights first: the table is
-- Sensitive. Expect real diagnoses (the Hospitals reveal policy), hashed
-- names and redacted numbers in the notes (central policies).
SELECT admission_id, first_name, last_name, primary_diagnosis_code,
       diagnosis_description, latest_note, region
FROM hospitals.gold_patient_journey
LIMIT 10;
