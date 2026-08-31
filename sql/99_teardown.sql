-- =============================================================================
-- Nusantara Life Assurance - Snowflake ML & AI HoL
-- 99_teardown.sql  |  Bersihkan lingkungan setelah workshop
-- =============================================================================
-- Jalankan ini setelah sesi selesai. Yang paling penting untuk pengendalian
-- biaya adalah compute pool dan warehouse.
-- =============================================================================

USE ROLE ACCOUNTADMIN;

-- -----------------------------------------------------------------------------
-- 1. Compute pool (paling mahal kalau tertinggal aktif)
-- -----------------------------------------------------------------------------
-- Hentikan service lebih dulu, baru drop pool-nya.
DROP SERVICE IF EXISTS NLA_HOL.ML.NLA_LAPSE_SERVICE;
-- ALTER COMPUTE POOL NLA_HOL_POOL STOP ALL;
-- DROP COMPUTE POOL IF EXISTS NLA_HOL_POOL;

-- -----------------------------------------------------------------------------
-- 2. Model monitor
-- -----------------------------------------------------------------------------
-- Monitor melakukan refresh terjadwal, jadi drop lebih dulu sebelum database.
DROP MODEL MONITOR IF EXISTS NLA_HOL.ML.NLA_LAPSE_MONITOR;

-- -----------------------------------------------------------------------------
-- 3. Cortex Search service
-- -----------------------------------------------------------------------------
-- Search service juga melakukan refresh berkala sesuai TARGET_LAG.
DROP CORTEX SEARCH SERVICE IF EXISTS NLA_HOL.AI.NLA_DOC_SEARCH;

-- -----------------------------------------------------------------------------
-- 4. Feature Store (Dynamic Table di belakangnya juga melakukan refresh)
-- -----------------------------------------------------------------------------
-- Dropping database akan menghapus semuanya, tetapi kita tampilkan dulu supaya
-- terlihat object apa saja yang terbentuk selama lab.
SHOW DYNAMIC TABLES IN SCHEMA NLA_HOL.ML;
SHOW MODELS IN SCHEMA NLA_HOL.ML;
SHOW AGENTS IN SCHEMA NLA_HOL.AI;
SHOW SEMANTIC VIEWS IN SCHEMA NLA_HOL.ANALYTICS;

-- -----------------------------------------------------------------------------
-- 5. Database
-- -----------------------------------------------------------------------------
-- Ini menghapus tabel, view, stage, git repository, model, monitor, semantic
-- view, agent, dan Feature Store sekaligus.
DROP DATABASE IF EXISTS NLA_HOL;

-- -----------------------------------------------------------------------------
-- 6. Warehouse
-- -----------------------------------------------------------------------------
DROP WAREHOUSE IF EXISTS NLA_HOL_WH;

-- -----------------------------------------------------------------------------
-- 7. API integration (OPSIONAL)
-- -----------------------------------------------------------------------------
-- Biarkan saja kalau Anda akan menjalankan workshop ini lagi; integration tidak
-- menimbulkan biaya.
-- DROP INTEGRATION IF EXISTS NLA_GITHUB_API_INT;

-- -----------------------------------------------------------------------------
-- 8. Setelan account level
-- -----------------------------------------------------------------------------
-- CORTEX_ENABLED_CROSS_REGION sengaja TIDAK di-unset, karena kemungkinan besar
-- dipakai oleh workload lain di akun ini. Unset hanya jika Anda yakin.
-- ALTER ACCOUNT UNSET CORTEX_ENABLED_CROSS_REGION;

SELECT 'Teardown selesai.' AS status;
