-- ============================================================================
-- Cassandra Lee: Analyst
-- Analytics group; BusinessUnit Dental, Health Insurance and Hospitals;
-- Clearance Secure and Sensitive; Region APAC.
--
-- CAN:     Public and Secure tables in every business unit, APAC rows only.
-- MASKED:  Names and dates of birth hashed; email, phone and financial
--          accounts REDACTED; Medicare numbers and health identifiers
--          hashed; diagnoses hidden. Once Brian approves her request
--          (DEMO.md), names and dates of birth are shown in the clear.
-- CANNOT:  Sensitive and Secret tables (requested instead), bronze (raw)
--          tables, or EMEA and AMER rows.
--
-- Policies: subscription-public, subscription-secure,
-- subscription-sensitive and -secret (on request),
-- data-row-region, data-mask-names-dob,
-- data-mask-sensitive-pii, data-mask-health.
-- Run signed in to Snowflake as Cassandra.
-- ============================================================================

USE DATABASE OPERATIONAL;

-- WHO AM I
SELECT CURRENT_USER() AS snowflake_user, CURRENT_ROLE() AS role;

-- GOLD DATA, APAC ONLY
SELECT admit_date, hospital_name, region, admissions, emergency_admissions
FROM hospitals.gold_daily_admissions
ORDER BY admit_date DESC
LIMIT 10;

SELECT region, COUNT(*) AS members
FROM health_insurance.gold_member_360
GROUP BY region;

-- FAILS: NO ACCESS TO RAW DATA
SELECT *
FROM hospitals.bronze_patients
LIMIT 10;

-- PII AND HEALTH DATA MASKED
SELECT patient_id, first_name, last_name, date_of_birth, email, mobile_phone,
       medicare_number, health_identifier, region
FROM hospitals.silver_patients
LIMIT 10;
