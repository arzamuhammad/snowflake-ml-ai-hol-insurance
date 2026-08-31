-- =============================================================================
-- Nusantara Life Assurance - Snowflake ML & AI HoL
-- 04_cortex_search.sql  |  Modul 4a - Dokumen PDF menjadi knowledge base
-- =============================================================================
-- Pipeline yang dibangun:
--
--   PDF di stage
--     -> AI_PARSE_DOCUMENT (LAYOUT mode)   : PDF menjadi Markdown
--     -> SPLIT_TEXT_RECURSIVE_CHARACTER    : Markdown menjadi chunk
--     -> CREATE CORTEX SEARCH SERVICE      : chunk menjadi indeks pencarian
--
-- Kenapa perlu chunking? LLM punya batas context window, dan pencarian yang
-- akurat butuh potongan yang cukup kecil agar spesifik namun cukup besar agar
-- tetap bermakna. SPLIT_TEXT_RECURSIVE_CHARACTER memotong pada batas struktur
-- (heading, paragraf) bukan di tengah kalimat.
--
-- Estimasi waktu: 12 menit
-- =============================================================================

USE ROLE ACCOUNTADMIN;
USE WAREHOUSE NLA_HOL_WH;
USE DATABASE NLA_HOL;
USE SCHEMA AI;

-- -----------------------------------------------------------------------------
-- 1. Lihat dokumen apa saja yang tersedia
-- -----------------------------------------------------------------------------
-- Directory table membuat stage bisa di-query seperti tabel biasa.
SELECT RELATIVE_PATH,
       ROUND(SIZE / 1024, 1) AS size_kb,
       LAST_MODIFIED
FROM   DIRECTORY(@RAW.NLA_DOC_STAGE)
ORDER BY RELATIVE_PATH;

-- -----------------------------------------------------------------------------
-- 2. Uji AI_PARSE_DOCUMENT pada satu dokumen dulu
-- -----------------------------------------------------------------------------
-- Selalu uji satu file sebelum memproses seluruh koleksi. Parsing berbiaya
-- per halaman, jadi kesalahan pada 1.000 dokumen itu mahal.
--
-- LAYOUT mode mengembalikan Markdown lengkap dengan struktur tabel - inilah
-- yang kita inginkan untuk dokumen asuransi yang penuh tabel manfaat.
SELECT AI_PARSE_DOCUMENT(
           TO_FILE('@RAW.NLA_DOC_STAGE', 'docs/NLA_Product_Brochure.pdf'),
           {'mode': 'LAYOUT', 'page_split': TRUE}
       ) AS parsed;

-- Perhatikan strukturnya: {"metadata": {...}, "pages": [{"content": "...", "index": 0}, ...]}
-- Tabel pada PDF muncul sebagai tabel Markdown, bukan teks acak.

-- -----------------------------------------------------------------------------
-- 3. Parse seluruh dokumen
-- -----------------------------------------------------------------------------
-- Satu baris per HALAMAN, bukan per dokumen. Ini penting: nanti kita bisa
-- menyebut nomor halaman pada sitasi.

CREATE OR REPLACE TABLE DOC_PAGES AS
WITH parsed AS (
    SELECT RELATIVE_PATH,
           AI_PARSE_DOCUMENT(
               TO_FILE('@RAW.NLA_DOC_STAGE', RELATIVE_PATH),
               {'mode': 'LAYOUT', 'page_split': TRUE}
           ) AS result
    FROM   DIRECTORY(@RAW.NLA_DOC_STAGE)
    WHERE  RELATIVE_PATH ILIKE '%.pdf'
)
SELECT RELATIVE_PATH                                       AS file_path,
       REGEXP_REPLACE(SPLIT_PART(RELATIVE_PATH, '/', -1),
                      '\\.pdf$', '')                        AS doc_id,
       p.value:index::INT + 1                              AS page_number,
       p.value:content::STRING                             AS page_content,
       result:metadata:pageCount::INT                      AS total_pages
FROM   parsed,
       LATERAL FLATTEN(input => result:pages) p;

SELECT doc_id, COUNT(*) AS pages, SUM(LENGTH(page_content)) AS total_chars
FROM   DOC_PAGES
GROUP BY 1
ORDER BY 1;

-- -----------------------------------------------------------------------------
-- 4. Tambahkan metadata bisnis
-- -----------------------------------------------------------------------------
-- Judul dan tipe dokumen yang bisa dibaca manusia. Ini akan menjadi ATTRIBUTES
-- pada search service, sehingga agent bisa memfilter dan menyebut sumber.

CREATE OR REPLACE TABLE DOC_CATALOG (
    doc_id      STRING,
    doc_title   STRING,
    doc_type    STRING,
    doc_version STRING,
    audience    STRING
);

INSERT INTO DOC_CATALOG VALUES
    ('NLA_Product_Brochure',           'Brosur Produk dan Ketentuan Premi',
     'PRODUK',      'v4.2', 'Tenaga pemasar dan internal'),
    ('NLA_Claims_Handbook',            'Panduan Penanganan Klaim',
     'KLAIM',       'v6.0', 'Tim Klaim dan Customer Care'),
    ('NLA_Underwriting_Exclusions',    'Pedoman Underwriting dan Daftar Pengecualian',
     'UNDERWRITING','v3.5', 'Tim Underwriting dan Klaim'),
    ('NLA_Operational_Compliance_SOP', 'SOP Kepatuhan Operasional',
     'KEPATUHAN',   'v2.8', 'Seluruh unit kerja');

-- -----------------------------------------------------------------------------
-- 5. Chunking
-- -----------------------------------------------------------------------------
-- Parameter yang dipakai:
--   'markdown'  format, sehingga pemotongan menghormati heading dan tabel
--   1800        ukuran chunk dalam karakter
--   300         overlap, supaya kalimat yang terpotong tetap punya konteks di
--               chunk berikutnya
--
-- Rule of thumb: chunk 1.500-2.000 karakter dengan overlap 15-20 persen bekerja
-- baik untuk dokumen kebijakan. Chunk terlalu kecil kehilangan konteks, terlalu
-- besar membuat pencarian tidak presisi.

CREATE OR REPLACE TABLE DOC_CHUNKS AS
SELECT  p.doc_id,
        c.doc_title,
        c.doc_type,
        c.doc_version,
        p.page_number,
        ch.INDEX + 1                                        AS chunk_index,
        ch.VALUE::STRING                                    AS chunk_text,
        -- Header konteks yang ikut diindeks: sangat membantu recall karena
        -- pertanyaan pengguna sering memakai nama dokumen.
        c.doc_title || ' (' || c.doc_version || ') - halaman '
            || p.page_number || CHR(10) || CHR(10)
            || ch.VALUE::STRING                             AS searchable_text
FROM        DOC_PAGES p
JOIN        DOC_CATALOG c ON c.doc_id = p.doc_id,
LATERAL FLATTEN(input => SNOWFLAKE.CORTEX.SPLIT_TEXT_RECURSIVE_CHARACTER(
            p.page_content, 'markdown', 1800, 300)) ch
WHERE       LENGTH(TRIM(ch.VALUE::STRING)) > 50;   -- buang chunk sisa yang tidak bermakna

SELECT doc_type,
       COUNT(*)                        AS chunks,
       ROUND(AVG(LENGTH(chunk_text)))  AS avg_chunk_chars,
       MIN(LENGTH(chunk_text))         AS min_chars,
       MAX(LENGTH(chunk_text))         AS max_chars
FROM   DOC_CHUNKS
GROUP BY 1
ORDER BY 1;

-- Intip satu chunk untuk memastikan hasilnya masuk akal
SELECT doc_title, page_number, chunk_index, chunk_text
FROM   DOC_CHUNKS
WHERE  chunk_text ILIKE '%masa tenggang%'
LIMIT 2;

-- -----------------------------------------------------------------------------
-- 6. Cortex Search Service
-- -----------------------------------------------------------------------------
-- Search service mengelola embedding, indeks vektor, DAN pencarian keyword
-- (hybrid search) secara otomatis. Tidak ada vector database terpisah yang
-- harus dikelola.
--
-- ATTRIBUTES adalah kolom yang bisa dipakai memfilter hasil pencarian.
-- TARGET_LAG mengatur seberapa sering indeks disegarkan saat data berubah.

CREATE OR REPLACE CORTEX SEARCH SERVICE NLA_DOC_SEARCH
    ON          searchable_text
    ATTRIBUTES  doc_id, doc_title, doc_type, doc_version, page_number
    WAREHOUSE = NLA_HOL_WH
    TARGET_LAG = '1 hour'
    COMMENT = 'Knowledge base dokumen kebijakan, klaim, underwriting, dan kepatuhan NLA'
    AS
    SELECT searchable_text,
           doc_id,
           doc_title,
           doc_type,
           doc_version,
           page_number,
           chunk_text
    FROM   DOC_CHUNKS;

SHOW CORTEX SEARCH SERVICES IN SCHEMA AI;

-- -----------------------------------------------------------------------------
-- 7. Uji pencarian
-- -----------------------------------------------------------------------------
-- Indeks butuh waktu sesaat untuk terbentuk. Jika query pertama mengembalikan
-- hasil kosong, tunggu 30-60 detik lalu ulangi.

-- Uji 1: pertanyaan operasional harian
SELECT PARSE_JSON(
    SNOWFLAKE.CORTEX.SEARCH_PREVIEW(
        'NLA_HOL.AI.NLA_DOC_SEARCH',
        '{"query": "berapa lama masa tenggang pembayaran premi",
          "columns": ["doc_title", "page_number", "chunk_text"],
          "limit": 3}'
    )
):results AS hasil;

-- Uji 2: pertanyaan pengecualian - jawabannya HANYA ada di dokumen underwriting
SELECT PARSE_JSON(
    SNOWFLAKE.CORTEX.SEARCH_PREVIEW(
        'NLA_HOL.AI.NLA_DOC_SEARCH',
        '{"query": "apakah kondisi pre-existing ditanggung pada tahun pertama polis",
          "columns": ["doc_title", "page_number", "chunk_text"],
          "limit": 3}'
    )
):results AS hasil;

-- Uji 3: dengan filter atribut - batasi hanya ke dokumen klaim
SELECT PARSE_JSON(
    SNOWFLAKE.CORTEX.SEARCH_PREVIEW(
        'NLA_HOL.AI.NLA_DOC_SEARCH',
        '{"query": "dokumen apa saja yang wajib dilampirkan",
          "columns": ["doc_title", "page_number", "chunk_text"],
          "filter": {"@eq": {"doc_type": "KLAIM"}},
          "limit": 3}'
    )
):results AS hasil;

-- -----------------------------------------------------------------------------
-- Yang baru saja terjadi
-- -----------------------------------------------------------------------------
-- Empat PDF berubah menjadi knowledge base yang bisa dicari secara semantik,
-- tanpa:
--   - menyalin dokumen ke sistem lain
--   - mengelola vector database
--   - menulis kode embedding
--   - membangun API pencarian
--
-- Dokumen tetap berada di stage Snowflake, di bawah RBAC yang sama dengan data
-- lain. Ini titik yang layak ditekankan untuk tim kepatuhan.
--
-- Lanjut ke 05_semantic_view.sql
