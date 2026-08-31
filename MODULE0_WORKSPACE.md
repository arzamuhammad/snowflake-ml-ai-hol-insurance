# Modul 0 — Membuat Workspace dari GitHub Repository (tanpa coding)

**Durasi: 15 menit — seluruhnya lewat Snowsight UI, tidak ada satu baris kode pun**

Tujuan: semua peserta punya salinan materi lab di dalam Snowflake, tersinkronisasi dengan GitHub, tanpa instalasi lokal apa pun.

---

## Kenapa Workspace, bukan Worksheet

| Worksheet (klasik) | Workspace |
|---|---|
| Satu file SQL, tidak ada struktur folder | Struktur folder penuh: `.sql`, `.ipynb`, `.py`, `.md`, `.dash` |
| Tidak ada version control | Git-backed: Pull, Commit, Push langsung dari Snowsight |
| Sulit kolaborasi | Bisa dibagikan atau dihubungkan ke repo tim |
| Tidak bisa menampung notebook | Notebook, Streamlit, dan dashboard hidup di workspace yang sama |

Workspace adalah padanan terdekat dari sebuah "project" — bedanya isinya kode yang bisa di-review dan di-diff, bukan konfigurasi GUI yang tersembunyi.

---

## Prasyarat — dan jawaban soal integration

Pertanyaan yang paling sering muncul: **"apakah butuh External Access Integration?"**

**Tidak.** Berikut pembagiannya:

| Jenis integration | Untuk apa | Dibutuhkan Modul 0? |
|---|---|---|
| **API INTEGRATION** (`API_PROVIDER = git_https_api`) | Snowflake berbicara dengan **API Git provider** (GitHub, GitLab, Bitbucket, Azure DevOps) | **YA — wajib** |
| **EXTERNAL ACCESS INTEGRATION** | Trafik keluar dari **UDF, stored procedure, notebook, atau SPCS** ke internet (contoh: `pip install` dari PyPI, memanggil REST API pihak ketiga) | **TIDAK** |
| SECRET (PAT) | Autentikasi ke repo **privat** | Tidak — repo kita publik |
| STORAGE INTEGRATION | Akses ke S3/Azure/GCS | Tidak |

Keduanya sering tertukar karena namanya mirip dan keduanya "menghubungkan Snowflake ke luar". Bedakan begini: **API integration itu untuk Git, External Access Integration itu untuk kode Anda yang perlu internet.**

### Checklist prasyarat lengkap

| Syarat | Detail |
|---|---|
| Role | Punya `USAGE` pada API integration. Untuk **membuat** API integration baru perlu `CREATE INTEGRATION` (biasanya `ACCOUNTADMIN`). Di lab ini kita memang memakai `ACCOUNTADMIN`. |
| API integration | Ada, `ENABLED = TRUE`, dan `API_ALLOWED_PREFIXES` mencakup URL repo |
| Repo | **Tidak boleh kosong** — harus punya minimal satu branch. Maksimum **2 GB** |
| Autentikasi | Tidak perlu untuk repo publik |
| Warehouse | Warehouse aktif apa pun untuk menjalankan file SQL |

### Cara memeriksa kesiapan (satu perintah, bukan menebak)

Jalankan di worksheet mana pun:

```sql
SHOW INTEGRATIONS LIKE '%GIT%';
```

Cari baris dengan `type = EXTERNAL_API` dan `category = API`. Lalu periksa prefix-nya:

```sql
DESC INTEGRATION NLA_GITHUB_API_INT;
```

Pada baris `API_ALLOWED_PREFIXES`, nilainya harus mencakup URL repo kita. Contoh yang cocok:
- `https://github.com/arzamuhammad/` — cocok
- `https://github.com` — cocok (lebih luas)
- `https://github.com/Snowflake-Labs/` — **tidak cocok**, akan gagal

**Kalau belum ada integration yang cocok**, jalankan satu statement ini sebagai `ACCOUNTADMIN`:

```sql
CREATE API INTEGRATION IF NOT EXISTS NLA_GITHUB_API_INT
    API_PROVIDER         = git_https_api
    API_ALLOWED_PREFIXES = ('https://github.com/arzamuhammad/')
    ENABLED              = TRUE;
```

> Ini satu-satunya SQL di Modul 0, dan hanya perlu dijalankan **sekali per akun** oleh fasilitator. Setelah itu semua peserta cukup memilihnya dari dropdown.

---

## Langkah (UI, tanpa coding)

### 1. Buka Workspaces

Snowsight → navigasi kiri → **Projects** → **Workspaces**.

### 2. Pilih From Git repository

Pada menu Workspaces, pilih **From Git repository**.

### 3. Isi form

| Field | Nilai |
|---|---|
| **Repository URL** | `https://github.com/arzamuhammad/snowflake-ml-ai-hol-insurance` |
| **Workspace name** | `NLA_ML_AI_HOL` |
| **API Integration** | Pilih `NLA_GITHUB_API_INT` dari dropdown |

### 4. Pilih metode autentikasi

Ada tiga kartu. Pilih **Public repository**.

| Kartu | Kapan dipakai |
|---|---|
| OAuth2 | Repo privat, ingin bisa push. Perlu otorisasi Snowflake GitHub App |
| Personal access token | Repo privat, autentikasi lewat SECRET berisi PAT |
| **Public repository** | **Pilih ini.** Repo publik, tanpa autentikasi |

> **Penting:** dengan opsi Public repository, Anda **tidak bisa** commit dan push dari workspace — hanya **Pull**. Untuk workshop ini justru yang kita inginkan: peserta bebas bereksperimen tanpa risiko mengubah repo.

### 5. Klik Create

### 6. Verifikasi

Panel kiri workspace harus menampilkan:

```
dashboard/     data/           docs/
module3_coco/  notebooks/      scripts/       sql/
README.md      FACILITATOR.md  MODULE0_WORKSPACE.md  ...
```

Buka `sql/00_setup.sql` — file harus tampil dan bisa dijalankan.

### 7. Pilih warehouse

Di kanan atas editor, pilih warehouse mana pun untuk sekarang. Setelah `00_setup.sql` dijalankan, pindah ke `NLA_HOL_WH`.

---

## Operasi Git di dalam Workspace

Tab **Changes** di atas panel file:

| Aksi | Kegunaan saat lab |
|---|---|
| **Pull** | Ambil update terbaru dari GitHub — dipakai kalau fasilitator memperbaiki sesuatu di tengah lab |
| **Fetch All** | Muat daftar branch baru dari remote |
| **Switch branch** | Berpindah branch |
| Commit / Push | Tidak tersedia untuk repo publik tanpa autentikasi |

Peserta hanya perlu **Pull**. Perubahan yang Anda buat di workspace bersifat lokal dan tidak memengaruhi repo di GitHub.

---

## Troubleshooting

| Gejala | Penyebab | Solusi |
|---|---|---|
| `Repository URL not allowed` | `API_ALLOWED_PREFIXES` tidak mencakup URL repo | `DESC INTEGRATION <nama>`, lalu buat integration dengan prefix yang benar |
| Dropdown API Integration kosong | Role Anda tidak punya `USAGE` pada integration mana pun | Minta `GRANT USAGE ON INTEGRATION <nama> TO ROLE <role>` |
| `403` atau `Insufficient privileges` saat Create | Role tidak punya `CREATE INTEGRATION` dan tidak ada integration siap pakai | Fasilitator membuat integration lebih dulu sebagai `ACCOUNTADMIN` |
| `Empty repository is not supported` | Repo tidak punya branch | Pastikan repo punya branch `main` berisi commit |
| Tab Changes / tombol Git tidak muncul | Workspace dibuat sebagai workspace lokal, bukan dari Git | Hapus dan buat ulang lewat **From Git repository** |
| Tombol Push tidak aktif | Normal untuk mode Public repository | Bukan error. Gunakan OAuth2 jika memang perlu push |
| Folder `data/` tampak kosong / tidak bisa dibuka | File Parquet berformat biner, tidak bisa dipratinjau | Normal. Verifikasi lewat `LS @NLA_GIT_REPO/...` di Modul 1 |
| Notebook `.ipynb` tidak bisa dijalankan | Notebooks on Container Runtime belum aktif di akun | Cek dengan tim akun Snowflake |

---

## Selanjutnya

Buka `sql/00_setup.sql` dan lanjut ke **Modul 1 — Ingestion**.
