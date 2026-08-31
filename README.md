# Snowflake ML & AI Hands-on Lab — Nusantara Life Assurance

Hands-on Lab (HoL) 2,5 jam yang menunjukkan **seluruh siklus ML dan AI berjalan di dalam Snowflake** — tanpa memindahkan data, tanpa infrastruktur ML terpisah, tanpa lisensi BI tambahan.

Studi kasus: **Nusantara Life Assurance (NLA)**, perusahaan asuransi jiwa *bancassurance* fiktif (produk unit-link, endowment, term life, health rider; kanal bank branch, telemarketing, digital). Seluruh data dan dokumen di repo ini **100% sintetis**.

> Audiens: IT Engineer, Data Analyst, Data Scientist, dan tim Aktuaria.

---

## Dua use case ML

| Modul | Use case | Tipe | Kenapa relevan |
|---|---|---|---|
| **ML Part 1** (notebook) | **Policy Lapse Prediction** — polis mana yang berisiko lapse/surrender dalam 12 bulan | Binary classification | Aktuaria: persistency & reserve. Analyst: target retention campaign. DS: pipeline produksi lengkap |
| **ML Part 2** (CoCo prompting) | **Claim Severity Prediction** — estimasi *incurred amount* sebuah klaim | Regression | Aktuaria: loss reserving & pricing. IT: kecepatan delivery hanya dengan prompt |

Plus **NLA Assist**: chatbot internal berbasis Cortex Agent yang menggabungkan angka portofolio (Cortex Analyst) dan aturan polis/klaim dari dokumen PDF (Cortex Search).

---

## Arsitektur

```mermaid
flowchart LR
  GH[GitHub repo publik] -->|Workspace from Git, lewat UI| WS[Snowsight Workspace]
  WS -->|COPY FILES dari snow://workspace| ST[Stage NLA_RAW_STAGE / NLA_DOC_STAGE]
  ST -->|COPY INTO| RAW[(RAW tables)]
  RAW --> FS[Feature Store FeatureViews]
  FS --> ML1[ML1 Lapse model in Model Registry]
  RAW --> ML2[ML2 Claim severity via CoCo]
  ML1 --> SERVE[Batch scoring + SPCS service + Model Monitor]
  ST --> PARSE[AI_PARSE_DOCUMENT + SPLIT_TEXT_RECURSIVE_CHARACTER]
  PARSE --> CS[Cortex Search Service]
  RAW --> SV[Semantic View]
  CS --> AG[Cortex Agent NLA Assist]
  SV --> AG
  SERVE --> DASH[AI BI Dashboard]
```

---

## Agenda 2,5 jam

> **Baru pertama kali memakai Snowflake?** Mulai dari **[TUTORIAL.md](TUTORIAL.md)**.
> Isinya panduan langkah demi langkah lengkap dengan cara menjalankan SQL dan notebook,
> hasil yang seharusnya Anda lihat di setiap langkah, dan cara mengatasi error yang umum.
> Halaman ini hanya ringkasan agenda.

| Waktu | Modul | Aktivitas | File |
|---|---|---|---|
| 0:00–0:15 | **0. Workspace from GitHub** | Membuat Snowsight Workspace langsung dari repo ini | [MODULE0_WORKSPACE.md](MODULE0_WORKSPACE.md) |
| 0:15–0:35 | **1. Ingestion** | Setup, copy file dari Workspace → stage, `COPY INTO` tabel | [sql/00_setup.sql](sql/00_setup.sql), [sql/01_workspace_to_stage.sql](sql/01_workspace_to_stage.sql), [sql/02_copy_into_tables.sql](sql/02_copy_into_tables.sql) |
| 0:35–1:20 | **2. ML Part 1** | Feature engineering → Feature Store → training → evaluasi berchart → Registry/versioning → deploy batch + real-time → monitoring → inference | [notebooks/01_ml_lapse_prediction.ipynb](notebooks/01_ml_lapse_prediction.ipynb) |
| 1:20–1:35 | **3. ML Part 2 dengan CoCo** | Bangun model regresi hanya dengan 4 prompt | [module3_coco/PROMPTS.md](module3_coco/PROMPTS.md) |
| 1:35–1:40 | *Break* | | |
| 1:40–2:15 | **4. Cortex Agent** | Parse PDF → chunk → Cortex Search; Semantic View → Cortex Analyst; gabungkan jadi Cortex Agent | [sql/04_cortex_search.sql](sql/04_cortex_search.sql), [sql/05_semantic_view.sql](sql/05_semantic_view.sql), [sql/06_cortex_agent.sql](sql/06_cortex_agent.sql) |
| 2:15–2:30 | **5. AI BI Dashboard** *(demo)* | Membangun dashboard hanya dengan prompt | [dashboard/DASHBOARD_PROMPTS.md](dashboard/DASHBOARD_PROMPTS.md) |

Dokumen pendukung:
- **[TUTORIAL.md](TUTORIAL.md)** — panduan langkah demi langkah untuk yang baru mengenal Snowflake
- [FACILITATOR.md](FACILITATOR.md) — skrip fasilitator, checklist H-1, troubleshooting

---

## Prasyarat

**Akun Snowflake** (per peserta atau shared, dengan schema terpisah):

| Kebutuhan | Detail |
|---|---|
| Role | **`ACCOUNTADMIN`**. Seluruh materi memakai satu role agar workshop bebas hambatan privilege. Ini pilihan sadar untuk pelatihan — **bukan pola produksi**. Di lingkungan nyata gunakan role berjenjang dengan privilege minimum |
| Cortex | Cortex LLM functions aktif di region akun. `CORTEX_ENABLED_CROSS_REGION = 'ANY_REGION'` diperlukan di region tanpa model lokal (mis. Jakarta) |
| API integration | Satu API integration bertipe `git_https_api` yang prefiksnya mencakup repo ini. **External Access Integration tidak diperlukan** |
| Cortex Agent | Fitur `CREATE AGENT` tersedia (Snowflake Intelligence / Cowork) |
| Notebook | Snowsight **Workspaces → Notebook** dengan **Container Runtime** (CPU cukup) |
| SPCS *(opsional)* | Compute pool untuk real-time model serving. Cell terkait ditandai OPSIONAL dan default mati |
| Dashboards 2.0 *(opsional)* | Private preview — hanya diperlukan untuk Modul 5 (demo oleh fasilitator) |

**Peserta** hanya butuh browser. Tidak ada instalasi lokal.

---

## Struktur repo

```
data/     6 file Parquet + 1 CSV  — data portofolio NLA
docs/     4 PDF                   — brosur produk, panduan klaim, underwriting, SOP
sql/      00-02, 04-06, 99        — setup, ingestion, Cortex, teardown
notebooks/
  01_ml_lapse_prediction.ipynb          — Modul 2, materi utama
  02_ml_claim_severity_coco.ipynb       — Modul 3, hasil referensi / jaring aman
module3_coco/PROMPTS.md           — prompt CoCo untuk ML Part 2
dashboard/
  DASHBOARD_PROMPTS.md            — playbook demo Modul 5
  tile_queries.sql                — SQL tiap tile, sudah divalidasi
scripts/                          — generator data & PDF (untuk regenerasi)
```

> Modul 5 tidak menyertakan file `.dash` yang sudah jadi. Dashboard memang dibangun dengan
> prompt saat demo, dan `tile_queries.sql` disediakan sebagai jalur cadangan bila prompting
> melenceng di tengah sesi.

### Dataset

| Tabel | Baris | Isi |
|---|---|---|
| `CUSTOMERS` | 20.000 | Demografi, pekerjaan, income band, relasi dengan bank |
| `POLICIES` | 30.000 | Produk, kanal, premi, sum assured, status, label `LAPSED_NEXT_12M` |
| `PREMIUM_PAYMENTS` | ~300.000 | Riwayat tagihan & pembayaran, `DAYS_LATE` |
| `CLAIMS` | ~5.100 | Jenis klaim, diagnosis, hospital tier, `INCURRED_AMOUNT` |
| `CUSTOMER_INTERACTIONS` | ~40.000 | Interaksi call center, sentimen, kategori keluhan |
| `AGENTS` | 800 | Agen & cabang bank partner |
| `PRODUCTS` | 8 | Dimensi produk (CSV, sengaja beda format) |

---

## Regenerasi data (opsional)

Data sudah tersedia di repo. Untuk membuat ulang:

```bash
uv run --with pandas --with pyarrow --with numpy scripts/generate_data.py
uv run --with reportlab scripts/generate_pdfs.py
```

---

## Mulai dari mana

**Kalau Anda baru mengenal Snowflake:** buka [TUTORIAL.md](TUTORIAL.md) dan ikuti dari atas.

**Kalau Anda sudah biasa dengan Snowflake:**

1. Baca [MODULE0_WORKSPACE.md](MODULE0_WORKSPACE.md) dan buat Workspace dari repo ini.
2. Jalankan [sql/00_setup.sql](sql/00_setup.sql).
3. Ikuti agenda di atas secara berurutan.

Selesai lab? Bersihkan dengan [sql/99_teardown.sql](sql/99_teardown.sql).

---

*Repo ini adalah materi enablement. Seluruh nama perusahaan, nasabah, produk, dan dokumen bersifat fiktif.*
