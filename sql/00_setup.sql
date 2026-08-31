-- =============================================================================
-- Nusantara Life Assurance - Snowflake ML & AI HoL
-- 00_setup.sql  |  Modul 1 - Setup environment
-- =============================================================================
-- CATATAN ROLE
-- Seluruh materi HoL ini dijalankan dengan ACCOUNTADMIN. Ini pilihan sadar agar
-- workshop 2,5 jam tidak terhambat masalah privilege.
--
-- Di lingkungan produksi JANGAN meniru pola ini. Gunakan role berjenjang
-- (mis. DATA_ENGINEER, DATA_SCIENTIST, ANALYST) dengan privilege minimum.
--
-- Estimasi waktu: 3 menit
-- =============================================================================

USE ROLE ACCOUNTADMIN;

-- -----------------------------------------------------------------------------
-- 1. Warehouse
-- -----------------------------------------------------------------------------
CREATE WAREHOUSE IF NOT EXISTS NLA_HOL_WH
    WAREHOUSE_SIZE      = 'MEDIUM'
    AUTO_SUSPEND        = 60          -- detik; jangan dimatikan, ini pengendali biaya
    AUTO_RESUME         = TRUE
    INITIALLY_SUSPENDED = TRUE
    COMMENT             = 'Warehouse HoL Snowflake ML & AI';

USE WAREHOUSE NLA_HOL_WH;

-- -----------------------------------------------------------------------------
-- 2. Database dan schema
-- -----------------------------------------------------------------------------
CREATE DATABASE IF NOT EXISTS NLA_HOL
    COMMENT = 'HoL Snowflake ML & AI - data sintetis Nusantara Life Assurance';

USE DATABASE NLA_HOL;

CREATE SCHEMA IF NOT EXISTS RAW       COMMENT = 'Landing zone: hasil COPY INTO dari stage';
CREATE SCHEMA IF NOT EXISTS ANALYTICS COMMENT = 'View bisnis, semantic view, hasil scoring';
CREATE SCHEMA IF NOT EXISTS ML        COMMENT = 'Feature Store, Model Registry, monitor, inference log';
CREATE SCHEMA IF NOT EXISTS AI        COMMENT = 'Dokumen terparse, chunk, Cortex Search, Cortex Agent';

DROP SCHEMA IF EXISTS NLA_HOL.PUBLIC;

-- -----------------------------------------------------------------------------
-- 3. Cross-region inference untuk Cortex
-- -----------------------------------------------------------------------------
-- Sebagian model Cortex belum tersedia di semua region (mis. ap-southeast-3 /
-- Jakarta). Setelan ini mengizinkan Snowflake merutekan inference ke region lain
-- secara aman. Wajib untuk AI_PARSE_DOCUMENT dan Cortex Agent di region tersebut.
ALTER ACCOUNT SET CORTEX_ENABLED_CROSS_REGION = 'ANY_REGION';

-- -----------------------------------------------------------------------------
-- 4. Compute pool untuk real-time model serving (OPSIONAL - Modul 2 langkah 8)
-- -----------------------------------------------------------------------------
-- Lewati blok ini jika akun tidak memakai SPCS. Compute pool menimbulkan biaya
-- selama aktif, jadi suspend atau drop setelah lab selesai.
--
-- CREATE COMPUTE POOL IF NOT EXISTS NLA_HOL_POOL
--     MIN_NODES         = 1
--     MAX_NODES         = 1
--     INSTANCE_FAMILY   = CPU_X64_XS
--     AUTO_SUSPEND_SECS = 600;

-- -----------------------------------------------------------------------------
-- 5. Verifikasi konteks
-- -----------------------------------------------------------------------------
USE SCHEMA RAW;

SELECT CURRENT_ROLE()      AS role,
       CURRENT_WAREHOUSE() AS warehouse,
       CURRENT_DATABASE()  AS database,
       CURRENT_SCHEMA()    AS schema,
       CURRENT_REGION()    AS region;

-- -----------------------------------------------------------------------------
-- 6. Verifikasi Cortex aktif
-- -----------------------------------------------------------------------------
-- Jika statement ini gagal, hentikan lab dan cek ketersediaan Cortex di region
-- akun Anda bersama tim akun Snowflake.
SELECT SNOWFLAKE.CORTEX.COMPLETE('claude-4-sonnet',
    'Balas dengan satu kata: SIAP') AS cortex_check;
