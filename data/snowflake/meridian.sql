-- ============================================================================
-- Meridian Bank demo data for Snowflake (all episodes).
--
-- Creates database MERIDIAN with:
--   CARDS.CUSTOMERS            400 card customers
--   CARDS.CARD_TRANSACTIONS    6,000 card transactions, last 120 days
--   FRAUD.FRAUD_SIGNALS        500 fraud signals, last 90 days (E4)
--   FRAUD.CHARGEBACKS          200 chargebacks, last 90 days (E4)
--   HR.EMPLOYEES               40 employees (E1: not in the Card Payments domain)
--   REF.MERCHANT_CATEGORIES    merchant category codes (E6: Agents only)
--
-- Run top to bottom as a role that can create databases, with a warehouse
-- selected. Re-runnable: every table is replaced. Values come from HASH, so
-- every run gives the same data; only dates move, relative to today.
--
-- Column names matter: Terraform's identifiers tag customer_name (PII.Name),
-- email (PII.Email), card_number (PII.Card Number) and country (Country).
-- Card numbers are 16 digits with no spaces, for the E3 masking regex. The
-- fraud tables use merchant_country, so the E2 country row filter does not
-- apply to them.
-- ============================================================================

CREATE DATABASE IF NOT EXISTS MERIDIAN;
USE DATABASE MERIDIAN;
CREATE SCHEMA IF NOT EXISTS CARDS;
CREATE SCHEMA IF NOT EXISTS FRAUD;
CREATE SCHEMA IF NOT EXISTS HR;
CREATE SCHEMA IF NOT EXISTS REF;

-- REF.MERCHANT_CATEGORIES ----------------------------------------------------
-- Joins to CARDS.CARD_TRANSACTIONS.mcc.

CREATE OR REPLACE TABLE REF.MERCHANT_CATEGORIES (
  mcc      VARCHAR(4) NOT NULL,
  category VARCHAR    NOT NULL
);

INSERT INTO REF.MERCHANT_CATEGORIES (mcc, category) VALUES
  ('4111', 'Commuter transport'),
  ('4511', 'Airlines'),
  ('5411', 'Grocery stores and supermarkets'),
  ('5541', 'Fuel stations'),
  ('5651', 'Clothing'),
  ('5732', 'Electronics'),
  ('5812', 'Restaurants'),
  ('5814', 'Fast food'),
  ('5912', 'Pharmacies'),
  ('7011', 'Hotels');

-- CARDS.CUSTOMERS ------------------------------------------------------------
-- Most customers are in the US (Alex, New York) and Japan (Jordan, Tokyo).

CREATE OR REPLACE TABLE CARDS.CUSTOMERS AS
WITH ids AS (
  SELECT ROW_NUMBER() OVER (ORDER BY SEQ4()) AS id
  FROM TABLE(GENERATOR(ROWCOUNT => 400))
),
people AS (
  SELECT
    id,
    GET(ARRAY_CONSTRUCT('Emma', 'Liam', 'Olivia', 'Noah', 'Ava', 'Ethan', 'Mia', 'Lucas',
                        'Haruto', 'Yui', 'Sota', 'Hina', 'Ren', 'Aoi', 'Oliver', 'Amelia',
                        'Wei', 'Mei', 'Jack', 'Chloe'),
        MOD(ABS(HASH(id, 'first')), 20))::VARCHAR AS first_name,
    GET(ARRAY_CONSTRUCT('Smith', 'Johnson', 'Garcia', 'Miller', 'Davis', 'Martinez', 'Lopez',
                        'Wilson', 'Sato', 'Suzuki', 'Takahashi', 'Tanaka', 'Watanabe', 'Ito',
                        'Brown', 'Taylor', 'Tan', 'Lim', 'Walker', 'Clarke'),
        MOD(ABS(HASH(id, 'last')), 20))::VARCHAR AS last_name,
    GET(ARRAY_CONSTRUCT('US', 'US', 'US', 'US', 'JP', 'JP', 'JP', 'GB', 'SG', 'AU'),
        MOD(ABS(HASH(id, 'country')), 10))::VARCHAR AS country
  FROM ids
)
SELECT
  id                                                                           AS customer_id,
  first_name || ' ' || last_name                                               AS customer_name,
  LOWER(first_name || '.' || last_name || id::VARCHAR) || '@example.com'       AS email,
  '4' || LPAD(MOD(ABS(HASH(id, 'card')), 1000000000000000)::VARCHAR, 15, '0') AS card_number,
  country,
  GET(ARRAY_CONSTRUCT('Everyday', 'Everyday', 'Premier', 'Business'),
      MOD(ABS(HASH(id, 'segment')), 4))::VARCHAR                               AS segment,
  DATEADD(day, -MOD(ABS(HASH(id, 'since')), 3650), CURRENT_DATE())             AS customer_since
FROM people;

-- Merchants ------------------------------------------------------------------
-- Shared by the card and fraud tables, so the E6 agent can match the top
-- Tokyo merchants with fraud signals. A temporary table: it disappears at the
-- end of the session and is never registered in Immuta.

CREATE OR REPLACE TEMPORARY TABLE merchants AS
SELECT column1 AS country, column2 AS merchant_no, column3 AS merchant, column4 AS mcc
FROM VALUES
  ('US', 1, 'Hudson Fresh Market',   '5411'),
  ('US', 2, 'Liberty Diner',         '5812'),
  ('US', 3, 'Empire Electronics',    '5732'),
  ('US', 4, 'Metro Transit NYC',     '4111'),
  ('US', 5, 'Skyline Air',           '4511'),
  ('US', 6, 'Brooklyn Apparel Co',   '5651'),
  ('JP', 1, 'Shibuya Fresh Mart',    '5411'),
  ('JP', 2, 'Ginza Sushi Bar',       '5812'),
  ('JP', 3, 'Akihabara Denki',       '5732'),
  ('JP', 4, 'Tokyo Metro Pass',      '4111'),
  ('JP', 5, 'Shinjuku Grand Hotel',  '7011'),
  ('JP', 6, 'Harajuku Style',        '5651'),
  ('GB', 1, 'Thames Grocers',        '5411'),
  ('GB', 2, 'Camden Kitchen',        '5812'),
  ('GB', 3, 'Oxford Street Fashion', '5651'),
  ('GB', 4, 'London Underground',    '4111'),
  ('GB', 5, 'Heathrow Fuel',         '5541'),
  ('GB', 6, 'Kings Pharmacy',        '5912'),
  ('SG', 1, 'Marina Mart',           '5411'),
  ('SG', 2, 'Hawker Corner',         '5814'),
  ('SG', 3, 'Orchard Tech',          '5732'),
  ('SG', 4, 'Changi Air',            '4511'),
  ('SG', 5, 'Raffles Stay',          '7011'),
  ('SG', 6, 'Lion City Pharmacy',    '5912'),
  ('AU', 1, 'Harbour Grocers',       '5411'),
  ('AU', 2, 'Bondi Cafe',            '5812'),
  ('AU', 3, 'Sydney Fuel',           '5541'),
  ('AU', 4, 'Opal Transit',          '4111'),
  ('AU', 5, 'Southern Cross Air',    '4511'),
  ('AU', 6, 'Koala Kids Wear',       '5651');

-- CARDS.CARD_TRANSACTIONS ----------------------------------------------------
-- Each customer shops at the merchants in their own country.

CREATE OR REPLACE TABLE CARDS.CARD_TRANSACTIONS AS
WITH ids AS (
  SELECT ROW_NUMBER() OVER (ORDER BY SEQ4()) AS id
  FROM TABLE(GENERATOR(ROWCOUNT => 6000))
),
txns AS (
  SELECT
    id,
    1 + MOD(ABS(HASH(id, 'customer')), 400) AS customer_id,
    1 + MOD(ABS(HASH(id, 'merchant')), 6)   AS merchant_no
  FROM ids
)
SELECT
  'TX' || LPAD(t.id::VARCHAR, 6, '0')                               AS txn_id,
  c.customer_id,
  c.customer_name,
  c.email,
  c.card_number,
  m.merchant,
  m.mcc,
  c.country,
  ROUND(2 + MOD(ABS(HASH(t.id, 'amount')), 30000) / 100, 2)        AS amount,
  DATEADD(day, -MOD(ABS(HASH(t.id, 'date')), 120), CURRENT_DATE()) AS txn_date
FROM txns t
JOIN CARDS.CUSTOMERS c ON c.customer_id = t.customer_id
JOIN merchants m ON m.country = c.country AND m.merchant_no = t.merchant_no;

-- FRAUD.FRAUD_SIGNALS --------------------------------------------------------
-- Japan and the US get the most signals, so the E6 question about Tokyo
-- merchants has an answer.

CREATE OR REPLACE TABLE FRAUD.FRAUD_SIGNALS AS
WITH ids AS (
  SELECT ROW_NUMBER() OVER (ORDER BY SEQ4()) AS id
  FROM TABLE(GENERATOR(ROWCOUNT => 500))
),
signals AS (
  SELECT
    id,
    GET(ARRAY_CONSTRUCT('US', 'US', 'JP', 'JP', 'JP', 'GB', 'SG', 'AU'),
        MOD(ABS(HASH(id, 'country')), 8))::VARCHAR AS merchant_country,
    1 + MOD(ABS(HASH(id, 'merchant')), 6)          AS merchant_no
  FROM ids
)
SELECT
  'FS' || LPAD(s.id::VARCHAR, 5, '0')                                AS signal_id,
  m.merchant,
  s.merchant_country,
  GET(ARRAY_CONSTRUCT('Velocity spike', 'Card testing', 'Geo mismatch', 'Account takeover', 'High-risk MCC'),
      MOD(ABS(HASH(s.id, 'type')), 5))::VARCHAR                      AS signal_type,
  ROUND(0.5 + MOD(ABS(HASH(s.id, 'score')), 50) / 100, 2)            AS risk_score,
  DATEADD(day, -MOD(ABS(HASH(s.id, 'date')), 90), CURRENT_DATE())    AS detected_on
FROM signals s
JOIN merchants m ON m.country = s.merchant_country AND m.merchant_no = s.merchant_no;

-- FRAUD.CHARGEBACKS ----------------------------------------------------------

CREATE OR REPLACE TABLE FRAUD.CHARGEBACKS AS
WITH ids AS (
  SELECT ROW_NUMBER() OVER (ORDER BY SEQ4()) AS id
  FROM TABLE(GENERATOR(ROWCOUNT => 200))
),
cases AS (
  SELECT
    id,
    GET(ARRAY_CONSTRUCT('US', 'US', 'JP', 'JP', 'JP', 'GB', 'SG', 'AU'),
        MOD(ABS(HASH(id, 'country')), 8))::VARCHAR AS merchant_country,
    1 + MOD(ABS(HASH(id, 'merchant')), 6)          AS merchant_no
  FROM ids
)
SELECT
  'CB' || LPAD(c.id::VARCHAR, 5, '0')                                AS chargeback_id,
  m.merchant,
  c.merchant_country,
  ROUND(10 + MOD(ABS(HASH(c.id, 'amount')), 90000) / 100, 2)         AS amount,
  GET(ARRAY_CONSTRUCT('Fraud: card not present', 'Fraud: card present', 'Goods not received', 'Duplicate charge'),
      MOD(ABS(HASH(c.id, 'reason')), 4))::VARCHAR                    AS reason,
  DATEADD(day, -MOD(ABS(HASH(c.id, 'date')), 90), CURRENT_DATE())    AS chargeback_date
FROM cases c
JOIN merchants m ON m.country = c.merchant_country AND m.merchant_no = c.merchant_no;

-- HR.EMPLOYEES ---------------------------------------------------------------
-- Not tagged Domain.Card Payments, so it stays out of the domain (E1).

CREATE OR REPLACE TABLE HR.EMPLOYEES AS
WITH ids AS (
  SELECT ROW_NUMBER() OVER (ORDER BY SEQ4()) AS id
  FROM TABLE(GENERATOR(ROWCOUNT => 40))
)
SELECT
  'E' || LPAD(id::VARCHAR, 4, '0') AS employee_id,
  GET(ARRAY_CONSTRUCT('Emma', 'Liam', 'Olivia', 'Noah', 'Haruto', 'Yui', 'Wei', 'Mei'),
      MOD(ABS(HASH(id, 'first')), 8))::VARCHAR || ' ' ||
  GET(ARRAY_CONSTRUCT('Smith', 'Garcia', 'Sato', 'Tanaka', 'Tan', 'Lim', 'Brown', 'Clarke'),
      MOD(ABS(HASH(id, 'last')), 8))::VARCHAR                       AS full_name,
  GET(ARRAY_CONSTRUCT('Card Payments', 'Fraud', 'Compliance', 'Data Governance', 'Technology'),
      MOD(ABS(HASH(id, 'department')), 5))::VARCHAR                 AS department,
  GET(ARRAY_CONSTRUCT('New York', 'Tokyo', 'London', 'Singapore', 'Sydney'),
      MOD(ABS(HASH(id, 'office')), 5))::VARCHAR                     AS office,
  60000 + MOD(ABS(HASH(id, 'salary')), 90) * 1000                   AS salary,
  DATEADD(day, -MOD(ABS(HASH(id, 'hired')), 5000), CURRENT_DATE()) AS hire_date
FROM ids;

-- Check: expect 400, 6000, 500, 200, 40 and 10 rows.
SELECT 'CUSTOMERS' AS table_name, COUNT(*) AS row_count FROM CARDS.CUSTOMERS
UNION ALL SELECT 'CARD_TRANSACTIONS', COUNT(*) FROM CARDS.CARD_TRANSACTIONS
UNION ALL SELECT 'FRAUD_SIGNALS', COUNT(*) FROM FRAUD.FRAUD_SIGNALS
UNION ALL SELECT 'CHARGEBACKS', COUNT(*) FROM FRAUD.CHARGEBACKS
UNION ALL SELECT 'EMPLOYEES', COUNT(*) FROM HR.EMPLOYEES
UNION ALL SELECT 'MERCHANT_CATEGORIES', COUNT(*) FROM REF.MERCHANT_CATEGORIES;
