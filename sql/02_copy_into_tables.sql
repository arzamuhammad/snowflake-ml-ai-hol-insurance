-- =============================================================================
-- Nusantara Life Assurance - Snowflake ML & AI HoL
-- 02_copy_into_tables.sql  |  Modul 1 - Ingest stage ke tabel
-- =============================================================================
-- Yang ditunjukkan di sini:
--   1. File format sebagai object yang dapat digunakan berulang
--   2. INFER_SCHEMA + CREATE TABLE USING TEMPLATE  -> tabel tanpa menulis DDL
--   3. COPY INTO dengan MATCH_BY_COLUMN_NAME       -> ingest tanpa mapping kolom
--   4. COPY_HISTORY                                -> observability ingestion
--
-- Estimasi waktu: 8 menit
-- =============================================================================

USE ROLE ACCOUNTADMIN;
USE WAREHOUSE NLA_HOL_WH;
USE DATABASE NLA_HOL;
USE SCHEMA RAW;

-- -----------------------------------------------------------------------------
-- 1. File format
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FILE FORMAT FF_PARQUET
    TYPE = PARQUET
    COMPRESSION = AUTO;

CREATE OR REPLACE FILE FORMAT FF_CSV
    TYPE = CSV
    PARSE_HEADER = TRUE
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'
    TRIM_SPACE = TRUE
    NULL_IF = ('', 'NULL', 'null');

-- -----------------------------------------------------------------------------
-- 2. Schema-on-read: biarkan Snowflake yang menyimpulkan skema
-- -----------------------------------------------------------------------------
-- Lihat dulu apa yang disimpulkan Snowflake dari file Parquet:
SELECT column_name, type, nullable
FROM   TABLE(
    INFER_SCHEMA(
        LOCATION      => '@NLA_RAW_STAGE/data/policies.parquet',
        FILE_FORMAT   => 'FF_PARQUET'
    )
)
ORDER BY order_id;

-- -----------------------------------------------------------------------------
-- 3. Buat tabel dari template hasil inferensi
-- -----------------------------------------------------------------------------
-- Tidak ada satu pun definisi kolom yang ditulis manual.

CREATE OR REPLACE TABLE CUSTOMERS
    USING TEMPLATE (
        SELECT ARRAY_AGG(OBJECT_CONSTRUCT(*))
        FROM TABLE(INFER_SCHEMA(
            LOCATION    => '@NLA_RAW_STAGE/data/customers.parquet',
            FILE_FORMAT => 'FF_PARQUET'))
    );

CREATE OR REPLACE TABLE POLICIES
    USING TEMPLATE (
        SELECT ARRAY_AGG(OBJECT_CONSTRUCT(*))
        FROM TABLE(INFER_SCHEMA(
            LOCATION    => '@NLA_RAW_STAGE/data/policies.parquet',
            FILE_FORMAT => 'FF_PARQUET'))
    );

CREATE OR REPLACE TABLE PREMIUM_PAYMENTS
    USING TEMPLATE (
        SELECT ARRAY_AGG(OBJECT_CONSTRUCT(*))
        FROM TABLE(INFER_SCHEMA(
            LOCATION    => '@NLA_RAW_STAGE/data/premium_payments.parquet',
            FILE_FORMAT => 'FF_PARQUET'))
    );

CREATE OR REPLACE TABLE CLAIMS
    USING TEMPLATE (
        SELECT ARRAY_AGG(OBJECT_CONSTRUCT(*))
        FROM TABLE(INFER_SCHEMA(
            LOCATION    => '@NLA_RAW_STAGE/data/claims.parquet',
            FILE_FORMAT => 'FF_PARQUET'))
    );

CREATE OR REPLACE TABLE CUSTOMER_INTERACTIONS
    USING TEMPLATE (
        SELECT ARRAY_AGG(OBJECT_CONSTRUCT(*))
        FROM TABLE(INFER_SCHEMA(
            LOCATION    => '@NLA_RAW_STAGE/data/customer_interactions.parquet',
            FILE_FORMAT => 'FF_PARQUET'))
    );

CREATE OR REPLACE TABLE AGENTS
    USING TEMPLATE (
        SELECT ARRAY_AGG(OBJECT_CONSTRUCT(*))
        FROM TABLE(INFER_SCHEMA(
            LOCATION    => '@NLA_RAW_STAGE/data/agents.parquet',
            FILE_FORMAT => 'FF_PARQUET'))
    );

-- products.csv sengaja berformat berbeda untuk menunjukkan pola yang sama
-- bekerja pada CSV.
CREATE OR REPLACE TABLE PRODUCTS
    USING TEMPLATE (
        SELECT ARRAY_AGG(OBJECT_CONSTRUCT(*))
        FROM TABLE(INFER_SCHEMA(
            LOCATION    => '@NLA_RAW_STAGE/data/products.csv',
            FILE_FORMAT => 'FF_CSV'))
    );

-- -----------------------------------------------------------------------------
-- 4. COPY INTO
-- -----------------------------------------------------------------------------
-- MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE memetakan kolom berdasarkan nama,
-- bukan posisi. Kolom baru di file sumber tidak akan merusak pipeline.

COPY INTO CUSTOMERS
    FROM @NLA_RAW_STAGE/data/customers.parquet
    FILE_FORMAT = (FORMAT_NAME = FF_PARQUET)
    MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
    ON_ERROR = ABORT_STATEMENT;

COPY INTO POLICIES
    FROM @NLA_RAW_STAGE/data/policies.parquet
    FILE_FORMAT = (FORMAT_NAME = FF_PARQUET)
    MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
    ON_ERROR = ABORT_STATEMENT;

COPY INTO PREMIUM_PAYMENTS
    FROM @NLA_RAW_STAGE/data/premium_payments.parquet
    FILE_FORMAT = (FORMAT_NAME = FF_PARQUET)
    MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
    ON_ERROR = ABORT_STATEMENT;

COPY INTO CLAIMS
    FROM @NLA_RAW_STAGE/data/claims.parquet
    FILE_FORMAT = (FORMAT_NAME = FF_PARQUET)
    MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
    ON_ERROR = ABORT_STATEMENT;

COPY INTO CUSTOMER_INTERACTIONS
    FROM @NLA_RAW_STAGE/data/customer_interactions.parquet
    FILE_FORMAT = (FORMAT_NAME = FF_PARQUET)
    MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
    ON_ERROR = ABORT_STATEMENT;

COPY INTO AGENTS
    FROM @NLA_RAW_STAGE/data/agents.parquet
    FILE_FORMAT = (FORMAT_NAME = FF_PARQUET)
    MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
    ON_ERROR = ABORT_STATEMENT;

COPY INTO PRODUCTS
    FROM @NLA_RAW_STAGE/data/products.csv
    FILE_FORMAT = (FORMAT_NAME = FF_CSV)
    MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
    ON_ERROR = ABORT_STATEMENT;

-- -----------------------------------------------------------------------------
-- 5. Verifikasi row count
-- -----------------------------------------------------------------------------
-- Angka yang diharapkan:
--   CUSTOMERS 20.000 | POLICIES 30.000 | PREMIUM_PAYMENTS ~421.000
--   CLAIMS ~6.900 | CUSTOMER_INTERACTIONS ~43.000 | AGENTS 800 | PRODUCTS 8

SELECT 'CUSTOMERS'             AS table_name, COUNT(*) AS row_count FROM CUSTOMERS
UNION ALL SELECT 'POLICIES',              COUNT(*) FROM POLICIES
UNION ALL SELECT 'PREMIUM_PAYMENTS',      COUNT(*) FROM PREMIUM_PAYMENTS
UNION ALL SELECT 'CLAIMS',                COUNT(*) FROM CLAIMS
UNION ALL SELECT 'CUSTOMER_INTERACTIONS', COUNT(*) FROM CUSTOMER_INTERACTIONS
UNION ALL SELECT 'AGENTS',                COUNT(*) FROM AGENTS
UNION ALL SELECT 'PRODUCTS',              COUNT(*) FROM PRODUCTS
ORDER BY row_count DESC;

-- -----------------------------------------------------------------------------
-- 6. Observability ingestion
-- -----------------------------------------------------------------------------
SELECT file_name,
       table_name,
       row_count,
       row_parsed,
       error_count,
       status,
       last_load_time
FROM   TABLE(INFORMATION_SCHEMA.COPY_HISTORY(
           TABLE_NAME  => 'POLICIES',
           START_TIME  => DATEADD(hour, -2, CURRENT_TIMESTAMP())
       ));

-- -----------------------------------------------------------------------------
-- 7. Sanity check bisnis
-- -----------------------------------------------------------------------------
-- Lapse rate harus berada di kisaran 15-16%. Kalau 0% atau 100%, ingestion
-- bermasalah.
SELECT COUNT(*)                                    AS total_policies,
       SUM(LAPSED_NEXT_12M)                        AS lapsed,
       ROUND(AVG(LAPSED_NEXT_12M) * 100, 2)        AS lapse_rate_pct
FROM   POLICIES;

-- Distribusi lapse per kanal - inilah yang akan diprediksi model di Modul 2
SELECT DISTRIBUTION_CHANNEL,
       COUNT(*)                             AS policies,
       ROUND(AVG(LAPSED_NEXT_12M) * 100, 2) AS lapse_rate_pct,
       TO_VARCHAR(ROUND(SUM(ANNUAL_PREMIUM) / 1e9, 1)) || ' M IDR' AS ape_billion
FROM   POLICIES
GROUP BY 1
ORDER BY lapse_rate_pct DESC;

-- -----------------------------------------------------------------------------
-- 8. View bisnis: Policy 360
-- -----------------------------------------------------------------------------
-- Satu baris per polis, lengkap dengan konteks nasabah, produk, agen, dan
-- ringkasan perilaku pembayaran. Dipakai oleh dashboard di Modul 5 dan sebagai
-- titik awal feature engineering di Modul 2.

CREATE OR REPLACE VIEW ANALYTICS.V_POLICY_360
    COMMENT = 'Satu baris per polis dengan konteks nasabah, produk, agen, pembayaran, dan klaim'
AS
WITH pay AS (
    SELECT POLICY_ID,
           COUNT(*)                                                    AS instalments_billed,
           AVG(DAYS_LATE)                                              AS avg_days_late,
           MAX(DAYS_LATE)                                              AS max_days_late,
           COUNT_IF(PAYMENT_STATUS = 'UNPAID')                         AS unpaid_count,
           COUNT_IF(PAYMENT_STATUS = 'PAID_IN_GRACE')                  AS grace_count,
           SUM(AMOUNT_PAID)                                            AS total_premium_paid
    FROM   RAW.PREMIUM_PAYMENTS
    GROUP BY 1
),
clm AS (
    SELECT POLICY_ID,
           COUNT(*)                                                    AS claim_count,
           SUM(IFF(CLAIM_DECISION = 'APPROVED', PAID_AMOUNT, 0))       AS total_claim_paid
    FROM   RAW.CLAIMS
    GROUP BY 1
),
itr AS (
    SELECT POLICY_ID,
           COUNT(*)                                                    AS interaction_count,
           AVG(SENTIMENT_SCORE)                                        AS avg_sentiment,
           COUNT_IF(CATEGORY IN ('SURRENDER_INQUIRY', 'PREMIUM_HOLIDAY_REQUEST')) AS surrender_signals,
           COUNT_IF(CATEGORY = 'COMPLAINT_MISSELLING')                 AS misselling_complaints
    FROM   RAW.CUSTOMER_INTERACTIONS
    GROUP BY 1
)
SELECT p.POLICY_ID,
       p.CUSTOMER_ID,
       c.CUSTOMER_NAME,
       c.AGE,
       c.GENDER,
       c.MARITAL_STATUS,
       c.OCCUPATION_CLASS,
       c.INCOME_BAND,
       c.MONTHLY_INCOME_EST,
       c.CITY,
       c.PROVINCE,
       c.BANK_SEGMENT,
       c.BANK_RELATIONSHIP_YEARS,
       c.IS_SMOKER,
       p.PRODUCT_CODE,
       pr.PRODUCT_NAME,
       pr.PRODUCT_FAMILY,
       pr.IS_UNIT_LINKED,
       p.DISTRIBUTION_CHANNEL,
       p.AGENT_ID,
       a.AGENT_NAME,
       a.BANK_BRANCH_CODE,
       a.BRANCH_PROVINCE,
       a.PERFORMANCE_TIER                   AS agent_performance_tier,
       p.ISSUE_DATE,
       DATE_TRUNC('month', p.ISSUE_DATE)    AS issue_month,
       p.POLICY_TERM_YEARS,
       p.POLICY_YEAR,
       p.SUM_ASSURED,
       p.ANNUAL_PREMIUM,
       p.PAYMENT_MODE,
       p.PAYMENT_METHOD,
       p.RIDER_COUNT,
       p.AGE_AT_ISSUE,
       p.PREMIUM_TO_INCOME_RATIO,
       p.POLICY_STATUS,
       p.LAPSE_DATE,
       p.LAPSED_NEXT_12M,
       COALESCE(pay.instalments_billed, 0)  AS instalments_billed,
       COALESCE(pay.avg_days_late, 0)       AS avg_days_late,
       COALESCE(pay.max_days_late, 0)       AS max_days_late,
       COALESCE(pay.unpaid_count, 0)        AS unpaid_count,
       COALESCE(pay.grace_count, 0)         AS grace_count,
       COALESCE(pay.total_premium_paid, 0)  AS total_premium_paid,
       COALESCE(clm.claim_count, 0)         AS claim_count,
       COALESCE(clm.total_claim_paid, 0)    AS total_claim_paid,
       COALESCE(itr.interaction_count, 0)   AS interaction_count,
       itr.avg_sentiment,
       COALESCE(itr.surrender_signals, 0)   AS surrender_signals,
       COALESCE(itr.misselling_complaints, 0) AS misselling_complaints
FROM       RAW.POLICIES              p
JOIN       RAW.CUSTOMERS             c  ON c.CUSTOMER_ID = p.CUSTOMER_ID
JOIN       RAW.PRODUCTS              pr ON pr.PRODUCT_CODE = p.PRODUCT_CODE
LEFT JOIN  RAW.AGENTS                a  ON a.AGENT_ID = p.AGENT_ID
LEFT JOIN  pay                      ON pay.POLICY_ID = p.POLICY_ID
LEFT JOIN  clm                      ON clm.POLICY_ID = p.POLICY_ID
LEFT JOIN  itr                      ON itr.POLICY_ID = p.POLICY_ID;

SELECT * FROM ANALYTICS.V_POLICY_360 LIMIT 10;

-- Modul 1 selesai. Data siap untuk machine learning.
