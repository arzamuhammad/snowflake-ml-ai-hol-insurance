# TUTORIAL — Panduan Langkah demi Langkah untuk Pemula

Dokumen ini ditulis dengan asumsi **Anda belum pernah memakai Snowflake sama sekali**. Tidak
ada langkah yang dilewati, dan setiap kali Anda menjalankan sesuatu, dokumen ini memberi tahu
**apa yang seharusnya Anda lihat** — sehingga Anda tahu apakah berhasil atau tidak.

Kalau Anda sudah biasa dengan Snowflake, cukup baca [README.md](README.md) dan langsung ke
`sql/00_setup.sql`.

**Perkiraan waktu:** 2 jam 30 menit. Anda boleh berhenti di antara modul dan melanjutkan nanti;
pekerjaan Anda tersimpan di dalam Snowflake.

---

## Daftar isi

1. [Sebelum mulai](#1-sebelum-mulai)
2. [Kosakata minimum](#2-kosakata-minimum-yang-perlu-anda-pahami)
3. [Mengenal Snowsight](#3-mengenal-snowsight-dalam-3-menit)
4. [Modul 0 — Menyalin materi ke Snowflake](#modul-0--menyalin-materi-lab-ke-snowflake)
5. [Modul 1 — Memasukkan data](#modul-1--memasukkan-data-ke-dalam-tabel)
6. [Modul 2 — Membuat model machine learning](#modul-2--membuat-model-machine-learning)
7. [Modul 3 — Model kedua, dengan prompt](#modul-3--model-kedua-cukup-dengan-prompt)
8. [Modul 4 — Membangun chatbot](#modul-4--membangun-chatbot-yang-paham-data-dan-dokumen)
9. [Modul 5 — Dashboard dari prompt](#modul-5--dashboard-dari-prompt-demo)
10. [Kalau ada yang error](#kalau-ada-yang-error)
11. [Membersihkan setelah selesai](#membersihkan-setelah-selesai)

---

## 1. Sebelum mulai

### Yang Anda butuhkan

| Kebutuhan | Cara memastikan |
|---|---|
| Akun Snowflake | Anda bisa login ke Snowsight lewat browser |
| Role `ACCOUNTADMIN` | Lihat langkah verifikasi di bawah |
| Browser | Chrome, Edge, Safari, atau Firefox versi terbaru |

Anda **tidak perlu** menginstal apa pun di laptop. Tidak perlu Python, tidak perlu Git, tidak
perlu VS Code. Semuanya dikerjakan di browser.

### Cek kesiapan (2 menit)

Login ke Snowsight, lalu buka **Projects → Worksheets → + (kanan atas) → SQL Worksheet**.

Tempel ini, lalu tekan **Ctrl+Enter** (Windows) atau **Cmd+Enter** (Mac):

```sql
SELECT CURRENT_USER()    AS saya,
       CURRENT_ROLE()    AS role_saya,
       CURRENT_REGION()  AS region;
```

Anda akan melihat satu baris hasil di bawah editor.

- Kalau `ROLE_SAYA` bukan `ACCOUNTADMIN`, klik nama role Anda di **kanan atas** worksheet dan
  ganti ke `ACCOUNTADMIN`. Kalau pilihan itu tidak ada, hubungi administrator akun Anda —
  seluruh lab ini memerlukannya.
- Catat `REGION` Anda. Nanti berguna kalau ada masalah dengan fitur AI.

> **Kenapa ACCOUNTADMIN?** Supaya workshop tidak tersendat urusan izin akses. Di pekerjaan
> nyata Anda **tidak** akan memakai role ini untuk pekerjaan sehari-hari — gunakan role dengan
> izin secukupnya. Ini pilihan sadar untuk pelatihan saja.

---

## 2. Kosakata minimum yang perlu Anda pahami

Hanya enam istilah. Setelah paham ini, sisa lab akan terasa masuk akal.

| Istilah | Analogi sederhana | Contoh di lab ini |
|---|---|---|
| **Warehouse** | Mesin penghitung. Menyala saat dipakai, mati saat tidak. Anda dibayar per waktu nyala | `NLA_HOL_WH` |
| **Database** | Lemari arsip | `NLA_HOL` |
| **Schema** | Rak di dalam lemari | `RAW`, `ANALYTICS`, `ML`, `AI` |
| **Table** | Berkas di dalam rak | `POLICIES`, `CLAIMS` |
| **Stage** | Area unggah berkas, seperti folder | `NLA_RAW_STAGE` |
| **Role** | Kartu akses. Menentukan Anda boleh apa | `ACCOUNTADMIN` |

Satu hal penting yang membingungkan pemula: nama lengkap sebuah tabel adalah
`DATABASE.SCHEMA.TABEL`. Jadi `NLA_HOL.RAW.POLICIES` berarti tabel `POLICIES`, di rak `RAW`,
di lemari `NLA_HOL`.

Kalau Anda sudah "berada di" database dan schema tersebut, Anda boleh menyebut `POLICIES` saja.
Kalau belum, Anda **wajib** menulis lengkap. Ini penyebab error paling umum bagi pemula:
*"Object does not exist"*.

---

## 3. Mengenal Snowsight dalam 3 menit

Snowsight adalah antarmuka web Snowflake. Menu yang akan Anda pakai di lab ini:

| Menu | Isinya | Dipakai di modul |
|---|---|---|
| **Projects → Worksheets** | Editor SQL sederhana | Cek kesiapan |
| **Projects → Workspaces** | Tempat kerja berisi folder dan file | 0, 1, 2, 3, 5 |
| **Catalog → Database Explorer** | Menjelajah database dan tabel | Verifikasi |
| **AI & ML → Models** | Daftar model machine learning | 2 |
| **AI & ML → Agents** | Daftar chatbot | 4 |
| **Admin → Warehouses** | Mengelola mesin penghitung | Kalau lab lambat |

### Cara menjalankan SQL — ini yang paling sering ditanyakan

Di dalam file `.sql`, Anda punya dua pilihan:

| Yang ingin Anda lakukan | Caranya |
|---|---|
| Jalankan **satu statement** (yang kursor Anda berada di dalamnya) | **Ctrl+Enter** / **Cmd+Enter** |
| Jalankan **seluruh file** dari atas ke bawah | Klik panah di sebelah tombol Run → **Run All** |

**Untuk lab ini, jalankan satu per satu.** Lebih lambat, tapi Anda melihat hasil tiap langkah
dan langsung tahu kalau ada yang salah. Kalau Anda pakai Run All lalu gagal di tengah, Anda
harus menebak statement mana yang bermasalah.

Satu **statement** adalah satu perintah yang diakhiri titik koma (`;`).

---

## Modul 0 — Menyalin materi lab ke Snowflake

**Waktu: 15 menit · Tanpa menulis kode**

### Apa yang kita lakukan dan mengapa

Materi lab ini ada di GitHub. Daripada mengunduhnya ke laptop, kita minta Snowflake
menyambungkan diri ke GitHub dan menyalin materinya ke dalam akun Anda. Hasilnya disebut
**Workspace** — tempat kerja berisi folder dan file, mirip sebuah project.

### Langkah 1 — Buka Workspaces dan mulai

1. Di menu kiri, pilih **Projects** → **Workspaces**
2. Klik tombol **+** di kanan atas
3. Pilih **Git Workspace**

> Kalau menu yang muncul bertuliskan **From Git repository**, itu hal yang sama. Label tombol
> bisa berbeda sedikit antar rilis Snowsight.

### Langkah 2 — Isi form

**2a. Repository URL**

| Field | Isi dengan |
|---|---|
| Repository URL | `https://github.com/arzamuhammad/snowflake-ml-ai-hol-insurance` |

**2b. API Integration**

Snowflake perlu izin untuk berbicara dengan GitHub. Izin ini bernama **API integration**, dan
bisa dibuat **langsung dari dalam form ini** — tanpa menulis SQL.

Klik dropdown **API Integration**:

- **Kalau sudah ada pilihan** yang alamatnya mencakup repo ini (misalnya `NLA_GITHUB_API_INT`),
  pilih saja, lalu lanjut ke 2c.
- **Kalau kosong**, klik **+ Create a new API integration** dan isi:

| Field | Isi dengan | Catatan |
|---|---|---|
| Integration name | `NLA_GITHUB_API_INT` | **Harus HURUF BESAR semua.** Huruf kecil akan ditolak |
| Allowed domain | `github.com` | Cukup domainnya, tanpa `https://` |

Klik **Create**.

> Integration ini hanya perlu dibuat **sekali per akun**. Peserta berikutnya cukup memilihnya
> dari dropdown.

> **Pertanyaan yang sering muncul: apakah perlu External Access Integration?**
> **Tidak.** Namanya mirip tapi fungsinya berbeda. **API integration** dipakai Snowflake untuk
> berbicara dengan penyedia Git. **External Access Integration** dipakai kalau *kode Anda*
> perlu menjangkau internet, misalnya `pip install`. Untuk modul ini, yang dibutuhkan hanya
> yang pertama.

**2c. Workspace name — jangan diubah**

Snowsight sudah mengisi field ini otomatis dengan nama repo:

| Field | Nilainya |
|---|---|
| Workspace name | `snowflake-ml-ai-hol-insurance` |

> **Biarkan apa adanya.** File `sql/01_workspace_to_stage.sql` menyebut nama ini secara literal.
> Nama workspace bersifat *case-sensitive*, jadi kalau Anda menggantinya, Anda harus mengeditnya
> juga di file SQL tersebut.

**2d. Metode autentikasi**

Ada tiga kartu. Pilih **Public repository**. Lalu klik **Create**.

> Repo ini publik, jadi tidak perlu password atau token. Konsekuensinya Anda **tidak bisa**
> mengirim perubahan balik ke GitHub — hanya bisa mengambil. Untuk belajar, ini justru aman:
> Anda bebas bereksperimen tanpa takut merusak apa pun.

### Langkah 3 — Pastikan berhasil

Panel kiri workspace harus menampilkan folder-folder ini:

```
dashboard/   data/    docs/    module3_coco/
notebooks/   scripts/ sql/
FACILITATOR.md   MODULE0_WORKSPACE.md   README.md   TUTORIAL.md
```

Klik `sql/` lalu klik `00_setup.sql`. File-nya harus terbuka dan bisa dibaca.

> Folder `data/` berisi file Parquet. Kalau diklik tampak kosong atau aneh, **itu normal** —
> Parquet adalah format biner yang tidak bisa dibaca mata manusia. Isinya akan kita buktikan
> di Modul 1.

### Langkah 4 — Pilih warehouse

Di kanan atas editor ada pemilih warehouse. Pilih warehouse apa pun yang tersedia untuk
sekarang. Setelah Modul 1, kita akan pindah ke `NLA_HOL_WH`.

**Modul 0 selesai.** Anda sekarang punya salinan seluruh materi lab di dalam Snowflake.

---

## Modul 1 — Memasukkan data ke dalam tabel

**Waktu: 20 menit · 3 file SQL**

### Apa yang kita lakukan

Tiga langkah berurutan:

1. `00_setup.sql` — membuat warehouse, database, dan schema. Seperti menyiapkan lemari kosong.
2. `01_workspace_to_stage.sql` — menyalin file dari Workspace Anda ke area unggah (stage) di
   dalam Snowflake.
3. `02_copy_into_tables.sql` — membaca file di stage dan mengisinya ke tabel.

### 1a — Jalankan `sql/00_setup.sql`

Buka file itu di workspace. Letakkan kursor di statement pertama, tekan **Cmd/Ctrl+Enter**,
lalu turun ke statement berikutnya. Ulangi sampai habis.

**Dua hasil yang perlu Anda periksa.**

Statement `SELECT CURRENT_ROLE() ...` harus menampilkan:

| ROLE | WAREHOUSE | DATABASE | SCHEMA |
|---|---|---|---|
| ACCOUNTADMIN | NLA_HOL_WH | NLA_HOL | RAW |

Statement terakhir menguji apakah fitur AI hidup di akun Anda:

| CORTEX_CHECK |
|---|
| SIAP |

**Kalau statement Cortex ini gagal, berhenti di sini.** Modul 4 tidak akan bisa dijalankan.
Kemungkinan penyebabnya fitur Cortex belum aktif di region akun Anda. Coba jalankan:

```sql
ALTER ACCOUNT SET CORTEX_ENABLED_CROSS_REGION = 'ANY_REGION';
```

lalu ulangi. Setelan ini mengizinkan Snowflake mengirim permintaan AI ke region lain dengan
aman — diperlukan di beberapa region, termasuk Jakarta. Kalau masih gagal, hubungi tim akun
Snowflake Anda.

### 1b — Jalankan `sql/01_workspace_to_stage.sql`

File ini memindahkan berkas dari **workspace Anda** ke dalam stage.

> Kenapa perlu dipindah? Karena workspace itu tempat menyimpan **file**, sedangkan `COPY INTO`
> membaca dari **stage**. Anggap stage sebagai ruang bongkar-muat: file mendarat di sana dulu,
> baru dipindahkan ke tabel.
>
> Bagusnya, file lab **sudah ada di dalam Snowflake** sejak Modul 0. Jadi tidak ada unduhan ke
> laptop, dan Snowflake tidak perlu menghubungi GitHub lagi.

Statement pertama yang perlu diperhatikan — ini memastikan Snowflake melihat workspace Anda:

```sql
SHOW TERSE WORKSPACES IN SCHEMA USER$.PUBLIC;
```

Cari baris dengan `name` = `snowflake-ml-ai-hol-insurance`. **Kalau nama workspace Anda berbeda,
catat nama
persisnya** — Anda perlu menggantinya di statement berikutnya.

Lalu statement inti:

```sql
COPY FILES
    INTO @NLA_RAW_STAGE/data/
    FROM 'snow://workspace/USER$.PUBLIC."snowflake-ml-ai-hol-insurance"/versions/live/data/';
```

Alamat panjang itu terdiri dari tiga bagian:

| Bagian | Artinya |
|---|---|
| `USER$` | "database pribadi saya". Snowflake menerjemahkannya otomatis, jadi Anda **tidak perlu** menulis username Anda |
| `"snowflake-ml-ai-hol-insurance"` | Nama workspace. **Wajib** dalam tanda kutip ganda, karena mengandung huruf kecil dan tanda hubung. Tanpa kutip, Snowflake meng-uppercase-nya dan namanya tidak cocok |
| `/versions/live/data/` | Folder `data/` dalam keadaan file saat ini |

Hasilnya berupa **7 baris**, satu per file yang disalin.

Di akhir file ada statement verifikasi. Hasil yang benar:

| STAGE_NAME | FILE_COUNT |
|---|---|
| NLA_RAW_STAGE | 7 |
| NLA_DOC_STAGE | 4 |

Statement paling terakhir membuktikan file Parquet itu memang berisi data — tanpa membuat tabel
sama sekali:

```sql
CREATE OR REPLACE FILE FORMAT FF_PARQUET TYPE = PARQUET;

SELECT $1:POLICY_ID::STRING      AS policy_id,
       $1:PRODUCT_CODE::STRING   AS product_code,
       $1:ANNUAL_PREMIUM::NUMBER AS annual_premium,
       $1:POLICY_STATUS::STRING  AS policy_status
FROM   @NLA_RAW_STAGE/data/policies.parquet
       (FILE_FORMAT => 'FF_PARQUET')
LIMIT 3;
```

Hasilnya mirip seperti ini:

| POLICY_ID | PRODUCT_CODE | ANNUAL_PREMIUM | POLICY_STATUS |
|---|---|---|---|
| POL2000000 | NLA-TL02 | 6347000 | INFORCE |
| POL2000001 | NLA-TL01 | 1186000 | INFORCE |
| POL2000002 | NLA-UL01 | 4134000 | INFORCE |

> Perhatikan `FILE_FORMAT => 'FF_PARQUET'` memakai **nama** file format, bukan definisi inline.
> Menulis `(FILE_FORMAT => (TYPE = PARQUET))` langsung di dalam kurung akan gagal — argumen
> table function harus berupa konstanta.

### 1c — Jalankan `sql/02_copy_into_tables.sql`

File ini membuat tabel dan mengisinya. Bagian yang layak Anda perhatikan: **tidak ada satu pun
nama kolom yang kami tulis manual.** Snowflake membaca sendiri struktur file Parquet dan
membuatkan tabelnya.

Setelah `COPY INTO` selesai, statement verifikasi harus menampilkan angka **persis** seperti ini:

| TABLE_NAME | ROW_COUNT |
|---|---|
| PREMIUM_PAYMENTS | 421.060 |
| CUSTOMER_INTERACTIONS | 43.469 |
| POLICIES | 30.000 |
| CUSTOMERS | 20.000 |
| CLAIMS | 5.164 |
| AGENTS | 800 |
| PRODUCTS | 8 |

Lalu pemeriksaan bisnis:

| TOTAL_POLICIES | LAPSED | LAPSE_RATE_PCT |
|---|---|---|
| 30.000 | 4.806 | **16,02** |

> **Kalau angkanya berbeda jauh, jangan lanjut.** Angka `LAPSE_RATE_PCT` 0 atau 100 berarti
> data tidak masuk dengan benar. Jalankan `LIST @NLA_RAW_STAGE/data/;` untuk memastikan
> file-nya benar-benar ada di stage.

### Istilah bisnis yang muncul mulai sekarang

Data ini milik perusahaan asuransi jiwa fiktif bernama **Nusantara Life Assurance (NLA)**.
Empat istilah yang akan sering muncul:

| Istilah | Artinya |
|---|---|
| **Polis** | Kontrak asuransi antara nasabah dan perusahaan |
| **Premi** | Uang yang dibayar nasabah, biasanya bulanan atau tahunan |
| **Lapse** | Polis berhenti karena premi tidak dibayar. Ini yang akan kita prediksi |
| **Klaim** | Pengajuan pembayaran manfaat, misalnya biaya rumah sakit |

**Modul 1 selesai.** Data siap dipakai.

---

## Modul 2 — Membuat model machine learning

**Waktu: 45 menit · Ini inti workshop**

### Masalah yang kita pecahkan

Setiap polis yang *lapse* adalah pendapatan yang hilang. Kalau kita bisa tahu **polis mana yang
akan lapse dalam 12 bulan ke depan**, tim retensi bisa menghubungi nasabahnya lebih dulu.

Kita akan membangun model yang memberi setiap polis sebuah skor risiko, lalu men-deploy-nya
supaya bisa dipakai bisnis.

### Membuka notebook

Notebook adalah dokumen berisi campuran penjelasan dan kode yang bisa dijalankan sel demi sel.

1. Di workspace, buka folder `notebooks/`
2. Klik `01_ml_lapse_prediction.ipynb`
3. Di kanan atas, pastikan dua hal:
   - **Runtime**: pilih **Container Runtime** (bukan Warehouse Runtime)
   - **Warehouse**: pilih `NLA_HOL_WH`

> **Kenapa Container Runtime?** Karena di dalamnya sudah terpasang pustaka machine learning
> yang kita perlukan. Kalau pilihan itu tidak muncul di akun Anda, fiturnya belum aktif —
> hubungi tim akun Snowflake.

### Cara menjalankan notebook

| Yang ingin Anda lakukan | Caranya |
|---|---|
| Jalankan satu sel | Klik selnya, tekan **Shift+Enter** |
| Jalankan semua dari atas | Tombol **Run all** di atas |

**Jalankan satu per satu, dari sel paling atas.** Urutannya penting: sel di bawah memakai hasil
sel di atasnya. Kalau Anda melompat, akan muncul error seperti `name 'train_df' is not defined`
— artinya Anda melewati sel yang membuat `train_df`.

Notebook ini punya **49 sel**, 30 di antaranya berisi kode. Sisanya penjelasan.

### Peta perjalanan notebook

| Bagian | Yang terjadi | Perkiraan waktu |
|---|---|---|
| 1. Setup | Menyambung ke Snowflake | detik |
| 2. EDA | Melihat data dan pola lapse | 1 menit |
| 3. Feature engineering | Menghitung "petunjuk" untuk model | 1 menit |
| 4. **Feature Store** | Mendaftarkan petunjuk itu agar bisa dipakai ulang | 3–5 menit |
| 5. Preprocessing | Menyiapkan data ke format yang dimengerti model | 1 menit |
| 6. Training | Melatih dua model | 5–8 menit |
| 7. Evaluasi | Menilai model dengan grafik | 2 menit |
| 8. Model Registry | Menyimpan model sebagai objek database | 2–3 menit |
| 9. Batch scoring | Memakai model untuk memberi skor | 1 menit |
| 10. Real-time (opsional) | Endpoint API. **Dilewati secara default** | — |
| 11. Explainability | Menjelaskan *mengapa* model memutuskan begitu | 2 menit |
| 12. Monitoring | Memantau apakah model masih akurat | 2 menit |
| 13. Inference produksi | Memberi skor seluruh polis aktif | 3 menit |

Total sekitar 25–35 menit waktu komputasi. Sel training adalah yang paling lama — ini normal,
biarkan berjalan.

### Enam hal yang layak Anda perhatikan saat menjalankan

**Bagian 2 — pola lapse.** Grafik akan menunjukkan lapse memuncak di **tahun polis ke-2 dan
ke-3**. Ini pola nyata di industri asuransi. Model harus menangkap ini.

**Bagian 3 — data tidak berpindah.** Perhatikan tidak ada `to_pandas()` di sini. Semua
perhitungan terjadi di dalam Snowflake; yang kembali ke notebook cuma hasil akhir. Ini berbeda
dari cara kerja biasa yang menarik seluruh tabel ke memori laptop.

**Bagian 4 — Feature Store.** Ini bagian terpenting bagi tim data. Bayangkan lima orang
menghitung "rata-rata keterlambatan bayar" dengan cara berbeda — Anda dapat lima angka dan
tidak ada yang bisa dipercaya. Feature Store menetapkan definisinya sekali, memberi nomor
versi, dan semua orang memakai yang sama.

Sel ini akan menampilkan **warning** tentang refresh mode. **Abaikan** — itu informasi, bukan
error.

**Bagian 7 — grafik evaluasi.** Anda akan melihat empat visual. Satu yang paling berguna untuk
bisnis adalah **decile lift chart**, yang menjawab: *"kalau tim retensi hanya mampu menelepon
20% nasabah, berapa banyak lapse yang tertangkap?"* Jawabannya akan sekitar 60–70% — jauh lebih
baik daripada menelepon acak.

Angka yang wajar: **AUC sekitar 0,90–0,93**. AUC adalah ukuran 0 sampai 1; 0,5 berarti model
setara menebak koin, 1,0 berarti sempurna.

**Bagian 8 — model jadi objek database.** Setelah sel ini, buka **AI & ML → Models** di menu
Snowsight. Anda akan melihat `NLA_LAPSE_MODEL` dengan dua versi. Modelnya bukan file di suatu
folder — ia objek database yang punya izin akses dan jejak asal-usul.

**Bagian 13 — hasil akhirnya.** Sel terakhir membuat tabel `ANALYTICS.LAPSE_RISK_SCORES`.
Hasilnya sekitar:

| RISK_BAND | POLICIES |
|---|---|
| HIGH | ~3.700 |
| MEDIUM | ~2.900 |
| LOW | ~20.500 |

Inilah daftar kerja tim retensi. **Tabel ini dipakai lagi di Modul 4 dan 5**, jadi jangan lewati
bagian ini.

### Kalau sel gagal

Notebook ini sudah diuji berjalan penuh, jadi kegagalan biasanya karena satu dari ini:

| Pesan error | Artinya | Solusi |
|---|---|---|
| `name 'X' is not defined` | Ada sel di atas yang belum dijalankan | Jalankan ulang dari sel 1 |
| `Tables cannot currently be created in a personal database` | Konteks database salah | Jalankan ulang sel 1 |
| `already exists` / `already existed` | Anda menjalankan sel dua kali | Bukan masalah. Notebook menanganinya dan memakai yang sudah ada |
| Sel berjalan sangat lama | Warehouse terlalu kecil | Naikkan ukuran: `ALTER WAREHOUSE NLA_HOL_WH SET WAREHOUSE_SIZE = 'LARGE';` |

**Aturan praktis kalau bingung:** jalankan ulang dari sel paling atas. Notebook ini dirancang
aman dijalankan berulang.

**Modul 2 selesai.** Anda baru saja membangun siklus penuh machine learning di dalam database.

---

## Modul 3 — Model kedua, cukup dengan prompt

**Waktu: 15 menit**

### Apa yang berbeda

Di Modul 2 Anda menulis dan menjalankan kode. Di modul ini Anda **mendeskripsikan apa yang
Anda inginkan** kepada CoCo — asisten AI di dalam Snowsight — dan ia yang menulis kodenya.

Masalah yang dipecahkan berbeda: memperkirakan **berapa besar nilai sebuah klaim**, supaya tim
aktuaria bisa menyiapkan cadangan dana sebelum keputusan klaim keluar.

### Cara mengerjakan

1. Buka [module3_coco/PROMPTS.md](module3_coco/PROMPTS.md)
2. Buka CoCo — ikon di panel kanan Snowsight
3. Salin prompt **satu per satu, berurutan**, mulai dari Prompt 0
4. **Baca kode yang dihasilkan sebelum menjalankannya**

Poin nomor 4 bukan formalitas. Itu inti latihannya.

### Yang paling penting dari modul ini

Prompt 0 sengaja tidak meminta CoCo membuat apa pun — hanya memeriksa struktur data. Kalau
langkah ini dilewati, kode yang dihasilkan sering salah karena CoCo menebak.

Perhatikan apakah CoCo menyebut bahwa tiga kolom ini **tidak boleh dipakai**:
`PAID_AMOUNT`, `SETTLEMENT_DATE`, `CLAIM_DECISION`. Ketiganya baru diketahui *setelah* klaim
diputuskan, jadi memakainya untuk memprediksi klaim baru adalah **kebocoran data** — model akan
tampak sangat akurat saat diuji, lalu gagal total di dunia nyata.

Kalau CoCo tidak menyebutnya, tanyakan langsung: *"apakah ada kolom yang menyebabkan data
leakage?"*

**Inilah yang tidak bisa didelegasikan.** LLM bisa menulis kode; memutuskan bahwa sebuah kolom
adalah kebocoran tetap pekerjaan Anda.

### Kalau prompting melenceng

Jangan berdebat panjang dengan LLM. Dua jalan keluar:

1. Perbaiki dengan satu prompt spesifik, misalnya *"tile ini salah, seharusnya pakai AVG bukan SUM"*
2. Buka `notebooks/02_ml_claim_severity_coco.ipynb` — itu hasil referensi dari keempat prompt
   ini, sudah diuji berjalan. Jalankan langsung dan lanjutkan

Hasil yang wajar: model dengan rata-rata kesalahan sekitar **Rp 25 juta**, dibandingkan
**Rp 110 juta** kalau kita hanya memakai rata-rata portofolio. Perbaikan sekitar 78%.

---

## Modul 4 — Membangun chatbot yang paham data dan dokumen

**Waktu: 35 menit · 3 file SQL**

### Apa yang kita bangun

Sebuah chatbot bernama **NLA Assist** yang bisa menjawab dua jenis pertanyaan yang sangat
berbeda:

| Jenis pertanyaan | Contoh | Sumber jawaban |
|---|---|---|
| **Angka** | "Berapa lapse rate per kanal?" | Tabel di database |
| **Aturan** | "Apakah pre-existing ditanggung di tahun pertama?" | Dokumen PDF |

Ini penting: jawaban pertanyaan kedua **tidak ada di database mana pun**. Ia hanya ada di
dokumen kebijakan. Chatbot yang hanya bisa satu jenis akan mengarang jawaban untuk jenis yang
lain — dan itu jauh lebih berbahaya daripada mengaku tidak tahu.

### 4a — `sql/04_cortex_search.sql`: PDF menjadi bisa dicari

Alurnya tiga langkah:

```
PDF  →  AI_PARSE_DOCUMENT  →  potong jadi bagian kecil  →  layanan pencarian
```

**Kenapa dipotong?** Model AI punya batas panjang teks yang bisa dibaca sekaligus. Selain itu
pencarian jadi lebih tepat kalau potongannya kecil namun tetap bermakna.

Statement yang layak Anda perhatikan:

```sql
SELECT AI_PARSE_DOCUMENT(
           TO_FILE('@RAW.NLA_DOC_STAGE', 'docs/NLA_Product_Brochure.pdf'),
           {'mode': 'LAYOUT', 'page_split': TRUE}
       ) AS parsed;
```

Klik hasilnya untuk memperbesar. Perhatikan **tabel di dalam PDF tetap berbentuk tabel** dalam
hasilnya, bukan teks acak. Itu yang dilakukan mode `LAYOUT`.

> Statement ini butuh sekitar 1–2 menit. Wajar — sedang ada model AI yang membaca PDF.

Verifikasi di akhir bagian pembuatan chunk:

| DOC_TYPE | CHUNKS |
|---|---|
| KEPATUHAN | 5 |
| KLAIM | 5 |
| PRODUK | 6 |
| UNDERWRITING | 5 |

Lalu uji pencariannya:

```sql
SELECT PARSE_JSON(
    SNOWFLAKE.CORTEX.SEARCH_PREVIEW(
        'NLA_HOL.AI.NLA_DOC_SEARCH',
        '{"query": "berapa lama masa tenggang pembayaran premi",
          "columns": ["doc_title", "page_number", "chunk_text"],
          "limit": 3}'
    )
):results AS hasil;
```

Jawaban yang benar menyebut **45 hari**, dengan nama dokumen dan nomor halamannya.

> **Kalau hasilnya kosong,** tunggu 30–60 detik lalu ulangi. Indeks pencarian butuh waktu
> sesaat untuk terbentuk.

### 4b — `sql/05_semantic_view.sql`: mengajari AI bahasa bisnis Anda

Tanpa langkah ini, AI harus menebak: apa itu "APE"? Kolom mana yang berisi premi? Bagaimana
tabel polis dihubungkan ke tabel klaim? Apakah "lapse rate" itu rata-rata atau jumlah?

Tebakan menghasilkan SQL yang **salah tapi terlihat benar** — risiko terbesar dari fitur
tanya-jawab bahasa natural.

Semantic View menetapkan semuanya sekali: nama bisnis, sinonim Bahasa Indonesia, cara tabel
saling terhubung, dan rumus tiap metrik.

File ini panjang, tapi 80% isinya adalah definisi yang berulang polanya. Baca satu bagian
`METRICS` untuk memahami bentuknya, lalu jalankan seluruh file.

Di akhir ada lima query uji. Yang menarik dari kelimanya: **tidak ada satu pun kata `JOIN`.**
Snowflake menyusun sendiri hubungan antar tabelnya.

Hasil uji pertama yang benar, sekitar:

| DISTRIBUTION_CHANNEL | LAPSE_RATE |
|---|---|
| TELEMARKETING | ~18,2 |
| DIGITAL | ~15,0 |
| BANCA_BRANCH | ~15,0 |

> **Jebakan sintaks yang perlu diketahui:** urutan bagian dalam `CREATE SEMANTIC VIEW` **wajib**
> `TABLES`, `RELATIONSHIPS`, `FACTS`, `DIMENSIONS`, `METRICS`. Ditukar sedikit saja akan gagal.

### 4c — `sql/06_cortex_agent.sql`: menggabungkan semuanya

File ini membuat chatbot-nya. Sebagian besar isinya **bukan kode, melainkan instruksi** dalam
Bahasa Indonesia. Itu memang proporsi yang benar — bagian tersulit membangun agent yang baik
adalah menulis instruksinya, bukan kodenya.

Tiga jenis instruksi di dalamnya:

| Bagian | Fungsinya |
|---|---|
| `orchestration` | Kapan pakai data, kapan pakai dokumen, kapan keduanya |
| `response` | Bahasa, format Rupiah, kapan wajib membuat grafik |
| `sample_questions` | Contoh pertanyaan yang muncul di antarmuka |

Jalankan seluruh file, lalu pastikan berhasil:

```sql
SHOW AGENTS IN SCHEMA AI;
```

### Mencoba chatbot-nya

Buka **AI & ML → Agents** → klik **NLA_ASSIST** → gunakan kotak percakapan di bawah halaman.

Coba **empat pertanyaan ini berurutan**. Urutannya disusun untuk menunjukkan kemampuan yang
makin dalam:

**1. Pertanyaan angka**
```
Bandingkan lapse rate antar kanal distribusi dan tampilkan chart-nya
```
Perhatikan: chatbot membuat grafik, dan otomatis hanya menghitung polis aktif — karena itu
tertulis di instruksinya.

**2. Pertanyaan aturan**
```
Apakah kondisi pre-existing ditanggung pada tahun pertama polis?
```
Jawabannya **24 bulan**, dengan sebutan nama dokumen dan nomor halaman. Angka ini tidak ada di
tabel mana pun.

**3. Gabungan — ini yang paling meyakinkan**
```
Bandingkan SLA klaim rawat inap menurut panduan dengan rata-rata hari penyelesaian aktual kita
```
Chatbot mengambil target SLA dari dokumen, menghitung angka aktual dari data, lalu
membandingkan keduanya. Satu pertanyaan, dua sumber, satu jawaban utuh.

**4. Memakai model dari Modul 2**
```
Berapa banyak polis berisiko lapse tinggi, dan berapa total premi yang berpotensi hilang?
```
Model machine learning yang Anda bangun sekarang bisa ditanya dengan bahasa sehari-hari.

**Bonus — uji kejujurannya:**
```
Berapa target penjualan NLA untuk kuartal depan?
```
Chatbot harus **mengaku tidak punya datanya**, bukan mengarang. Perilaku inilah yang menentukan
apakah sebuah agent layak dipakai di pekerjaan nyata.

**Modul 4 selesai.**

---

## Modul 5 — Dashboard dari prompt (demo)

**Waktu: 15 menit**

Modul ini biasanya **didemokan oleh fasilitator**, bukan dikerjakan peserta, karena fiturnya
masih *private preview* dan belum tersedia di semua akun.

Panduannya ada di [dashboard/DASHBOARD_PROMPTS.md](dashboard/DASHBOARD_PROMPTS.md) — berisi
enam prompt bertahap untuk membangun dashboard tanpa menulis SQL manual.

Kalau Anda ingin mencoba sendiri dan menu Dashboard tidak ada di workspace Anda, berarti
fiturnya belum aktif. Sebagai gantinya, buka
[dashboard/tile_queries.sql](dashboard/tile_queries.sql) — seluruh query untuk tiap kotak
dashboard ada di situ dan sudah diuji, jadi Anda tetap bisa melihat angkanya.

---

## Kalau ada yang error

### Tiga hal yang menyelesaikan 80% masalah pemula

**1. Cek Anda "berada di mana"**

```sql
SELECT CURRENT_ROLE(), CURRENT_WAREHOUSE(), CURRENT_DATABASE(), CURRENT_SCHEMA();
```

Kalau ada yang `NULL` atau salah, perbaiki:

```sql
USE ROLE ACCOUNTADMIN;
USE WAREHOUSE NLA_HOL_WH;
USE DATABASE NLA_HOL;
USE SCHEMA RAW;
```

**2. Pakai nama lengkap objek**

Daripada `POLICIES`, tulis `NLA_HOL.RAW.POLICIES`. Ini menghilangkan seluruh kelas error
*"object does not exist"*.

**3. Jalankan ulang dari awal file**

Semua file SQL dan notebook di lab ini aman dijalankan berulang.

### Tabel pesan error

| Pesan | Artinya | Solusi |
|---|---|---|
| `Object 'X' does not exist or not authorized` | Salah database/schema, atau objeknya memang belum dibuat | Pakai nama lengkap; pastikan file sebelumnya sudah dijalankan |
| `This session does not have a current database` | Belum `USE DATABASE` | Jalankan `USE DATABASE NLA_HOL;` |
| `Insufficient privileges` | Role Anda kurang | `USE ROLE ACCOUNTADMIN;` |
| `Repository URL not allowed` | Alamat di API integration tidak mencakup repo ini | Buat integration dengan prefix yang benar (Modul 0 langkah 1) |
| `Warehouse 'X' does not exist` | `00_setup.sql` belum dijalankan | Jalankan file itu lebih dulu |
| `Database 'NLA_HOL' does not exist or not authorized` **saat `.fit()` / `log_model()` di notebook** | Konteks session bergeser ke personal database (`USER$<user>.PUBLIC`). `snowflake.ml` membuat temporary procedure di schema aktif, dan procedure di personal database dieksekusi oleh role user-domain yang tidak punya akses ke `NLA_HOL` | Jalankan `session.sql("USE SCHEMA NLA_HOL.ML").collect()` lalu ulangi cell-nya. Notebook sudah menyediakan `use_ml()` di cell Setup |
| `Invalid argument types for function '...!"V2.EXPLAIN"'` | `EXPLAIN` adalah *table function*, jadi tipe argumennya harus persis `FLOAT` seperti signature model. Tabel hasil transformasi menyimpan sebagian kolom sebagai `NUMBER(38,12)`. `PREDICT` tidak terpengaruh karena scalar UDF melakukan cast implisit | Bungkus input dengan `as_float()` (sudah tersedia di cell Setup), atau jalankan ulang cell yang membuat `LAPSE_TRAIN_SET`/`LAPSE_TEST_SET` |
| Query menggantung lama | Warehouse sedang menyala dari kondisi mati | Tunggu 5–10 detik, ini normal |
| `name 'X' is not defined` (notebook) | Ada sel di atas yang belum dijalankan | Jalankan ulang dari sel 1 |
| Hasil `SEARCH_PREVIEW` kosong | Indeks pencarian belum siap | Tunggu 30–60 detik, ulangi |
| `Error: Too many Python functions in the query` | Rangkaian transformasi terlalu panjang | Sudah ditangani di notebook. Kalau muncul di kode Anda sendiri, simpan hasil antara ke tabel |

### Kalau lab terasa lambat

```sql
-- Perbesar mesin penghitung
ALTER WAREHOUSE NLA_HOL_WH SET WAREHOUSE_SIZE = 'LARGE';

-- Jangan lupa kecilkan lagi setelah selesai, ini memengaruhi biaya
ALTER WAREHOUSE NLA_HOL_WH SET WAREHOUSE_SIZE = 'MEDIUM';
```

### Kalau ingin mulai benar-benar dari nol

```sql
-- PERINGATAN: ini menghapus seluruh hasil kerja lab Anda
DROP DATABASE IF EXISTS NLA_HOL;
```

Lalu ulangi dari `sql/00_setup.sql`.

---

## Membersihkan setelah selesai

**Ini penting.** Beberapa objek yang Anda buat melakukan penyegaran otomatis secara berkala,
dan itu menimbulkan biaya walaupun Anda tidak sedang memakainya.

Buka `sql/99_teardown.sql` dan jalankan. Yang dibersihkan:

| Objek | Kenapa perlu dihapus |
|---|---|
| Compute pool | Paling mahal kalau tertinggal aktif |
| Model monitor | Menyegarkan diri setiap hari |
| Cortex Search service | Menyegarkan indeks secara berkala |
| Feature Store | Ditopang dynamic table yang juga menyegarkan diri |
| Database dan warehouse | Menyimpan penyimpanan dan bisa menyala tak sengaja |

Kalau Anda ingin menyimpan hasil kerjanya untuk dipelajari lagi, minimal matikan warehouse-nya:

```sql
ALTER WAREHOUSE NLA_HOL_WH SUSPEND;
```

---

## Setelah lab ini

Apa yang baru Anda kerjakan, dalam satu kalimat: **memindahkan data mentah menjadi model
machine learning yang dipakai bisnis, dan chatbot yang bisa menjawab pertanyaan tentang
keduanya — tanpa satu byte data pun meninggalkan Snowflake, dan tanpa satu server pun yang
harus Anda kelola.**

Tiga hal yang layak Anda coba sendiri berikutnya:

1. **Ubah satu fitur di Modul 2** dan lihat pengaruhnya ke AUC. Misalnya hapus fitur
   `PAY_AVG_DAYS_LATE` lalu latih ulang. Ini cara tercepat memahami fitur mana yang penting.
2. **Tambahkan satu metrik ke Semantic View**, lalu tanyakan ke chatbot dengan bahasa
   sehari-hari. Anda akan merasakan langsung bagaimana lapisan semantik bekerja.
3. **Ganti dokumen PDF-nya** dengan dokumen kebijakan asli milik tim Anda, lalu jalankan ulang
   Modul 4. Ini biasanya momen ketika manfaatnya terasa nyata.

Kalau ada langkah di tutorial ini yang membingungkan atau tidak sesuai dengan yang Anda lihat
di layar, itu masalah pada tutorialnya — sampaikan ke fasilitator Anda agar diperbaiki.
