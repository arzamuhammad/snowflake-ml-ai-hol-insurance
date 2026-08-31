-- =============================================================================
-- Nusantara Life Assurance - Snowflake ML & AI HoL
-- 01_workspace_to_stage.sql  |  Modul 1 - Dari Workspace ke Snowflake stage
-- =============================================================================
-- Pola yang dipakai:
--
--   GitHub repo --(UI: From Git repository)--> WORKSPACE --(COPY FILES)--> STAGE
--
-- Di Modul 0 Anda sudah membuat Workspace dari repo GitHub. Workspace itu
-- SUDAH berisi seluruh file lab, termasuk data/ dan docs/. Jadi kita tidak
-- perlu menyambungkan Snowflake ke GitHub untuk kedua kalinya - cukup salin
-- file dari workspace ke stage.
--
-- Kenapa perlu stage? Karena COPY INTO dan AI_PARSE_DOCUMENT membaca dari
-- stage, bukan dari workspace. Stage juga memberi kita directory table,
-- sehingga daftar file bisa di-query seperti tabel biasa.
--
-- PRASYARAT: Modul 0 selesai, dan nama workspace Anda adalah NLA_ML_AI_HOL.
-- Kalau Anda memakai nama lain, ganti nilai variabel di bagian 1.
--
-- Estimasi waktu: 5 menit
-- =============================================================================

USE ROLE ACCOUNTADMIN;
USE WAREHOUSE NLA_HOL_WH;
USE DATABASE NLA_HOL;
USE SCHEMA RAW;

-- -----------------------------------------------------------------------------
-- 1. Pastikan workspace Anda terlihat oleh Snowflake
-- -----------------------------------------------------------------------------
-- Workspace pribadi Anda berada di database USER$<USERNAME>, schema PUBLIC.
-- Perintah ini menampilkan seluruh workspace milik Anda.
SHOW TERSE WORKSPACES IN SCHEMA USER$.PUBLIC;

-- Cari baris dengan name = NLA_ML_AI_HOL pada hasil di atas.
--
-- CATATAN PENTING soal cara menulis nama workspace:
--   USER$                  adalah singkatan untuk "database pribadi saya".
--                          Snowflake menerjemahkannya otomatis, jadi statement
--                          di bawah bisa dipakai apa adanya oleh semua peserta
--                          tanpa perlu mengganti username.
--   "NLA_ML_AI_HOL"        WAJIB memakai tanda kutip ganda kalau namanya
--                          mengandung huruf kecil, spasi, atau tanda hubung.
--                          Nama workspace bersifat case-sensitive.
--   /versions/live/        artinya "keadaan file saat ini di workspace saya",
--                          termasuk perubahan yang belum di-commit ke Git.

-- -----------------------------------------------------------------------------
-- 2. Internal stage tujuan
-- -----------------------------------------------------------------------------
-- Dua stage terpisah: satu untuk data terstruktur, satu untuk dokumen PDF.
--
-- DIRECTORY = (ENABLE = TRUE) diperlukan agar kita bisa menjalankan
-- SELECT ... FROM DIRECTORY(@stage) pada Modul 4.

CREATE OR REPLACE STAGE NLA_RAW_STAGE
    DIRECTORY  = (ENABLE = TRUE)
    ENCRYPTION = (TYPE = 'SNOWFLAKE_SSE')
    COMMENT    = 'Landing stage untuk file Parquet dan CSV';

CREATE OR REPLACE STAGE NLA_DOC_STAGE
    DIRECTORY  = (ENABLE = TRUE)
    ENCRYPTION = (TYPE = 'SNOWFLAKE_SSE')
    COMMENT    = 'Landing stage untuk dokumen PDF (dipakai AI_PARSE_DOCUMENT)';

-- -----------------------------------------------------------------------------
-- 3. COPY FILES: workspace -> internal stage
-- -----------------------------------------------------------------------------
-- COPY FILES bersifat serverless: tidak memakai warehouse sama sekali.
--
-- Perhatikan bahwa FROM menunjuk langsung ke subfolder di dalam workspace,
-- sehingga seluruh isi folder tersalin tanpa perlu menyebut nama file satu
-- per satu.

COPY FILES
    INTO @NLA_RAW_STAGE/data/
    FROM 'snow://workspace/USER$.PUBLIC."NLA_ML_AI_HOL"/versions/live/data/';

COPY FILES
    INTO @NLA_DOC_STAGE/docs/
    FROM 'snow://workspace/USER$.PUBLIC."NLA_ML_AI_HOL"/versions/live/docs/';

-- Refresh directory table agar metadata file terlihat
ALTER STAGE NLA_RAW_STAGE REFRESH;
ALTER STAGE NLA_DOC_STAGE REFRESH;

-- -----------------------------------------------------------------------------
-- 4. Verifikasi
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

-- =============================================================================
-- KALAU GAGAL
-- =============================================================================
-- "Workspace 'NLA_ML_AI_HOL' does not exist or not authorized"
--   Nama workspace Anda berbeda, atau salah huruf besar/kecil. Jalankan
--   SHOW TERSE WORKSPACES IN SCHEMA USER$.PUBLIC; lalu salin nama persisnya
--   ke dalam tanda kutip ganda.
--
-- "Content of the provided location can not be read: version live is not found"
--   Workspace Anda belum punya versi live. Ini terjadi kalau workspace baru
--   dibuat dan masih kosong, atau file-nya belum tertarik dari Git. Buka
--   workspace di Snowsight dan pastikan folder data/ terlihat. Kalau perlu,
--   ganti /versions/live/ menjadi /versions/head/ - keduanya bekerja untuk
--   workspace hasil clone dari Git.
--
-- COPY FILES mengembalikan 0 baris
--   Folder data/ atau docs/ kosong di workspace Anda. Buka workspace di
--   Snowsight, klik tombol Git, lalu pilih Pull untuk menarik file terbaru.
--
-- "Invalid URL prefix found in: snow://workspace/..."
--   Periksa tiga hal: awalan harus snow://workspace/ (bukan snowflake://),
--   nama workspace harus dalam tanda kutip ganda, dan path harus diakhiri
--   /versions/live/ diikuti nama folder.
--
-- =============================================================================
-- CATATAN UNTUK LINGKUNGAN PRODUKSI
-- =============================================================================
-- Pola workspace ini cocok untuk workshop dan pengembangan, karena file datang
-- bersama kode dan peserta hanya perlu satu langkah UI.
--
-- Untuk pipeline produksi yang berjalan otomatis tanpa manusia, Anda biasanya
-- TIDAK memakai workspace pribadi. Dua pola yang lebih tepat:
--
--   1. GIT REPOSITORY object - Snowflake meng-clone repo sebagai object
--      database, sehingga task terjadwal bisa melakukan FETCH sendiri:
--
--        CREATE GIT REPOSITORY MY_REPO
--            API_INTEGRATION = MY_GIT_API_INT
--            ORIGIN = 'https://github.com/org/repo';
--        ALTER GIT REPOSITORY MY_REPO FETCH;
--        COPY FILES INTO @MY_STAGE/ FROM @MY_REPO/branches/main/data/;
--
--   2. External stage - data produksi umumnya datang dari object storage
--      (S3, Azure Blob, GCS), bukan dari repo Git. Repo Git untuk kode,
--      object storage untuk data.
--
-- Lanjut ke 02_copy_into_tables.sql
