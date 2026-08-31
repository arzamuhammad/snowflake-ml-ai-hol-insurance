-- =============================================================================
-- Nusantara Life Assurance - Snowflake ML & AI HoL
-- 05_semantic_view.sql  |  Modul 4b - Semantic View untuk Cortex Analyst
-- =============================================================================
-- Semantic View adalah lapisan yang mengubah "tabel" menjadi "bahasa bisnis".
--
-- Tanpa semantic view, LLM harus menebak: apa itu APE? kolom mana yang berisi
-- premi? bagaimana POLICIES di-join ke CLAIMS? apakah "lapse rate" itu rata-rata
-- atau jumlah? Tebakan menghasilkan SQL yang salah tapi terlihat benar - risiko
-- terbesar dalam text-to-SQL.
--
-- Dengan semantic view, definisi metrik ditetapkan SEKALI oleh tim data, lalu
-- dipakai konsisten oleh Cortex Analyst, dashboard, dan siapa pun yang bertanya.
--
-- Estimasi waktu: 10 menit
-- =============================================================================

USE ROLE ACCOUNTADMIN;
USE WAREHOUSE NLA_HOL_WH;
USE DATABASE NLA_HOL;
USE SCHEMA ANALYTICS;

-- -----------------------------------------------------------------------------
-- 1. Pastikan tabel output ML tersedia
-- -----------------------------------------------------------------------------
-- LAPSE_RISK_SCORES dihasilkan oleh notebook Modul 2. Statement di bawah membuat
-- struktur kosong bila notebook belum dijalankan, sehingga semantic view tetap
-- bisa dibuat. Kalau notebook sudah dijalankan, tabelnya tidak akan disentuh.

CREATE TABLE IF NOT EXISTS ANALYTICS.LAPSE_RISK_SCORES (
    POLICY_ID         STRING,
    CUSTOMER_ID       STRING,
    LAPSE_PROBABILITY FLOAT,
    RISK_BAND         STRING,
    SCORED_AT         TIMESTAMP_LTZ,
    MODEL_VERSION     STRING
);

SELECT COUNT(*) AS scored_policies FROM ANALYTICS.LAPSE_RISK_SCORES;

-- -----------------------------------------------------------------------------
-- 2. Semantic view
-- -----------------------------------------------------------------------------
-- Urutan klausa WAJIB: TABLES, RELATIONSHIPS, FACTS, DIMENSIONS, METRICS.
--
-- Sinonim Bahasa Indonesia sangat penting di sini. Pengguna NLA akan bertanya
-- "berapa premi" bukan "what is the annual premium", dan "polis lapse" bukan
-- "lapsed policies".

CREATE OR REPLACE SEMANTIC VIEW NLA_PORTFOLIO_SV

    TABLES (
        policies AS NLA_HOL.RAW.POLICIES
            PRIMARY KEY (POLICY_ID)
            WITH SYNONYMS ('polis', 'kontrak asuransi', 'portofolio polis')
            COMMENT = 'Satu baris per polis asuransi jiwa NLA',

        customers AS NLA_HOL.RAW.CUSTOMERS
            PRIMARY KEY (CUSTOMER_ID)
            WITH SYNONYMS ('nasabah', 'pemegang polis', 'tertanggung', 'pelanggan')
            COMMENT = 'Data demografi nasabah',

        products AS NLA_HOL.RAW.PRODUCTS
            PRIMARY KEY (PRODUCT_CODE)
            WITH SYNONYMS ('produk', 'jenis produk', 'produk asuransi')
            COMMENT = 'Dimensi produk asuransi',

        agents AS NLA_HOL.RAW.AGENTS
            PRIMARY KEY (AGENT_ID)
            WITH SYNONYMS ('agen', 'tenaga pemasar', 'marketing')
            COMMENT = 'Agen dan cabang bank partner',

        claims AS NLA_HOL.RAW.CLAIMS
            PRIMARY KEY (CLAIM_ID)
            WITH SYNONYMS ('klaim', 'pengajuan klaim', 'claim')
            COMMENT = 'Pengajuan klaim beserta keputusan dan nilainya',

        payments AS NLA_HOL.RAW.PREMIUM_PAYMENTS
            UNIQUE (POLICY_ID, INSTALMENT_SEQ)
            WITH SYNONYMS ('pembayaran premi', 'tagihan premi', 'setoran premi')
            COMMENT = 'Riwayat tagihan dan pembayaran premi per instalmen',

        risk_scores AS NLA_HOL.ANALYTICS.LAPSE_RISK_SCORES
            PRIMARY KEY (POLICY_ID)
            WITH SYNONYMS ('skor risiko lapse', 'prediksi lapse', 'hasil model ML')
            COMMENT = 'Output model machine learning: probabilitas lapse per polis'
    )

    RELATIONSHIPS (
        policies_to_customers AS policies (CUSTOMER_ID)  REFERENCES customers,
        policies_to_products  AS policies (PRODUCT_CODE) REFERENCES products,
        policies_to_agents    AS policies (AGENT_ID)     REFERENCES agents,
        claims_to_policies    AS claims   (POLICY_ID)    REFERENCES policies,
        payments_to_policies  AS payments (POLICY_ID)    REFERENCES policies,
        scores_to_policies    AS risk_scores (POLICY_ID) REFERENCES policies
    )

    FACTS (
        policies.f_annual_premium AS policies.ANNUAL_PREMIUM
            COMMENT = 'Premi tahunan polis dalam Rupiah',
        policies.f_sum_assured AS policies.SUM_ASSURED
            COMMENT = 'Uang pertanggungan dalam Rupiah',
        policies.f_is_lapsed AS policies.LAPSED_NEXT_12M
            COMMENT = 'Penanda 1 jika polis lapse dalam 12 bulan ke depan',
        policies.f_is_inforce AS IFF(policies.POLICY_STATUS = 'INFORCE', 1, 0)
            COMMENT = 'Penanda 1 jika polis masih aktif',
        claims.f_incurred_amount AS claims.INCURRED_AMOUNT
            COMMENT = 'Nilai klaim yang timbul dalam Rupiah',
        claims.f_paid_amount AS claims.PAID_AMOUNT
            COMMENT = 'Nilai klaim yang dibayarkan dalam Rupiah',
        claims.f_is_approved AS IFF(claims.CLAIM_DECISION = 'APPROVED', 1, 0)
            COMMENT = 'Penanda 1 jika klaim disetujui',
        claims.f_settlement_days AS DATEDIFF(day, claims.NOTIFICATION_DATE, claims.SETTLEMENT_DATE)
            COMMENT = 'Jumlah hari dari pelaporan sampai pembayaran klaim',
        payments.f_days_late AS payments.DAYS_LATE
            COMMENT = 'Jumlah hari keterlambatan pembayaran premi',
        payments.f_is_late AS IFF(payments.PAYMENT_STATUS <> 'PAID_ON_TIME', 1, 0)
            COMMENT = 'Penanda 1 jika pembayaran tidak tepat waktu',
        payments.f_amount_paid AS payments.AMOUNT_PAID
            COMMENT = 'Nominal premi yang benar-benar diterima dalam Rupiah',
        risk_scores.f_lapse_probability AS risk_scores.LAPSE_PROBABILITY
            COMMENT = 'Probabilitas lapse hasil model, rentang 0 sampai 1'
    )

    DIMENSIONS (
        -- Polis
        policies.distribution_channel AS policies.DISTRIBUTION_CHANNEL
            WITH SYNONYMS = ('kanal', 'kanal distribusi', 'channel', 'jalur penjualan')
            COMMENT = 'Kanal penjualan: BANCA_BRANCH, TELEMARKETING, atau DIGITAL',
        policies.policy_status AS policies.POLICY_STATUS
            WITH SYNONYMS = ('status polis', 'status')
            COMMENT = 'Status polis: INFORCE, LAPSED, atau MATURED',
        policies.policy_year AS policies.POLICY_YEAR
            WITH SYNONYMS = ('tahun polis', 'usia polis', 'durasi polis')
            COMMENT = 'Tahun polis berjalan, 1 berarti polis tahun pertama',
        policies.payment_mode AS policies.PAYMENT_MODE
            WITH SYNONYMS = ('frekuensi pembayaran', 'cara bayar', 'mode pembayaran')
            COMMENT = 'Frekuensi pembayaran premi: MONTHLY sampai ANNUAL',
        policies.payment_method AS policies.PAYMENT_METHOD
            WITH SYNONYMS = ('metode pembayaran', 'sarana bayar')
            COMMENT = 'Metode pembayaran: autodebit, virtual account, atau counter teller',
        policies.is_autodebit AS IFF(policies.PAYMENT_METHOD IN ('AUTODEBIT_SAVINGS', 'AUTODEBIT_CARD'),
                                     'AUTODEBIT', 'NON_AUTODEBIT')
            WITH SYNONYMS = ('autodebit', 'pakai autodebit')
            COMMENT = 'Apakah premi ditarik otomatis',
        policies.rider_count AS policies.RIDER_COUNT
            WITH SYNONYMS = ('jumlah rider', 'manfaat tambahan')
            COMMENT = 'Jumlah rider yang dilekatkan pada polis',
        policies.issue_date AS policies.ISSUE_DATE
            WITH SYNONYMS = ('tanggal terbit', 'tanggal polis', 'tanggal penerbitan')
            COMMENT = 'Tanggal polis diterbitkan',
        policies.issue_month AS DATE_TRUNC('month', policies.ISSUE_DATE)
            WITH SYNONYMS = ('bulan terbit', 'bulan penerbitan', 'per bulan')
            COMMENT = 'Bulan penerbitan polis, untuk analisis tren bulanan',
        policies.issue_year AS YEAR(policies.ISSUE_DATE)
            WITH SYNONYMS = ('tahun terbit', 'tahun penerbitan')
            COMMENT = 'Tahun penerbitan polis',
        policies.age_at_issue AS policies.AGE_AT_ISSUE
            WITH SYNONYMS = ('usia saat terbit', 'umur masuk')
            COMMENT = 'Usia tertanggung saat polis diterbitkan',

        -- Nasabah
        customers.province AS customers.PROVINCE
            WITH SYNONYMS = ('provinsi', 'wilayah', 'daerah')
            COMMENT = 'Provinsi domisili nasabah',
        customers.city AS customers.CITY
            WITH SYNONYMS = ('kota', 'kabupaten')
            COMMENT = 'Kota domisili nasabah',
        customers.gender AS customers.GENDER
            WITH SYNONYMS = ('jenis kelamin', 'gender')
            COMMENT = 'Jenis kelamin nasabah: M atau F',
        customers.age_band AS CASE
                WHEN customers.AGE < 30 THEN '18-29'
                WHEN customers.AGE < 40 THEN '30-39'
                WHEN customers.AGE < 50 THEN '40-49'
                WHEN customers.AGE < 60 THEN '50-59'
                ELSE '60+' END
            WITH SYNONYMS = ('kelompok usia', 'rentang umur', 'segmen usia')
            COMMENT = 'Kelompok usia nasabah',
        customers.bank_segment AS customers.BANK_SEGMENT
            WITH SYNONYMS = ('segmen bank', 'segmen nasabah', 'tier nasabah')
            COMMENT = 'Segmen perbankan: MASS, MASS_AFFLUENT, PRIORITY, PRIVATE',
        customers.income_band AS customers.INCOME_BAND
            WITH SYNONYMS = ('rentang penghasilan', 'kelas penghasilan')
            COMMENT = 'Rentang penghasilan bulanan nasabah',
        customers.occupation_class AS customers.OCCUPATION_CLASS
            WITH SYNONYMS = ('kelas pekerjaan', 'kelas risiko pekerjaan')
            COMMENT = 'Kelas risiko pekerjaan 1 sampai 4',

        -- Produk
        products.product_name AS products.PRODUCT_NAME
            WITH SYNONYMS = ('nama produk', 'produk')
            COMMENT = 'Nama produk asuransi',
        products.product_family AS products.PRODUCT_FAMILY
            WITH SYNONYMS = ('jenis produk', 'kategori produk', 'lini produk')
            COMMENT = 'Kategori produk: UNIT_LINK, ENDOWMENT, TERM_LIFE, HEALTH_RIDER, CI_RIDER',

        -- Agen
        agents.agent_name AS agents.AGENT_NAME
            WITH SYNONYMS = ('nama agen', 'agen')
            COMMENT = 'Nama agen pemasar',
        agents.branch_province AS agents.BRANCH_PROVINCE
            WITH SYNONYMS = ('provinsi cabang', 'wilayah cabang')
            COMMENT = 'Provinsi cabang bank partner',
        agents.bank_branch_code AS agents.BANK_BRANCH_CODE
            WITH SYNONYMS = ('kode cabang', 'cabang')
            COMMENT = 'Kode cabang bank partner',
        agents.agent_tier AS agents.PERFORMANCE_TIER
            WITH SYNONYMS = ('tier agen', 'peringkat agen', 'kinerja agen')
            COMMENT = 'Tier kinerja agen: PLATINUM, GOLD, SILVER, BRONZE',

        -- Klaim
        claims.claim_type AS claims.CLAIM_TYPE
            WITH SYNONYMS = ('jenis klaim', 'tipe klaim')
            COMMENT = 'Jenis klaim: HOSPITAL, SURGERY, CRITICAL_ILLNESS, DEATH, ACCIDENT',
        claims.diagnosis_group AS claims.DIAGNOSIS_GROUP
            WITH SYNONYMS = ('diagnosis', 'kelompok diagnosa', 'penyakit')
            COMMENT = 'Kelompok diagnosis klaim',
        claims.hospital_tier AS claims.HOSPITAL_TIER
            WITH SYNONYMS = ('tier rumah sakit', 'kelas rumah sakit')
            COMMENT = 'Tier rumah sakit tempat perawatan',
        claims.claim_decision AS claims.CLAIM_DECISION
            WITH SYNONYMS = ('keputusan klaim', 'status klaim')
            COMMENT = 'Keputusan klaim: APPROVED, DECLINED, atau PENDING',
        claims.notification_date AS claims.NOTIFICATION_DATE
            WITH SYNONYMS = ('tanggal lapor klaim', 'tanggal pengajuan klaim')
            COMMENT = 'Tanggal klaim dilaporkan',
        claims.claim_month AS DATE_TRUNC('month', claims.NOTIFICATION_DATE)
            WITH SYNONYMS = ('bulan klaim', 'periode klaim')
            COMMENT = 'Bulan pelaporan klaim',
        claims.is_cashless AS IFF(claims.IS_CASHLESS, 'CASHLESS', 'REIMBURSEMENT')
            WITH SYNONYMS = ('cashless', 'reimbursement', 'cara klaim')
            COMMENT = 'Mekanisme klaim: cashless atau reimbursement',

        -- Pembayaran
        payments.payment_status AS payments.PAYMENT_STATUS
            WITH SYNONYMS = ('status pembayaran', 'status bayar')
            COMMENT = 'Status pembayaran: PAID_ON_TIME, PAID_IN_GRACE, PAID_LATE, UNPAID',
        payments.due_month AS DATE_TRUNC('month', payments.DUE_DATE)
            WITH SYNONYMS = ('bulan jatuh tempo', 'periode tagihan')
            COMMENT = 'Bulan jatuh tempo tagihan premi',

        -- Skor risiko ML
        risk_scores.risk_band AS risk_scores.RISK_BAND
            WITH SYNONYMS = ('band risiko', 'kategori risiko', 'tingkat risiko lapse')
            COMMENT = 'Kategori risiko lapse hasil model: HIGH, MEDIUM, LOW',
        risk_scores.model_version AS risk_scores.MODEL_VERSION
            WITH SYNONYMS = ('versi model')
            COMMENT = 'Versi model machine learning yang menghasilkan skor'
    )

    METRICS (
        -- Portofolio
        policies.policy_count AS COUNT(policies.POLICY_ID)
            WITH SYNONYMS = ('jumlah polis', 'banyaknya polis', 'total polis')
            COMMENT = 'Jumlah polis',
        policies.active_policy_count AS SUM(policies.f_is_inforce)
            WITH SYNONYMS = ('polis aktif', 'jumlah polis aktif', 'polis inforce')
            COMMENT = 'Jumlah polis yang masih aktif',
        policies.total_ape AS SUM(policies.f_annual_premium)
            WITH SYNONYMS = ('total premi', 'APE', 'annualised premium equivalent',
                             'pendapatan premi', 'total premi tahunan')
            COMMENT = 'Total premi tahunan (APE) dalam Rupiah',
        policies.avg_annual_premium AS AVG(policies.f_annual_premium)
            WITH SYNONYMS = ('premi rata-rata', 'rata-rata premi')
            COMMENT = 'Premi tahunan rata-rata per polis dalam Rupiah',
        policies.total_sum_assured AS SUM(policies.f_sum_assured)
            WITH SYNONYMS = ('total uang pertanggungan', 'total UP', 'total exposure')
            COMMENT = 'Total uang pertanggungan dalam Rupiah',
        policies.avg_sum_assured AS AVG(policies.f_sum_assured)
            WITH SYNONYMS = ('rata-rata uang pertanggungan', 'rata-rata UP')
            COMMENT = 'Uang pertanggungan rata-rata per polis',
        policies.lapsed_policy_count AS SUM(policies.f_is_lapsed)
            WITH SYNONYMS = ('jumlah polis lapse', 'polis lapse')
            COMMENT = 'Jumlah polis yang lapse dalam 12 bulan ke depan',
        policies.lapse_rate AS AVG(policies.f_is_lapsed) * 100
            WITH SYNONYMS = ('lapse rate', 'tingkat lapse', 'rasio lapse',
                             'persentase lapse')
            COMMENT = 'Persentase polis yang lapse dalam 12 bulan ke depan',
        policies.persistency_rate AS (1 - AVG(policies.f_is_lapsed)) * 100
            WITH SYNONYMS = ('persistency', 'tingkat persistensi', 'retensi polis')
            COMMENT = 'Persentase polis yang bertahan, kebalikan dari lapse rate',
        policies.ape_at_risk AS SUM(policies.f_annual_premium * policies.f_is_lapsed)
            WITH SYNONYMS = ('premi berisiko', 'APE at risk', 'potensi kehilangan premi')
            COMMENT = 'Total premi tahunan pada polis yang berisiko lapse',

        -- Klaim
        claims.claim_count AS COUNT(claims.CLAIM_ID)
            WITH SYNONYMS = ('jumlah klaim', 'banyaknya klaim', 'total klaim')
            COMMENT = 'Jumlah pengajuan klaim',
        claims.approved_claim_count AS SUM(claims.f_is_approved)
            WITH SYNONYMS = ('klaim disetujui', 'jumlah klaim approved')
            COMMENT = 'Jumlah klaim yang disetujui',
        claims.total_incurred AS SUM(claims.f_incurred_amount)
            WITH SYNONYMS = ('total nilai klaim', 'total incurred', 'beban klaim')
            COMMENT = 'Total nilai klaim yang timbul dalam Rupiah',
        claims.total_claim_paid AS SUM(claims.f_paid_amount)
            WITH SYNONYMS = ('total klaim dibayar', 'klaim dibayarkan', 'total pembayaran klaim')
            COMMENT = 'Total klaim yang dibayarkan dalam Rupiah',
        claims.avg_claim_paid AS AVG(claims.f_paid_amount)
            WITH SYNONYMS = ('rata-rata klaim', 'nilai klaim rata-rata', 'severity klaim')
            COMMENT = 'Nilai klaim rata-rata yang dibayarkan',
        claims.claim_approval_rate AS AVG(claims.f_is_approved) * 100
            WITH SYNONYMS = ('tingkat persetujuan klaim', 'approval rate klaim')
            COMMENT = 'Persentase klaim yang disetujui',
        claims.avg_settlement_days AS AVG(claims.f_settlement_days)
            WITH SYNONYMS = ('rata-rata hari penyelesaian klaim', 'SLA klaim aktual',
                             'lama proses klaim')
            COMMENT = 'Rata-rata jumlah hari dari pelaporan sampai pembayaran klaim',

        -- Pembayaran premi
        payments.instalment_count AS COUNT(payments.INSTALMENT_SEQ)
            WITH SYNONYMS = ('jumlah tagihan', 'jumlah instalmen')
            COMMENT = 'Jumlah instalmen premi yang ditagihkan',
        payments.avg_days_late AS AVG(payments.f_days_late)
            WITH SYNONYMS = ('rata-rata keterlambatan', 'rata-rata hari terlambat')
            COMMENT = 'Rata-rata jumlah hari keterlambatan pembayaran premi',
        payments.late_payment_rate AS AVG(payments.f_is_late) * 100
            WITH SYNONYMS = ('tingkat keterlambatan', 'persentase bayar terlambat')
            COMMENT = 'Persentase pembayaran premi yang tidak tepat waktu',
        payments.total_premium_collected AS SUM(payments.f_amount_paid)
            WITH SYNONYMS = ('premi diterima', 'premi terkumpul', 'total premi masuk')
            COMMENT = 'Total premi yang benar-benar diterima secara kumulatif, dalam Rupiah',

        -- Skor risiko ML
        risk_scores.scored_policy_count AS COUNT(risk_scores.POLICY_ID)
            WITH SYNONYMS = ('jumlah polis yang diskor')
            COMMENT = 'Jumlah polis yang sudah diskor model',
        risk_scores.avg_lapse_probability AS AVG(risk_scores.f_lapse_probability)
            WITH SYNONYMS = ('rata-rata probabilitas lapse', 'rata-rata skor risiko')
            COMMENT = 'Probabilitas lapse rata-rata hasil model',

        -- Metrik turunan yang menggabungkan dua tabel
        claim_ratio AS DIV0(claims.total_claim_paid, payments.total_premium_collected) * 100
            WITH SYNONYMS = ('claim ratio', 'rasio klaim', 'loss ratio', 'rasio kerugian')
            COMMENT = 'Rasio klaim dibayarkan terhadap premi yang diterima secara kumulatif, dalam persen. Memakai premi diterima dan bukan APE satu tahun, agar pembilang dan penyebut mencakup periode yang sama.',
        claim_frequency AS DIV0(claims.claim_count, policies.policy_count) * 100
            WITH SYNONYMS = ('frekuensi klaim', 'claim frequency')
            COMMENT = 'Jumlah klaim per 100 polis'
    )

    COMMENT = 'Semantic view portofolio Nusantara Life Assurance: polis, nasabah, produk, agen, klaim, pembayaran premi, dan skor risiko lapse dari model ML'

    AI_SQL_GENERATION 'Nilai moneter berada dalam Rupiah. Untuk angka besar, tampilkan dalam juta atau miliar Rupiah agar mudah dibaca dan sebutkan satuannya. Bulatkan semua persentase menjadi dua angka desimal. Untuk pertanyaan tren, urutkan hasil secara kronologis naik. Untuk pertanyaan peringkat tanpa jumlah yang disebutkan, batasi 10 baris teratas. Kecuali diminta lain, analisis portofolio memakai polis dengan status INFORCE.'

    AI_QUESTION_CATEGORIZATION 'Jika pertanyaan menyebut aturan polis, pengecualian, masa tunggu, prosedur klaim, dokumen yang wajib dilampirkan, atau ketentuan kepatuhan, pertanyaan itu TIDAK dapat dijawab dari data ini - arahkan ke pencarian dokumen. Jika pertanyaan menyebut nama nasabah tertentu, ingatkan bahwa data nasabah bersifat sensitif. Jika periode waktu tidak jelas, tanyakan periode mana yang dimaksud.';

-- -----------------------------------------------------------------------------
-- 3. Verifikasi struktur
-- -----------------------------------------------------------------------------
SHOW SEMANTIC VIEWS IN SCHEMA ANALYTICS;

DESCRIBE SEMANTIC VIEW NLA_PORTFOLIO_SV;

SHOW SEMANTIC METRICS IN NLA_PORTFOLIO_SV;

-- -----------------------------------------------------------------------------
-- 4. Uji query - inilah SQL yang akan dihasilkan Cortex Analyst
-- -----------------------------------------------------------------------------

-- Uji 1: lapse rate dan APE per kanal
SELECT *
FROM   SEMANTIC_VIEW(
           NLA_PORTFOLIO_SV
           METRICS    policies.policy_count,
                      policies.total_ape,
                      policies.lapse_rate
           DIMENSIONS policies.distribution_channel
       )
ORDER BY LAPSE_RATE DESC;

-- Uji 2: claim ratio per keluarga produk - metrik turunan lintas tabel
SELECT *
FROM   SEMANTIC_VIEW(
           NLA_PORTFOLIO_SV
           METRICS    payments.total_premium_collected,
                      claims.total_claim_paid,
                      claim_ratio
           DIMENSIONS products.product_family
       )
ORDER BY CLAIM_RATIO DESC;

-- Uji 3: severity klaim per tier rumah sakit
SELECT *
FROM   SEMANTIC_VIEW(
           NLA_PORTFOLIO_SV
           METRICS    claims.claim_count,
                      claims.avg_claim_paid,
                      claims.avg_settlement_days
           DIMENSIONS claims.hospital_tier
       )
WHERE  HOSPITAL_TIER IS NOT NULL
ORDER BY AVG_CLAIM_PAID DESC;

-- Uji 4: lapse rate per tahun polis - pola U yang dilihat di Modul 2
SELECT *
FROM   SEMANTIC_VIEW(
           NLA_PORTFOLIO_SV
           METRICS    policies.policy_count,
                      policies.lapse_rate,
                      policies.ape_at_risk
           DIMENSIONS policies.policy_year
       )
WHERE  POLICY_YEAR <= 8
ORDER BY POLICY_YEAR;

-- Uji 5: keterlambatan pembayaran per metode pembayaran
SELECT *
FROM   SEMANTIC_VIEW(
           NLA_PORTFOLIO_SV
           METRICS    payments.instalment_count,
                      payments.avg_days_late,
                      payments.late_payment_rate
           DIMENSIONS policies.payment_method
       )
ORDER BY LATE_PAYMENT_RATE DESC;

-- -----------------------------------------------------------------------------
-- Titik penting untuk audiens
-- -----------------------------------------------------------------------------
-- Perhatikan bahwa tidak ada satu pun JOIN yang ditulis pada kelima query di
-- atas. Relasi antar tabel didefinisikan sekali di semantic view, lalu Snowflake
-- yang menyusun join-nya - termasuk mencegah fanout yang menggandakan nilai
-- premi ketika satu polis punya banyak klaim.
--
-- Inilah yang membuat text-to-SQL bisa dipercaya: LLM tidak menebak join dan
-- tidak menebak definisi metrik.
--
-- Lanjut ke 06_cortex_agent.sql
