# Panduan Fasilitator — HoL Snowflake ML & AI

Dokumen internal untuk yang menjalankan workshop. Peserta tidak perlu membaca ini.

---

## Kondisi keberhasilan

Workshop ini berhasil kalau di akhir sesi:

1. Tim data scientist melihat bahwa siklus ML penuh — Feature Store, Registry, monitoring,
   serving — memang ada dan bukan janji roadmap.
2. Tim aktuaria melihat angka yang mereka kenali: lapse rate per policy year, claim ratio,
   persistency, decile lift.
3. Tim analyst melihat bahwa mereka bisa memakai model **tanpa Python**, lewat SQL dan agent.
4. Tim IT melihat bahwa tidak ada infrastruktur baru yang harus mereka kelola.

Kalau hanya satu dari empat tercapai, workshop dianggap tidak cukup. Empat audiens ini punya
kepedulian berbeda, dan tiap modul harus dikaitkan ke kepedulian yang tepat.

---

## Timing 2,5 jam

| Waktu | Modul | Format | Jangan sampai kelebihan waktu di sini |
|---|---|---|---|
| 0:00–0:15 | 0 Workspace from GitHub | Hands-on | Ini bagian yang paling mudah tersendat karena masalah privilege. Selesaikan API integration H-1 |
| 0:15–0:35 | 1 Ingestion | Hands-on | Jangan berlama-lama menjelaskan `INFER_SCHEMA`. Cukup tunjukkan tidak ada DDL yang ditulis manual |
| 0:35–1:20 | 2 ML Part 1 | Hands-on, dipandu | **Ini inti workshop.** Bagian yang tidak boleh dipotong: Feature Store, chart evaluasi, Registry |
| 1:20–1:35 | 3 ML Part 2 dengan CoCo | Demo, peserta menonton lalu mencoba | Tahan diri untuk tidak memperbaiki setiap output CoCo |
| 1:35–1:40 | Break | | |
| 1:40–2:15 | 4 Cortex Agent | Hands-on | Jangan menjalankan `AI_PARSE_DOCUMENT` untuk semua dokumen bersamaan di 20 akun sekaligus tanpa menghitung waktu |
| 2:15–2:30 | 5 AI BI Dashboard | Demo Anda saja | Simpan tile risiko lapse untuk akhir — itu penutup yang paling kuat |

### Kalau tertinggal waktu

Prioritas pemotongan, dari yang paling aman dipotong:

1. Modul 5 — sudah demo, bisa dipangkas menjadi 5 menit atau ditunjukkan lewat rekaman.
2. Prompt bonus di Modul 3.
3. Cell SPCS di Modul 2 — memang sudah ditandai opsional.
4. Cell EDA di Modul 2 (cell 4–5) — bisa dilewati kalau peserta sudah paham datanya.

**Jangan pernah memotong:** Feature Store (Modul 2 langkah 4), chart evaluasi (langkah 7),
dan skenario gabungan Analyst + Search di Modul 4. Ketiganya adalah bukti utama.

---

## Checklist H-1

Jalankan ini sehari sebelumnya, bukan pagi hari sebelum sesi.

### Akun dan privilege

```sql
-- 1. Konfirmasi role
SELECT CURRENT_ROLE();     -- harus ACCOUNTADMIN

-- 2. Konfirmasi Cortex hidup di region ini
SELECT SNOWFLAKE.CORTEX.COMPLETE('claude-4-sonnet', 'Balas: SIAP');

-- 3. Konfirmasi cross-region inference (wajib di region Jakarta)
SHOW PARAMETERS LIKE 'CORTEX_ENABLED_CROSS_REGION' IN ACCOUNT;

-- 4. Konfirmasi API integration untuk Git sudah ada dan domainnya mencakup github.com
--    Kalau belum ada, peserta bisa membuatnya sendiri dari dialog Git Workspace,
--    TAPI itu perlu privilege CREATE INTEGRATION. Lebih aman Anda buat lebih dulu.
SHOW INTEGRATIONS LIKE '%GIT%';
DESC INTEGRATION NLA_GITHUB_API_INT;   -- periksa API_ALLOWED_PREFIXES

-- 5. Konfirmasi workspace Anda sendiri sudah terbentuk dari Git dan bisa dibaca SQL
SHOW TERSE WORKSPACES IN SCHEMA USER$.PUBLIC;   -- harus ada snowflake-ml-ai-hol-insurance

-- 6. Konfirmasi Notebooks on Container Runtime tersedia
--    Snowsight -> Projects -> Workspaces -> + Add new -> Notebook
--    Kalau opsi Container Runtime tidak muncul, hubungi tim akun
```

### Jalankan seluruh lab sendiri, dari nol

Ini tidak bisa dinegosiasikan. Jalankan `00` sampai `06` plus notebook Modul 2 secara penuh,
dengan akun yang sama yang akan dipakai peserta. Ekspektasi hasil:

| Pemeriksaan | Nilai yang diharapkan |
|---|---|
| `CUSTOMERS` | 20.000 baris |
| `POLICIES` | 30.000 baris |
| `PREMIUM_PAYMENTS` | 421.060 baris |
| `CLAIMS` | ~5.100 baris |
| `CUSTOMER_INTERACTIONS` | ~43.500 baris |
| Lapse rate | ~16,0% |
| Claim ratio | 40–70% |
| AUC test XGBoost | 0,90–0,93 |
| `DOC_CHUNKS` | ~21 chunk dari 4 dokumen |
| `LAPSE_RISK_SCORES` | ~27.000 baris setelah notebook dijalankan |

Kalau ada yang menyimpang jauh, jangan lanjut ke sesi sebelum tahu penyebabnya.

### Persiapan untuk peserta

- Kirim tautan repo dan `MODULE0_WORKSPACE.md` **H-1**, minta peserta login ke Snowsight
  sebelum sesi. 15 menit pertama akan hilang kalau ada yang masih reset password.
- Kalau memakai satu akun bersama, buat schema per peserta atau minta mereka memakai suffix
  nama pada nama object. **Atau** lebih sederhana: peserta mengikuti Modul 0, 1, dan 4, lalu
  menonton Modul 2 dan 3.
- Siapkan `dashboard/tile_queries.sql` di tab terpisah untuk jaring aman Modul 5.

---

## Troubleshooting

### Modul 0 dan 1

| Gejala | Penyebab | Tindakan |
|---|---|---|
| `Repository URL not allowed` | Allowed domain pada API integration tidak mencakup `github.com` | Buat integration baru dengan allowed domain `github.com` |
| Nama API integration ditolak | Nama memakai huruf kecil | Nama integration harus HURUF BESAR |
| Dropdown API Integration kosong | Role tidak punya USAGE, dan tidak punya CREATE INTEGRATION | Grant USAGE, atau pakai ACCOUNTADMIN |
| `Insufficient privileges to operate on schema` | Ownership schema pernah dipindah ke role lain | `GRANT OWNERSHIP ON ALL SCHEMAS IN DATABASE NLA_HOL TO ROLE ACCOUNTADMIN COPY CURRENT GRANTS` |
| `Workspace '...' does not exist or not authorized` | **Penyebab paling umum:** peserta mengubah nama workspace saat membuatnya. Snowsight mengisi field itu otomatis dengan nama repo, dan file SQL mengandalkan default tersebut | `SHOW TERSE WORKSPACES IN SCHEMA USER$.PUBLIC;` lalu salin nama persisnya ke dalam tanda kutip ganda di `01_workspace_to_stage.sql` |
| Nama workspace sudah benar tapi tetap not authorized | Nama ditulis tanpa tanda kutip ganda, sehingga Snowflake meng-uppercase-nya | Nama berisi huruf kecil/tanda hubung **wajib** dalam tanda kutip ganda |
| `version live is not found` | Workspace kosong, atau file belum tertarik dari Git | Buka workspace, klik Git → Pull. Alternatif: ganti `/versions/live/` menjadi `/versions/head/` |
| `COPY FILES` menghasilkan 0 file | Folder `data/` kosong di workspace peserta | Pastikan workspace dibuat dari Git, bukan workspace kosong |
| Row count 0 setelah COPY INTO | File belum ada di stage | `LIST @NLA_RAW_STAGE/data/` |
| `Database 'NLA_HOL' does not exist or not authorized` **saat `.fit()` / `log_model()` di notebook** | Konteks session bergeser ke personal database (`USER$<user>.PUBLIC`). `snowflake.ml` membuat temporary procedure di schema aktif, dan procedure di personal database dieksekusi oleh role user-domain yang tidak punya akses ke `NLA_HOL` | Jalankan `session.sql("USE SCHEMA NLA_HOL.ML").collect()` lalu ulangi cell-nya. Notebook sudah menyediakan `use_ml()` di cell Setup |
| `Invalid argument types for function '...!"V2.EXPLAIN"'` | `EXPLAIN` adalah *table function*, jadi tipe argumennya harus persis `FLOAT` seperti signature model. Tabel hasil transformasi menyimpan sebagian kolom sebagai `NUMBER(38,12)`. `PREDICT` tidak terpengaruh karena scalar UDF melakukan cast implisit | Bungkus input dengan `as_float()` (sudah tersedia di cell Setup), atau jalankan ulang cell yang membuat `LAPSE_TRAIN_SET`/`LAPSE_TEST_SET` |

### Modul 2

| Gejala | Penyebab | Tindakan |
|---|---|---|
| `Tables cannot currently be created in a personal database` | Notebook default ke personal database | Cell 1 sudah menangani ini lewat `use_database`. Pastikan cell 1 dijalankan |
| `Dataset ... version 1.0 already exists` | Cell dijalankan dua kali | Sudah ditangani: notebook otomatis memakai snapshot yang ada |
| `Length of values (1) does not match length of index (100)` | Melog estimator LogisticRegression snowflake.ml secara langsung | Sudah ditangani: notebook memakai `baseline.to_sklearn()` |
| `there is no method with name explain` | `enable_explainability` tidak diset | Sudah ditangani pada V2. Kalau muncul, pastikan menjalankan cell V2, bukan V1 |
| `does not have the task property set` | `task=` tidak diisi saat log_model | Sudah ditangani. Kalau model lama dipakai: `ALTER MODEL ... MODIFY VERSION ... SET TASK = TABULAR_BINARY_CLASSIFICATION` |
| `create_service` gagal | Tidak ada compute pool | Normal. `ENABLE_SPCS = False` adalah default |
| Chart Altair tidak muncul | Altair tidak tersedia di runtime | Sudah ada fallback matplotlib di setiap cell chart |
| Training sangat lambat | Warehouse terlalu kecil | Naikkan `NLA_HOL_WH` ke LARGE untuk sesi, lalu turunkan kembali |

### Modul 4

| Gejala | Penyebab | Tindakan |
|---|---|---|
| `AI_PARSE_DOCUMENT` error unsupported format | Stage memakai enkripsi yang salah | Stage harus `ENCRYPTION = (TYPE = 'SNOWFLAKE_SSE')`. Sudah diatur di `01` |
| `SEARCH_PREVIEW` mengembalikan kosong | Indeks masih dibangun | Tunggu 30–60 detik lalu ulangi |
| `CREATE SEMANTIC VIEW` syntax error | Urutan klausa salah | Urutannya wajib: TABLES, RELATIONSHIPS, FACTS, DIMENSIONS, METRICS |
| Semantic view syntax error di AI_SQL_GENERATION | String literal dipecah antar baris | Instruksi harus satu string utuh, tidak boleh dipenggal jadi beberapa literal |
| Agent tidak muncul di Cowork | Fitur agent belum aktif | Cek dengan tim akun. Playground di Snowsight tetap bisa dipakai |
| Agent memilih tool yang salah | Instruksi orchestration kurang tegas | Perbaiki instruksinya, bukan datanya. `ALTER AGENT ... MODIFY LIVE VERSION SET SPECIFICATION` **mengganti seluruh spesifikasi** |
| Agent mengarang angka | Semantic view tidak dipakai | Periksa `tool_resources` menunjuk ke semantic view yang benar |

### Modul 5

| Gejala | Penyebab | Tindakan |
|---|---|---|
| Menu Dashboard tidak ada | Dashboards 2.0 belum aktif | Tidak bisa diakali. Tunjukkan lewat rekaman |
| Tile risiko lapse kosong | Notebook Modul 2 belum dijalankan | Jalankan cell inference produksi di notebook |
| Deploy tidak bisa | Tidak punya `MANAGE ARTIFACT PUBLICATION` | `GRANT MANAGE ARTIFACT PUBLICATION TO ROLE <role>` |

---

## Poin pembicaraan per audiens

Kaitkan tiap modul ke audiens yang tepat, jangan bicara umum.

**Ke IT Engineer:**
"Perhatikan tidak ada satu pun server yang kita sentuh. Model serving, vector database,
scheduler, semuanya adalah object database. Tidak ada yang perlu Anda patch."

**Ke Data Analyst:**
"Model ini bisa dipanggil dari SQL. Anda tidak perlu menunggu data scientist membuatkan
endpoint, dan tidak perlu menulis Python."

**Ke Data Scientist:**
"Feature Store menyelesaikan masalah yang paling menjengkelkan: definisi fitur yang berbeda
antara training dan serving. Dan Registry berarti model Anda punya lineage, bukan file pickle
di suatu folder."

**Ke Aktuaria:**
"Angka yang keluar adalah angka yang Anda kenal — lapse rate per policy year, claim ratio,
persistency, decile lift. Dan SHAP memberi Anda alasan per polis, bukan hanya skor. Itu yang
bisa dipertanggungjawabkan ke regulator."

---

## Pertanyaan sulit yang mungkin muncul

**"Kalau semuanya jadi kode, tim analyst kami yang tidak bisa Python bagaimana?"**
Justru sebaliknya. Modul 3 menunjukkan model dibangun dengan prompt, dan Modul 4 menunjukkan
analyst bisa bertanya dengan bahasa natural. Yang menjadi kode adalah lapisan yang memang harus
bisa di-review, bukan lapisan konsumsi.

**"Berapa biayanya dibanding tool analitik yang kami pakai sekarang?"**
Jangan mengarang angka. Katakan bahwa modelnya adalah compute terpakai, bukan per seat, dan
tawarkan sesi cost modeling terpisah dengan pola pemakaian nyata mereka. Sebutkan juga bahwa
compute yang tidak dikelola bisa mahal, dan disiplin auto-suspend serta resource monitor perlu
dibangun. Kejujuran di titik ini menentukan kredibilitas seluruh presentasi.

**"Bagaimana dengan model yang sudah kami punya di platform lain?"**
Registry menerima model scikit-learn, XGBoost, LightGBM, dan PyTorch apa adanya. Notebook
Modul 2 sengaja memperlihatkannya: baseline di-log sebagai objek scikit-learn biasa. Anda tidak
perlu menulis ulang model yang sudah jalan.

**"Data medis nasabah kami sensitif. Apakah aman dipakai untuk ML?"**
Masking policy dan row access policy berlaku pada semua jalur akses, termasuk training.
Datanya tidak pernah keluar dari Snowflake, tidak ada salinan di lingkungan terpisah, dan seluruh
akses tercatat dalam satu audit log. Tunjukkan SOP Kepatuhan yang diparse di Modul 4 sebagai
contoh bahwa aturan internal mereka sendiri bisa menjadi bagian dari sistem.

**"Apakah Dashboards 2.0 sudah GA?"**
Belum, masih private preview. Katakan apa adanya. Sisa workshop — Snowflake ML, Cortex Search,
Cortex Analyst, Cortex Agent — sudah generally available.

---

## Setelah workshop

Kirim dalam 24 jam:

1. Tautan repo dan pengingat bahwa seluruh materi bisa dijalankan ulang kapan pun.
2. Tawaran konkret satu langkah lanjutan, bukan tawaran umum. Yang paling sering diterima:
   *"mari pilih satu model yang sudah berjalan di lingkungan Anda dan kita bangun ulang di
   Snowflake bersama tim Anda dalam satu sprint."*

Kalau champion Anda menyebut satu use case spesifik selama sesi, catat kalimat aslinya. Itu
bahan pembuka percakapan berikutnya yang jauh lebih kuat daripada ringkasan umum.

---

## Bersihkan lingkungan

```sql
-- Setelah workshop, jalankan sql/99_teardown.sql
-- Yang paling penting: compute pool dan warehouse, karena keduanya menimbulkan
-- biaya bahkan saat idle jika salah konfigurasi.
```
