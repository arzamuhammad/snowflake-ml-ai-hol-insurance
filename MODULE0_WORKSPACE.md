# Modul 0 — Membuat Workspace dari GitHub Repository (tanpa coding)

**Durasi: 15 menit — seluruhnya lewat Snowsight UI, tidak ada satu baris kode pun**

Tujuan: semua peserta punya salinan materi lab di dalam Snowflake, tersinkronisasi dengan
GitHub, tanpa instalasi apa pun di laptop.

---

## Kenapa Workspace

| Worksheet (klasik) | Workspace |
|---|---|
| Satu file SQL, tidak ada struktur folder | Struktur folder penuh: `.sql`, `.ipynb`, `.py`, `.md` |
| Tidak ada version control | Git-backed: Pull, Commit, Push langsung dari Snowsight |
| Tidak bisa menampung notebook | Notebook dan dashboard hidup di workspace yang sama |
| File tidak bisa dipakai SQL | File di workspace bisa **disalin langsung ke stage** dengan `COPY FILES` |

Poin terakhir itu yang membuat lab ini ringkas: begitu workspace terbentuk, data lab sudah
berada **di dalam** Snowflake. Tidak perlu mengunduh apa pun ke laptop, dan tidak perlu
menyambungkan Snowflake ke GitHub untuk kedua kalinya.

---

## Prasyarat — dan jawaban soal integration

Pertanyaan yang paling sering muncul: **"apakah butuh External Access Integration?"**

**Tidak.** Berikut pembagiannya:

| Jenis integration | Untuk apa | Dibutuhkan Modul 0? |
|---|---|---|
| **API INTEGRATION** (`git_https_api`) | Snowflake berbicara dengan **API Git provider** (GitHub, GitLab, Bitbucket) | **YA — wajib** |
| **EXTERNAL ACCESS INTEGRATION** | Trafik keluar dari **kode Anda** ke internet (contoh: `pip install`, memanggil REST API) | **TIDAK** |
| SECRET (PAT) | Autentikasi ke repo **privat** | Tidak — repo kita publik |
| STORAGE INTEGRATION | Akses ke S3 / Azure / GCS | Tidak |

Bedakan begini: **API integration untuk Git, External Access Integration untuk kode Anda yang
perlu internet.**

Kabar baiknya: **API integration bisa dibuat langsung dari dalam dialog**, tanpa menulis SQL —
langkah 4c di bawah.

### Checklist prasyarat

| Syarat | Detail |
|---|---|
| Role | Untuk membuat API integration baru perlu `CREATE INTEGRATION` (biasanya `ACCOUNTADMIN`). Lab ini memang memakai `ACCOUNTADMIN` |
| Repo | Tidak boleh kosong, dan maksimum 2 GB. Repo lab ini memenuhi keduanya |
| Autentikasi | Tidak perlu untuk repo publik |
| Warehouse | Warehouse aktif apa pun untuk menjalankan file SQL |

---

## Langkah

### 1. Buka Workspaces

Di sidebar kiri Snowsight, klik **Projects** → **Workspaces**.

### 2. Mulai membuat workspace

Klik tombol **+** di kanan atas, lalu pilih **Git Workspace**.

> Kalau menu yang muncul bertuliskan **From Git repository**, itu hal yang sama.
> Label tombol bisa sedikit berbeda antar rilis Snowsight.

### 3. Isi Repository URL

| Field | Isi dengan |
|---|---|
| **Repository URL** | `https://github.com/arzamuhammad/snowflake-ml-ai-hol-insurance` |

### 4. Pilih atau buat API Integration

**4a.** Klik dropdown **API Integration**.

**4b.** Kalau sudah ada integration yang alamatnya mencakup repo ini, pilih saja dan lanjut ke
langkah 5. Nama yang mungkin ada di akun Anda: `NLA_GITHUB_API_INT`.

**4c.** Kalau belum ada, klik **+ Create a new API integration** dan isi:

| Field | Isi dengan | Catatan |
|---|---|---|
| **Integration name** | `NLA_GITHUB_API_INT` | **Harus HURUF BESAR.** Huruf kecil akan ditolak |
| **Allowed domain** | `github.com` | Cukup domainnya, tanpa `https://` |

Klik **Create**.

> Integration ini hanya perlu dibuat **sekali per akun**. Peserta berikutnya cukup memilihnya
> dari dropdown.

### 5. Nama workspace — biarkan apa adanya

Snowsight sudah mengisi field **Workspace name** otomatis dengan nama repo:

| Field | Nilainya |
|---|---|
| **Workspace name** | `snowflake-ml-ai-hol-insurance` |

> **Jangan diubah.** File `sql/01_workspace_to_stage.sql` merujuk nama ini secara literal.
> Nama workspace bersifat *case-sensitive*, jadi kalau Anda menggantinya, Anda harus
> mengeditnya juga di file SQL tersebut.

### 6. Pilih metode autentikasi

Ada tiga kartu. Pilih **Public repository**.

| Kartu | Kapan dipakai |
|---|---|
| OAuth2 | Repo privat, ingin bisa push. Perlu otorisasi Snowflake GitHub App |
| Personal access token | Repo privat, autentikasi lewat SECRET berisi PAT |
| **Public repository** | **Pilih ini.** Repo publik, tanpa autentikasi |

> **Penting:** dengan opsi ini Anda **tidak bisa** commit dan push dari workspace — hanya
> **Pull**. Untuk workshop ini justru yang kita inginkan: peserta bebas bereksperimen tanpa
> risiko mengubah repo.

### 7. Klik Create, lalu tunggu sinkronisasi

Snowflake akan meng-clone repo. Proses ini biasanya beberapa detik.

### 8. Verifikasi

Panel kiri workspace harus menampilkan:

```
dashboard/     data/           docs/
module3_coco/  notebooks/      scripts/       sql/
README.md      TUTORIAL.md     FACILITATOR.md  MODULE0_WORKSPACE.md
```

Buka `sql/00_setup.sql` — file harus tampil dan bisa dijalankan.

Klik folder `data/`. Anda akan melihat 7 file. **Kalau file Parquet tampak kosong atau aneh
saat diklik, itu normal** — Parquet adalah format biner yang tidak bisa dibaca mata manusia.
Isinya akan kita buktikan di Modul 1.

### 9. Pilih warehouse

Di kanan atas editor, pilih warehouse mana pun untuk sekarang. Setelah `00_setup.sql`
dijalankan, pindah ke `NLA_HOL_WH`.

---

## Yang baru saja terjadi, dan mengapa itu penting

Workspace Anda sekarang punya **alamat yang bisa dibaca SQL**:

```
snow://workspace/USER$.PUBLIC."snowflake-ml-ai-hol-insurance"/versions/live/
```

Tiga bagian yang perlu dipahami:

| Bagian | Artinya |
|---|---|
| `USER$` | Singkatan untuk "database pribadi saya". Snowflake menerjemahkannya otomatis, jadi statement yang sama bisa dipakai semua peserta tanpa mengganti username |
| `"snowflake-ml-ai-hol-insurance"` | Nama workspace. **Wajib dalam tanda kutip ganda**, karena mengandung huruf kecil dan tanda hubung. Tanpa kutip, Snowflake akan meng-uppercase-nya dan namanya tidak akan cocok |
| `/versions/live/` | Keadaan file saat ini, termasuk perubahan yang belum di-commit |

Di Modul 1 kita akan memakai alamat itu untuk menyalin data ke stage dengan satu statement:

```sql
COPY FILES
    INTO @NLA_RAW_STAGE/data/
    FROM 'snow://workspace/USER$.PUBLIC."snowflake-ml-ai-hol-insurance"/versions/live/data/';
```

---

## Operasi Git di dalam Workspace

Tab **Changes** di atas panel file:

| Aksi | Kegunaan saat lab |
|---|---|
| **Pull** | Ambil update terbaru dari GitHub — dipakai kalau fasilitator memperbaiki sesuatu di tengah lab |
| **Fetch All** | Muat daftar branch baru dari remote |
| **Switch branch** | Berpindah branch |
| Commit / Push | Tidak tersedia untuk repo publik tanpa autentikasi |

Peserta hanya perlu **Pull**. Perubahan yang Anda buat di workspace bersifat lokal dan tidak
memengaruhi repo di GitHub.

---

## Troubleshooting

| Gejala | Penyebab | Solusi |
|---|---|---|
| `Repository URL not allowed` | Allowed domain pada API integration tidak mencakup `github.com` | Buat integration baru dengan allowed domain `github.com` |
| Nama integration ditolak | Anda memakai huruf kecil | Nama integration harus HURUF BESAR |
| Dropdown API Integration kosong | Role Anda tidak punya `USAGE` pada integration mana pun, dan tidak punya `CREATE INTEGRATION` | `USE ROLE ACCOUNTADMIN`, atau minta fasilitator membuat integration lebih dulu |
| `403` / `Insufficient privileges` saat Create | Role tidak punya `CREATE INTEGRATION` | Fasilitator membuat integration sekali sebagai `ACCOUNTADMIN` |
| `Empty repository is not supported` | Repo tidak punya branch | Pastikan URL repo benar |
| Tab Changes / tombol Git tidak muncul | Workspace dibuat sebagai workspace biasa, bukan dari Git | Hapus dan buat ulang lewat **+ → Git Workspace** |
| Tombol Push tidak aktif | Normal untuk mode Public repository | Bukan error |
| Folder `data/` tampak kosong | File Parquet berformat biner | Normal. Verifikasi lewat Modul 1 |
| Notebook `.ipynb` tidak bisa dijalankan | Notebooks on Container Runtime belum aktif di akun | Cek dengan tim akun Snowflake |

**Kalau perlu membuat API integration lewat SQL** (misalnya dropdown-nya kosong dan Anda ingin
menyiapkannya untuk seluruh peserta), jalankan ini sekali sebagai `ACCOUNTADMIN`:

```sql
CREATE API INTEGRATION IF NOT EXISTS NLA_GITHUB_API_INT
    API_PROVIDER         = git_https_api
    API_ALLOWED_PREFIXES = ('https://github.com/arzamuhammad/')
    ENABLED              = TRUE;
```

---

## Selanjutnya

Buka `sql/00_setup.sql` dan lanjut ke **Modul 1 — Ingestion**.
