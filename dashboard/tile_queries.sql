-- =============================================================================
-- Nusantara Life Assurance - Snowflake ML & AI HoL
-- dashboard/tile_queries.sql  |  Modul 5 - SQL untuk tiap tile dashboard
-- =============================================================================
-- Seluruh query di bawah SUDAH DIVALIDASI terhadap data lab.
--
-- Cara pakai:
--   Jalur utama  - bangun dashboard dengan prompt saja, lihat DASHBOARD_PROMPTS.md
--   Jalur cadangan - kalau prompting melenceng saat demo, tempel SQL ini langsung
--                    ke tile secara manual
--
-- Placeholder {{ filter('nama') }} adalah sintaks filter Dashboards 2.0. Sebuah
-- tile otomatis terhubung ke filter begitu SQL-nya memuat placeholder yang cocok.
-- Kalau belum ada pilihan filter, placeholder menjadi kondisi yang cocok dengan
-- semua baris, sehingga tile tetap termuat.
--
-- Untuk menguji query ini di worksheet biasa, ganti setiap placeholder dengan
-- TRUE.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- TILE 1 - Baris scorecard: empat KPI utama
-- Tipe: chart / scorecard  |  Ukuran: 12 kolom x 2 baris
-- -----------------------------------------------------------------------------
SELECT COUNT_IF(POLICY_STATUS = 'INFORCE')                                  AS "Polis Aktif",
       ROUND(SUM(IFF(POLICY_STATUS = 'INFORCE', ANNUAL_PREMIUM, 0)) / 1e9, 1) AS "APE Inforce (miliar Rp)",
       ROUND((1 - AVG(LAPSED_NEXT_12M)) * 100, 1)                           AS "Persistency (%)",
       ROUND(DIV0(SUM(total_claim_paid), SUM(total_premium_paid)) * 100, 1)  AS "Claim Ratio (%)"
FROM   NLA_HOL.ANALYTICS.V_POLICY_360
WHERE  {{ filter('channel') }}
  AND  {{ filter('province') }}
  AND  {{ filter('product_family') }};

-- -----------------------------------------------------------------------------
-- TILE 2 - Tren APE bulanan
-- Tipe: line chart  |  Ukuran: 8 kolom x 4 baris
-- x = BULAN, y = APE_MILIAR
-- -----------------------------------------------------------------------------
SELECT TO_CHAR(issue_month, 'YYYY-MM')          AS "BULAN",
       ROUND(SUM(ANNUAL_PREMIUM) / 1e9, 2)      AS "APE_MILIAR",
       COUNT(*)                                 AS "POLIS_BARU"
FROM   NLA_HOL.ANALYTICS.V_POLICY_360
WHERE  issue_month >= DATEADD(month, -24,
           DATE_TRUNC('month', (SELECT MAX(ISSUE_DATE) FROM NLA_HOL.RAW.POLICIES)))
  AND  {{ filter('channel') }}
  AND  {{ filter('province') }}
  AND  {{ filter('product_family') }}
GROUP BY 1
ORDER BY 1;

-- -----------------------------------------------------------------------------
-- TILE 3 - Komposisi produk berdasarkan APE
-- Tipe: donut chart  |  Ukuran: 4 kolom x 4 baris
-- label = PRODUCT_FAMILY, value = APE_MILIAR
-- -----------------------------------------------------------------------------
SELECT PRODUCT_FAMILY                           AS "PRODUCT_FAMILY",
       ROUND(SUM(ANNUAL_PREMIUM) / 1e9, 1)      AS "APE_MILIAR"
FROM   NLA_HOL.ANALYTICS.V_POLICY_360
WHERE  POLICY_STATUS = 'INFORCE'
  AND  {{ filter('channel') }}
  AND  {{ filter('province') }}
GROUP BY 1
ORDER BY 2 DESC;

-- -----------------------------------------------------------------------------
-- TILE 4 - Bisnis baru per kanal per bulan
-- Tipe: stacked bar chart  |  Ukuran: 6 kolom x 4 baris
-- x = BULAN, y = POLIS_BARU, series = KANAL
-- -----------------------------------------------------------------------------
SELECT TO_CHAR(issue_month, 'YYYY-MM')          AS "BULAN",
       DISTRIBUTION_CHANNEL                     AS "KANAL",
       COUNT(*)                                 AS "POLIS_BARU"
FROM   NLA_HOL.ANALYTICS.V_POLICY_360
WHERE  issue_month >= DATEADD(month, -12,
           DATE_TRUNC('month', (SELECT MAX(ISSUE_DATE) FROM NLA_HOL.RAW.POLICIES)))
  AND  {{ filter('province') }}
  AND  {{ filter('product_family') }}
GROUP BY 1, 2
ORDER BY 1, 2;

-- -----------------------------------------------------------------------------
-- TILE 5 - Lapse rate per tahun polis
-- Tipe: bar chart dengan reference line di 15 (ambang batas SOP kepatuhan)
-- Ukuran: 6 kolom x 4 baris
-- -----------------------------------------------------------------------------
SELECT POLICY_YEAR                              AS "TAHUN_POLIS",
       ROUND(AVG(LAPSED_NEXT_12M) * 100, 1)     AS "LAPSE_RATE_PCT",
       COUNT(*)                                 AS "JUMLAH_POLIS"
FROM   NLA_HOL.ANALYTICS.V_POLICY_360
WHERE  POLICY_YEAR <= 8
  AND  {{ filter('channel') }}
  AND  {{ filter('province') }}
  AND  {{ filter('product_family') }}
GROUP BY 1
ORDER BY 1;

-- -----------------------------------------------------------------------------
-- TILE 6 - Daftar kerja retensi: 30 polis paling berisiko
-- Tipe: table  |  Ukuran: 12 kolom x 5 baris
--
-- Tile ini memakai output MODEL MACHINE LEARNING dari Modul 2. Kalau notebook
-- Modul 2 belum dijalankan, tabelnya kosong dan tile akan kosong juga.
-- -----------------------------------------------------------------------------
SELECT s.POLICY_ID                              AS "Nomor Polis",
       v.CUSTOMER_NAME                          AS "Nasabah",
       v.PRODUCT_NAME                           AS "Produk",
       v.DISTRIBUTION_CHANNEL                   AS "Kanal",
       v.PROVINCE                               AS "Provinsi",
       ROUND(v.ANNUAL_PREMIUM / 1e6, 1)         AS "Premi (juta Rp)",
       ROUND(v.avg_days_late, 1)                AS "Rata-rata Hari Terlambat",
       v.surrender_signals                      AS "Sinyal Surrender",
       ROUND(s.LAPSE_PROBABILITY * 100, 1)      AS "Probabilitas Lapse (%)",
       s.RISK_BAND                              AS "Band Risiko"
FROM        NLA_HOL.ANALYTICS.LAPSE_RISK_SCORES s
JOIN        NLA_HOL.ANALYTICS.V_POLICY_360      v ON v.POLICY_ID = s.POLICY_ID
WHERE  {{ filter('channel') }}
  AND  {{ filter('province') }}
  AND  {{ filter('product_family') }}
ORDER BY s.LAPSE_PROBABILITY DESC
LIMIT 30;

-- -----------------------------------------------------------------------------
-- TILE 7 - Markdown header (tanpa SQL)
-- Tipe: markdown  |  Ukuran: 12 kolom x 1 baris
-- -----------------------------------------------------------------------------
-- # Nusantara Life Assurance - Portfolio Overview
-- Persistency, produksi premi, dan risiko lapse. Angka pada tile bertanda ML
-- berasal dari model NLA_LAPSE_MODEL versi V2.

-- =============================================================================
-- DEFINISI FILTER
-- =============================================================================
-- Buat tiga filter berikut lewat panel Filters di Workspaces:
--
-- 1. channel
--    Tipe        : string
--    Mode        : multi-select
--    Sumber nilai: column -> NLA_HOL.ANALYTICS.V_POLICY_360.DISTRIBUTION_CHANNEL
--    Placeholder : {{ filter('channel') }}
--
-- 2. province
--    Tipe        : string
--    Mode        : multi-select
--    Sumber nilai: column -> NLA_HOL.ANALYTICS.V_POLICY_360.PROVINCE
--    Placeholder : {{ filter('province') }}
--
-- 3. product_family
--    Tipe        : string
--    Mode        : multi-select
--    Sumber nilai: static -> UNIT_LINK, ENDOWMENT, TERM_LIFE, HEALTH_RIDER, CI_RIDER
--    Placeholder : {{ filter('product_family') }}
--
-- CATATAN: nama filter bersifat case-sensitive. {{ filter('Channel') }} BUKAN
-- placeholder yang sama dengan {{ filter('channel') }}.
