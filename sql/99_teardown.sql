-- =============================================================================
-- Nusantara Life Assurance - Snowflake ML & AI HoL
-- 99_teardown.sql  |  Bersihkan lingkungan setelah workshop
-- =============================================================================
-- Jalankan ini setelah sesi selesai. Yang paling penting untuk pengendalian
-- biaya adalah compute pool dan warehouse.
-- =============================================================================

USE ROLE ACCOUNTADMIN;

-- -----------------------------------------------------------------------------
-- 0. Reset selektif per modul (OPSIONAL - untuk menjalankan ulang satu modul)
-- -----------------------------------------------------------------------------
-- Bagian ini TIDAK diperlukan untuk teardown penuh; DROP DATABASE di langkah 5
-- sudah menghapus semuanya. Gunakan ini hanya kalau Anda ingin mengulang satu
-- modul tanpa membongkar seluruh lingkungan - misalnya menjalankan workshop dua
-- kali dalam sehari untuk dua kelompok peserta.
--
-- Alasannya: **model version bersifat immutable**. Menjalankan ulang Modul 2
-- atau Modul 3 tanpa menghapus version lama akan gagal dengan 'already exists'.
-- Dataset version juga immutable dengan perilaku yang sama.
--
-- Hapus tanda komentar pada blok yang Anda butuhkan.

-- Modul 2 - Policy Lapse Prediction
-- DROP MODEL MONITOR IF EXISTS NLA_HOL.ML.NLA_LAPSE_MONITOR;
-- DROP SERVICE     IF EXISTS NLA_HOL.ML.NLA_LAPSE_SERVICE;
-- DROP MODEL       IF EXISTS NLA_HOL.ML.NLA_LAPSE_MODEL;
-- DROP DATASET     IF EXISTS NLA_HOL.ML.DS_LAPSE_TRAINING;
-- DROP TABLE       IF EXISTS NLA_HOL.ML.LAPSE_TRAIN_SET;
-- DROP TABLE       IF EXISTS NLA_HOL.ML.LAPSE_TEST_SET;
-- DROP TABLE       IF EXISTS NLA_HOL.ANALYTICS.LAPSE_RISK_SCORES;

-- FeatureView berada di belakang Dynamic Table. Namanya memuat versi dan tanda
-- dolar, jadi WAJIB dalam tanda kutip ganda. Konfirmasi dulu dengan
-- SHOW DYNAMIC TABLES IN SCHEMA NLA_HOL.ML; karena suffix versinya bisa berbeda.
-- DROP DYNAMIC TABLE IF EXISTS NLA_HOL.ML."FV_POLICY_PROFILE$1.0";
-- DROP DYNAMIC TABLE IF EXISTS NLA_HOL.ML."FV_PAYMENT_BEHAVIOR$1.0";
-- DROP DYNAMIC TABLE IF EXISTS NLA_HOL.ML."FV_INTERACTION_SIGNAL$1.0";
-- DROP DYNAMIC TABLE IF EXISTS NLA_HOL.ML."FV_CUSTOMER_DEMOGRAPHIC$1.0";

-- Modul 3 - Claim Severity Prediction (dibangun lewat prompt CoCo)
-- DROP MODEL IF EXISTS NLA_HOL.ML.NLA_CLAIM_RESERVE_MODEL;
-- DROP TABLE IF EXISTS NLA_HOL.ML.CLAIM_SEVERITY_FEATURES;
-- DROP TABLE IF EXISTS NLA_HOL.ANALYTICS.CLAIM_RESERVE_FORECAST;

-- Nama lama Modul 3, sebelum diganti agar tidak bentrok dengan sesi terdahulu.
-- Sertakan kalau akun ini pernah dipakai untuk versi workshop sebelumnya.
-- DROP MODEL IF EXISTS NLA_HOL.ML.NLA_CLAIM_SEVERITY_MODEL;
-- DROP TABLE IF EXISTS NLA_HOL.ANALYTICS.CLAIM_RESERVE_ESTIMATE;

-- Modul 4 dan 5 - dokumen dan chatbot
-- DROP CORTEX SEARCH SERVICE IF EXISTS NLA_HOL.AI.NLA_DOC_SEARCH;
-- DROP AGENT   IF EXISTS NLA_HOL.AI.NLA_ASSIST;
-- DROP TABLE   IF EXISTS NLA_HOL.AI.DOC_CHUNKS;
-- DROP TABLE   IF EXISTS NLA_HOL.AI.DOC_PAGES;
-- DROP TABLE   IF EXISTS NLA_HOL.AI.DOC_CATALOG;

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
SHOW DATASETS IN SCHEMA NLA_HOL.ML;
SHOW MODEL MONITORS IN SCHEMA NLA_HOL.ML;
SHOW AGENTS IN SCHEMA NLA_HOL.AI;
SHOW CORTEX SEARCH SERVICES IN SCHEMA NLA_HOL.AI;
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
