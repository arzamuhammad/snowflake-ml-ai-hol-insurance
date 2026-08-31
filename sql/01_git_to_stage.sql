-- =============================================================================
-- Nusantara Life Assurance - Snowflake ML & AI HoL
-- 01_git_to_stage.sql  |  Modul 1 - Dari GitHub ke Snowflake stage
-- =============================================================================
-- Pola yang dipakai:
--
--   GitHub repo  --(API INTEGRATION)-->  GIT REPOSITORY  --(COPY FILES)-->  STAGE
--
-- Snowflake dapat me-clone repo Git ke dalam akun sebagai object first-class.
-- Dari clone tersebut file di-copy ke internal stage, lalu di-ingest dengan
-- COPY INTO pada langkah berikutnya.
--
-- BEDANYA DENGAN MODUL 0
--   Modul 0 memindahkan KODE ke tempat kerja Anda (Git-synced Workspace).
--   Modul 1 memindahkan DATA ke stage supaya bisa di-ingest dan diparse.
--   Keduanya memakai API integration yang sama.
--
-- Estimasi waktu: 5 menit
-- =============================================================================

USE ROLE ACCOUNTADMIN;
USE WAREHOUSE NLA_HOL_WH;
USE DATABASE NLA_HOL;
USE SCHEMA RAW;

-- -----------------------------------------------------------------------------
-- 1. API integration ke GitHub
-- -----------------------------------------------------------------------------
-- Cek dulu: kalau sudah ada integration yang mencakup URL repo ini, LEWATI
-- pembuatan dan pakai yang sudah ada.
SHOW INTEGRATIONS LIKE '%GIT%';

-- Untuk memastikan prefix-nya mencakup repo kita:
--   DESC INTEGRATION <nama_integration>;
-- lalu periksa baris API_ALLOWED_PREFIXES.

-- Kalau belum ada, buat yang baru. ALLOWED_PREFIXES dibatasi hanya ke akun
-- GitHub ini - jangan pakai prefix seluas https://github.com/ di produksi.
CREATE API INTEGRATION IF NOT EXISTS NLA_GITHUB_API_INT
    API_PROVIDER         = git_https_api
    API_ALLOWED_PREFIXES = ('https://github.com/arzamuhammad/')
    ENABLED              = TRUE
    COMMENT              = 'Akses read-only ke repo HoL Snowflake ML & AI';

-- -----------------------------------------------------------------------------
-- 2. Git repository object
-- -----------------------------------------------------------------------------
-- Repo ini publik sehingga tidak perlu GIT_CREDENTIALS. Untuk repo privat:
--
--   CREATE SECRET NLA_GH_SECRET
--       TYPE     = password
--       USERNAME = '<github-user>'
--       PASSWORD = '<personal-access-token>';
--
--   lalu tambahkan  GIT_CREDENTIALS = NLA_GH_SECRET  pada statement di bawah,
--   dan ALLOWED_AUTHENTICATION_SECRETS = (NLA_GH_SECRET) pada API integration.

CREATE OR REPLACE GIT REPOSITORY NLA_GIT_REPO
    API_INTEGRATION = NLA_GITHUB_API_INT
    ORIGIN          = 'https://github.com/arzamuhammad/snowflake-ml-ai-hol-insurance'
    COMMENT         = 'Clone repo materi HoL';

-- Tarik commit terbaru. Ulangi statement ini setiap kali repo di-update.
ALTER GIT REPOSITORY NLA_GIT_REPO FETCH;

-- Lihat isi repo dari dalam Snowflake
LS @NLA_GIT_REPO/branches/main/data/;
LS @NLA_GIT_REPO/branches/main/docs/;

-- -----------------------------------------------------------------------------
-- 3. Internal stage tujuan
-- -----------------------------------------------------------------------------
-- Dua stage terpisah: satu untuk data terstruktur, satu untuk dokumen PDF.
-- DIRECTORY = (ENABLE = TRUE) diperlukan agar kita bisa melakukan
-- SELECT ... FROM DIRECTORY(@stage) pada Modul 4.
--
-- SNOWFLAKE_SSE (server-side encryption) WAJIB jika stage akan dipakai oleh
-- AI_PARSE_DOCUMENT. Stage dengan client-side encryption tidak didukung.

CREATE OR REPLACE STAGE NLA_RAW_STAGE
    DIRECTORY  = (ENABLE = TRUE)
    ENCRYPTION = (TYPE = 'SNOWFLAKE_SSE')
    COMMENT    = 'Landing stage untuk file Parquet dan CSV';

CREATE OR REPLACE STAGE NLA_DOC_STAGE
    DIRECTORY  = (ENABLE = TRUE)
    ENCRYPTION = (TYPE = 'SNOWFLAKE_SSE')
    COMMENT    = 'Landing stage untuk dokumen PDF (dipakai AI_PARSE_DOCUMENT)';

-- -----------------------------------------------------------------------------
-- 4. COPY FILES: git repository -> internal stage
-- -----------------------------------------------------------------------------
-- COPY FILES bersifat serverless: tidak memakai warehouse.

COPY FILES
    INTO @NLA_RAW_STAGE/data/
    FROM @NLA_GIT_REPO/branches/main/data/;

COPY FILES
    INTO @NLA_DOC_STAGE/docs/
    FROM @NLA_GIT_REPO/branches/main/docs/;

-- Refresh directory table agar metadata file terlihat
ALTER STAGE NLA_RAW_STAGE REFRESH;
ALTER STAGE NLA_DOC_STAGE REFRESH;

-- -----------------------------------------------------------------------------
-- 5. Verifikasi
-- -----------------------------------------------------------------------------
LIST @NLA_RAW_STAGE/data/;
LIST @NLA_DOC_STAGE/docs/;

-- Harus mengembalikan 7 file data (6 Parquet + 1 CSV) dan 4 file PDF
SELECT 'NLA_RAW_STAGE' AS stage_name,
       COUNT(*)        AS file_count,
       ROUND(SUM(size) / 1024 / 1024, 2) AS total_mb
FROM   DIRECTORY(@NLA_RAW_STAGE)
UNION ALL
SELECT 'NLA_DOC_STAGE', COUNT(*), ROUND(SUM(size) / 1024 / 1024, 2)
FROM   DIRECTORY(@NLA_DOC_STAGE);

-- Intip isi satu file Parquet tanpa membuat tabel sama sekali.
-- Inilah pengganti langsung "dataset preview" di tool ETL tradisional.
SELECT $1
FROM   @NLA_RAW_STAGE/data/policies.parquet
       (FILE_FORMAT => (TYPE = PARQUET))
LIMIT 3;
