# Modul 5 — Membangun AI BI Dashboard Hanya dengan Prompt

**Durasi: 15 menit · Ini demo fasilitator, bukan hands-on peserta**

> **PRIVATE PREVIEW.** Dashboards 2.0 (Cowork Dashboards / Artifacts 2.0) masih private
> preview dan hanya tersedia di akun tertentu. Pastikan akun demo Anda sudah enrolled
> **sebelum** workshop. Jangan dipakai untuk produksi.

---

## Kenapa modul ini ada

Selama dua jam sebelumnya kita membangun model dan agent. Pertanyaan yang wajar muncul dari
tim analyst dan aktuaria adalah: *"lalu bagaimana saya melihat semua ini setiap hari?"*

Jawabannya bukan "ekspor ke Excel", dan bukan juga "beli lisensi BI tambahan". Dashboard
dibangun di tempat yang sama, dengan tata kelola yang sama, dan — ini bagian yang membuat
orang mengangkat kepala — **dibangun dengan mendeskripsikannya**.

Tiga hal yang perlu ditegaskan ke audiens:

| Aspek | Dashboards 2.0 | BI tradisional |
|---|---|---|
| Cara membangun | Deskripsikan, CoCo yang menyusun tile dan SQL | Drag-drop manual per widget |
| Eksekusi | Caller's rights — query jalan dengan hak akses **penonton** | Umumnya satu service account untuk semua |
| Konsumsi | Penonton bisa **bertanya lanjutan** pada tile mana pun | Statis; butuh permintaan view baru |
| Data | Live di warehouse, tanpa extract | Sering perlu extract atau cube |

Poin caller's rights layak ditekankan ke tim kepatuhan: dashboard tidak bisa menjadi celah
kebocoran data, karena penonton yang tidak punya akses ke tabel akan melihat tile kosong.

---

## Persiapan sebelum demo (lakukan H-1)

1. Pastikan Dashboards 2.0 aktif di akun Anda.
2. Pastikan Modul 2 sudah dijalankan sehingga `ANALYTICS.LAPSE_RISK_SCORES` berisi data —
   tile risiko lapse adalah puncak demo, dan tile kosong akan mematikan momennya.
3. Cek privilege deploy:

```sql
SHOW GRANTS TO ROLE PUBLIC;
-- MANAGE ARTIFACT PUBLICATION diberikan ke PUBLIC secara default.
-- Untuk mengkurasi siapa yang boleh deploy:
--   REVOKE MANAGE ARTIFACT PUBLICATION FROM ROLE PUBLIC;
--   GRANT  MANAGE ARTIFACT PUBLICATION TO ROLE <role_analyst>;
```

4. Siapkan `dashboard/tile_queries.sql` di tab terpisah sebagai jaring aman. Seluruh SQL di
   file itu sudah divalidasi terhadap data lab.

---

## Alur demo

Snowsight → **Projects** → **Workspaces** → buka workspace `snowflake-ml-ai-hol-insurance` →
**+ Add new** → **Dashboard** → beri nama `NLA Portfolio Overview`.

Lalu buka CoCo di panel kanan dan jalankan prompt berikut **berurutan**. Jangan menempelkan
semuanya sekaligus — nilai demonya justru pada iterasi bertahap yang terlihat.

---

### Prompt 1 — Kerangka dashboard

```
Buat dashboard executive overview untuk portofolio Nusantara Life Assurance
memakai view NLA_HOL.ANALYTICS.V_POLICY_360.

Mulai dengan satu baris scorecard di paling atas berisi empat KPI:
- Jumlah polis aktif (POLICY_STATUS = 'INFORCE')
- Total APE polis inforce, tampilkan dalam miliar Rupiah
- Persistency rate dalam persen, yaitu (1 - rata-rata LAPSED_NEXT_12M) x 100
- Claim ratio dalam persen, yaitu total_claim_paid dibagi total_premium_paid

Di bawahnya, tambahkan line chart tren APE bulanan selama 24 bulan terakhir
berdasarkan bulan penerbitan polis, dalam miliar Rupiah.
```

**Yang perlu ditunjukkan:** CoCo menulis SQL-nya sendiri, memilih tipe tile scorecard tanpa
diminta, dan menempatkannya di grid. Buka tile editor dan **tunjukkan SQL-nya** — ini bukan
kotak hitam, dan analyst tetap bisa mengaudit serta menyuntingnya.

---

### Prompt 2 — Lengkapi tile

```
Tambahkan tiga tile lagi:

1. Donut chart komposisi APE per PRODUCT_FAMILY untuk polis inforce
2. Stacked bar chart jumlah polis baru per bulan, ditumpuk menurut
   DISTRIBUTION_CHANNEL, 12 bulan terakhir
3. Bar chart lapse rate per POLICY_YEAR untuk tahun polis 1 sampai 8,
   dalam persen

Tata letaknya: donut dan stacked bar berdampingan, lalu bar chart lapse rate
selebar penuh di bawahnya.
```

---

### Prompt 3 — Sentuhan yang membuat dashboard bermakna

```
Pada bar chart lapse rate, tambahkan garis referensi horizontal di angka 15.
Itu adalah ambang batas lapse rate polis tahun pertama menurut SOP kepatuhan
NLA. Beri label garisnya "Ambang batas kepatuhan 15%".
```

**Ini momen terbaik di modul ini.** Angka 15% berasal dari **dokumen PDF** yang kita parse di
Modul 4 — bukan dari tabel mana pun. Sebutkan itu secara eksplisit: konteks bisnis dari
dokumen kini muncul di dashboard sebagai garis batas yang bisa dilihat semua orang.

---

### Prompt 4 — Filter

```
Tambahkan tiga filter tingkat dashboard:
- channel, multi-select, nilainya dari kolom DISTRIBUTION_CHANNEL
- province, multi-select, nilainya dari kolom PROVINCE
- product_family, multi-select, dengan nilai statis UNIT_LINK, ENDOWMENT,
  TERM_LIFE, HEALTH_RIDER, CI_RIDER

Hubungkan ketiganya ke semua tile yang relevan.
```

**Yang perlu ditunjukkan:** pilih `TELEMARKETING` pada filter channel. Seluruh tile ikut
berubah, dan bar chart lapse rate sekarang **menembus garis 15%**. Satu klik, satu temuan
bisnis. Inilah yang membedakan dashboard interaktif dari laporan statis.

Tunjukkan juga SQL tile setelah filter terpasang: placeholder `{{ filter('channel') }}`
disuntikkan ke klausa WHERE, dan nilainya dikirim sebagai **query parameter** — aman dari
SQL injection.

---

### Prompt 5 — Hubungkan dengan model ML

```
Tambahkan tabel berisi 30 polis dengan probabilitas lapse tertinggi dari
NLA_HOL.ANALYTICS.LAPSE_RISK_SCORES, dijoin ke V_POLICY_360.

Kolom yang ditampilkan: nomor polis, nama nasabah, produk, kanal, provinsi,
premi tahunan dalam juta Rupiah, rata-rata hari terlambat bayar, jumlah sinyal
surrender, probabilitas lapse dalam persen, dan band risiko.

Beri judul tile "Daftar Kerja Retensi - Prioritas Model ML".
```

**Yang perlu ditunjukkan:** ini menutup seluruh lingkaran workshop. Model yang dibangun di
Modul 2 sekarang menjadi daftar kerja harian tim retensi — bukan angka akurasi di notebook
yang tidak pernah dipakai siapa pun.

---

### Prompt 6 — Rapikan

```
Tambahkan tile markdown di paling atas dengan judul
"Nusantara Life Assurance - Portfolio Overview" dan satu baris keterangan bahwa
tile Daftar Kerja Retensi berasal dari model NLA_LAPSE_MODEL versi V2.

Lalu gunakan palet warna yang konsisten untuk seluruh chart.
```

---

## Deploy ke Cowork

Panel project → **Deploy**, lalu periksa:

| Field | Yang perlu diperiksa |
|---|---|
| App title | `NLA Portfolio Overview` |
| Location | Database dan schema tempat artifact dibuat |
| Execution | Query warehouse — pakai `NLA_HOL_WH` |
| Sharing | Role penerima. **Jangan** langsung ke PUBLIC |

Klik **Deploy**. Pemegang role penerima langsung melihatnya di Cowork pada bagian
**Shared with me**, tanpa perlu tindakan apa pun dari mereka.

**Penting untuk dijelaskan — dua aksi yang berbeda:**

| Aksi | Efeknya |
|---|---|
| **Publish changes** | Perubahan terlihat oleh kolaborator di workspace. Konsumen di Cowork **tidak** terpengaruh |
| **Deploy** | Versi baru dikirim ke Cowork; semua konsumen langsung melihatnya |

---

## Penutup demo: tanya lanjutan pada tile

Buka dashboard di Cowork, klik tile lapse rate, lalu ajukan pertanyaan lanjutan:

```
Kenapa lapse rate di tahun polis kedua paling tinggi?
```

```
Polis telemarketing mana yang paling berkontribusi pada angka ini?
```

Ini inti dari "AI BI": penonton **tidak perlu meminta view baru** dan tidak perlu menunggu
tim data. Mereka bertanya di tempat, pada tile yang sedang mereka lihat.

Tutup dengan satu kalimat yang jujur: *"dashboard ini dibangun dalam sepuluh menit tanpa
menulis satu baris SQL pun secara manual — tapi setiap SQL yang dihasilkan tetap bisa dibuka,
diaudit, dan disunting oleh tim data."*

---

## Kalau prompting melenceng saat live

Jangan panik dan jangan berdebat dengan LLM di depan audiens. Dua jalan keluar:

1. Perbaiki dengan satu prompt korektif yang spesifik, misalnya *"tile lapse rate salah,
   seharusnya AVG(LAPSED_NEXT_12M) * 100 bukan SUM"*. Perbaikan yang terlihat justru
   memperkuat kredibilitas: ini alat kerja, bukan sihir.
2. Kalau sudah dua kali gagal, buka `dashboard/tile_queries.sql`, tempel SQL yang sudah
   tervalidasi ke tile secara manual, dan lanjutkan. Katakan apa adanya bahwa Anda beralih
   ke jalur manual — audiens teknis menghargai kejujuran itu.

---

## Batasan yang perlu disebutkan

- **Geospatial map chart belum didukung** di private preview. Jangan menjanjikan peta
  sebaran provinsi.
- Nilai filter diambil **on demand** dengan kredensial penonton, jadi filter di atas kolom
  berkardinalitas sangat tinggi bisa lambat. Solusinya: sandarkan filter pada tabel
  pre-agregasi atau dynamic table.
- Caller's rights berarti **compute per penonton**. Cache tidak dibagi antar pengguna. Ini
  konsekuensi wajar dari model keamanannya, dan layak disampaikan ke tim yang mengelola biaya.
