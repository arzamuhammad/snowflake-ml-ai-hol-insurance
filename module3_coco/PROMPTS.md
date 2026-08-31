# Modul 3 — Membangun Model ML Kedua Hanya dengan Prompt

**Durasi: 15 menit · Use case: Claim Severity Prediction (regresi)**

---

## Konteks

Di Modul 2 kita membangun model lapse secara manual, sel demi sel. Itu penting untuk memahami
apa yang sebenarnya terjadi.

Modul ini menunjukkan sisi lain: **seorang aktuaris atau analyst yang tidak menulis Python
setiap hari tetap bisa membangun model produksi** — dengan mendeskripsikan apa yang diinginkan
kepada CoCo (Cortex Code) di dalam Snowsight Workspace.

### Masalah bisnis

Ketika klaim masuk dan berstatus `PENDING`, aktuaria perlu tahu **perkiraan nilai klaim
(incurred amount)** untuk membentuk cadangan (IBNR/reserve) sebelum keputusan final keluar.
Menebak dengan rata-rata portofolio menghasilkan cadangan yang terlalu besar untuk klaim
kecil dan terlalu kecil untuk klaim besar.

Target prediksi: `CLAIMS.INCURRED_AMOUNT`. Ini masalah **regresi**, berbeda dari Modul 2.

### Cara memakai modul ini

1. Buka CoCo di Snowsight Workspace (ikon CoCo di panel kanan).
2. Salin prompt di bawah **satu per satu**, secara berurutan.
3. Setelah setiap prompt, **baca kode yang dihasilkan sebelum menjalankannya.** Ini bagian
   terpenting dari latihan — Anda tetap engineer yang bertanggung jawab, bukan penonton.

   > CoCo bersifat *agentic*: kalau diminta "buat tabel", ia akan langsung
   > mengeksekusi SQL-nya dan hanya melaporkan hasilnya. Karena itu setiap prompt
   > di bawah diakhiri instruksi **"tampilkan kodenya dan jangan dijalankan"** -
   > tanpa itu tidak ada kode yang bisa Anda tinjau, dan inti latihan ini hilang.
4. Verifikasi dengan query di kolom "Cara verifikasi".

> **Catatan realistis untuk fasilitator:** LLM tidak deterministik. Kode yang muncul mungkin
> berbeda dari sesi ke sesi. Jika ada yang tidak jalan, jangan panik — perbaiki dengan prompt
> lanjutan. Itu justru demonstrasi alur kerja yang sebenarnya. Notebook
> `notebooks/02_ml_claim_severity_coco.ipynb` tersedia sebagai jaring aman.

---

## Prompt 0 — Beri konteks lebih dulu

Prompt pertama bukan untuk membuat apa pun, tapi memastikan CoCo memahami data Anda. Melewati
langkah ini adalah penyebab paling umum kode yang salah.

```
Saya bekerja di database NLA_HOL pada akun Snowflake ini, sebagai ACCOUNTADMIN
dengan warehouse NLA_HOL_WH.

Tolong periksa struktur tabel berikut dan ringkas untuk saya:
- NLA_HOL.RAW.CLAIMS
- NLA_HOL.RAW.POLICIES
- NLA_HOL.RAW.CUSTOMERS
- NLA_HOL.RAW.PRODUCTS

Saya ingin membangun model regresi untuk memprediksi CLAIMS.INCURRED_AMOUNT
(estimasi nilai klaim) pada klaim non-kematian. Jangan tulis kode dulu —
cukup jelaskan kolom mana yang relevan sebagai fitur dan mana yang berisiko
menyebabkan data leakage.
```

**Apa yang harus terlihat:** CoCo menjalankan `DESCRIBE TABLE`, lalu menyebut bahwa
`PAID_AMOUNT`, `SETTLEMENT_DATE`, dan `CLAIM_DECISION` adalah **kebocoran** — semuanya hanya
diketahui *setelah* klaim diputuskan, sehingga tidak boleh dipakai memprediksi klaim baru.

**Jika CoCo tidak menyebut leakage,** tanyakan langsung: *"apakah ada kolom yang menyebabkan
data leakage?"* Ini pelajaran yang layak ditonjolkan di depan audiens.

---

## Prompt 1 — Feature engineering

```
Buat tabel NLA_HOL.ML.CLAIM_SEVERITY_FEATURES dengan SQL.

Satu baris per klaim, hanya untuk klaim dengan CLAIM_TYPE <> 'DEATH'
dan CLAIM_DECISION = 'APPROVED' (ini data historis untuk training).

Kolom yang saya inginkan:
- CLAIM_ID sebagai kunci
- Dari CLAIMS: CLAIM_TYPE, DIAGNOSIS_GROUP, HOSPITAL_TIER,
  LENGTH_OF_STAY_DAYS, MONTHS_SINCE_ISSUE, IS_CASHLESS
- Dari POLICIES: SUM_ASSURED, ANNUAL_PREMIUM, RIDER_COUNT, POLICY_YEAR,
  DISTRIBUTION_CHANNEL
- Dari PRODUCTS: PRODUCT_FAMILY
- Dari CUSTOMERS: AGE, GENDER, IS_SMOKER, OCCUPATION_CLASS, PROVINCE
- Fitur turunan: rasio LENGTH_OF_STAY_DAYS terhadap rata-rata lama rawat
  pada DIAGNOSIS_GROUP yang sama
- INCURRED_AMOUNT sebagai target

Jangan sertakan PAID_AMOUNT, SETTLEMENT_DATE, atau CLAIM_DECISION —
ketiganya menyebabkan data leakage.

Setelah tabel dibuat, tampilkan jumlah baris dan statistik deskriptif
INCURRED_AMOUNT (min, median, p95, max).

Ikuti daftar kolom di atas apa adanya. Kalau menurut Anda ada yang perlu
ditambahkan atau diperbaiki, sebutkan sebagai catatan di akhir - jangan
diubah sendiri.

Tampilkan kode lengkapnya lebih dulu dan jangan langsung dijalankan - saya
yang akan menyalinnya ke cell notebook dan menjalankannya sendiri.
```

**Cara verifikasi:**

```sql
SELECT COUNT(*) AS n_rows,
       COUNT(DISTINCT CLAIM_ID) AS n_claims,
       ROUND(MIN(INCURRED_AMOUNT)/1e6, 1)                              AS min_jt,
       ROUND(MEDIAN(INCURRED_AMOUNT)/1e6, 1)                           AS median_jt,
       ROUND(PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY INCURRED_AMOUNT)/1e6, 1) AS p95_jt,
       ROUND(MAX(INCURRED_AMOUNT)/1e6, 1)                              AS max_jt
FROM NLA_HOL.ML.CLAIM_SEVERITY_FEATURES;
```

Harapan: sekitar 4.000–5.000 baris, `n_rows = n_claims`, dan distribusi yang **sangat miring
ke kanan** (median jauh di bawah p95). Kemiringan ini penting untuk prompt berikutnya.

---

## Prompt 2 — Model training

```
Latih model regresi untuk memprediksi INCURRED_AMOUNT dari
NLA_HOL.ML.CLAIM_SEVERITY_FEATURES.

Ketentuan:
- Gunakan snowflake.ml.modeling (bukan sklearn lokal) supaya training
  berjalan di dalam warehouse
- Bandingkan dua model: XGBRegressor dan RandomForestRegressor
- Karena target sangat miring ke kanan, latih pada log1p(INCURRED_AMOUNT)
  lalu balikkan dengan expm1 saat evaluasi
- One-hot encode kolom kategorikal dan standardize kolom numerik
  memakai snowflake.ml.modeling.preprocessing dalam satu Pipeline
- Split 75/25 dengan seed 42
- Laporkan MAE, RMSE, dan R2 dalam Rupiah (bukan skala log)
- Buat chart scatter actual versus predicted dengan garis diagonal ideal,
  dan bar chart perbandingan MAE kedua model

Tulis sebagai notebook Python cell, jelaskan setiap langkah singkat.

Tampilkan kode lengkapnya lebih dulu dan jangan langsung dijalankan - saya
yang akan menyalinnya ke cell notebook dan menjalankannya sendiri.
```

**Apa yang harus terlihat:** CoCo memilih `snowflake.ml.modeling.xgboost.XGBRegressor`,
membangun `Pipeline`, dan menghasilkan chart. Ekspektasi realistis: **R2 sekitar 0,75–0,90**
dan MAE puluhan juta Rupiah — severity klaim memang sulit diprediksi presisi.

**Tanyakan ini ke CoCo di depan audiens:**

```
Kenapa MAE-nya masih puluhan juta Rupiah? Apakah itu wajar untuk
prediksi severity klaim asuransi kesehatan, dan fitur apa yang
paling mungkin memperbaikinya?
```

Jawabannya akan menyinggung heteroskedastisitas dan variasi biaya rumah sakit — bahan diskusi
bagus untuk tim aktuaria.

---

## Prompt 3 — Deployment dan versioning

```
Registrasikan model terbaik ke Snowflake Model Registry di
NLA_HOL.ML dengan nama NLA_CLAIM_SEVERITY_MODEL versi V1.

Ketentuan:
- Sertakan sample_input_data supaya signature ter-infer
- Simpan metrik MAE, RMSE, dan R2 pada version tersebut
- Set task ke TABULAR_REGRESSION
- Set target_platforms ke WAREHOUSE saja, jangan SNOWPARK_CONTAINER_SERVICES
- Jadikan V1 sebagai versi default (champion)
- Tampilkan hasil show_versions()
- Terakhir, tunjukkan cara memanggil model ini dari SQL murni tanpa Python

Tampilkan kode lengkapnya lebih dulu dan jangan langsung dijalankan - saya
yang akan menyalinnya ke cell notebook dan menjalankannya sendiri.
```

**Cara verifikasi:**

```sql
SHOW MODELS IN SCHEMA NLA_HOL.ML;
SHOW VERSIONS IN MODEL NLA_HOL.ML.NLA_CLAIM_SEVERITY_MODEL;
```

Titik yang perlu ditekankan ke audiens: model ini sekarang **object database**. Ia tunduk pada
RBAC yang sama dengan tabel, punya lineage, ikut dalam replikasi, dan bisa dipanggil dari SQL.
Bukan file `.pkl` di suatu folder yang tidak jelas siapa pemiliknya.

---

## Prompt 4 — Inference untuk estimasi cadangan

```
Sekarang gunakan model tersebut untuk kebutuhan bisnis nyata.

Ambil semua klaim di NLA_HOL.RAW.CLAIMS yang CLAIM_DECISION = 'PENDING'
dan CLAIM_TYPE <> 'DEATH'. Bangun fitur untuk klaim-klaim tersebut dengan
logika yang SAMA PERSIS seperti CLAIM_SEVERITY_FEATURES, lalu skor dengan
NLA_CLAIM_SEVERITY_MODEL versi V1.

Simpan hasilnya sebagai tabel NLA_HOL.ANALYTICS.CLAIM_RESERVE_ESTIMATE
dengan kolom:
CLAIM_ID, POLICY_ID, CLAIM_TYPE, DIAGNOSIS_GROUP, NOTIFICATION_DATE,
ESTIMATED_INCURRED, RESERVE_BAND (LOW jika < 50 juta, MEDIUM jika
50-200 juta, HIGH jika di atas 200 juta), SCORED_AT, MODEL_VERSION.

Setelah itu tampilkan total estimasi cadangan per CLAIM_TYPE dan
per RESERVE_BAND, dan buatkan chart-nya.

Ikuti daftar kolom di atas apa adanya. Kalau menurut Anda ada yang perlu
ditambahkan atau diperbaiki, sebutkan sebagai catatan di akhir - jangan
diubah sendiri.

Tampilkan kode lengkapnya lebih dulu dan jangan langsung dijalankan - saya
yang akan menyalinnya ke cell notebook dan menjalankannya sendiri.
```

**Cara verifikasi:**

```sql
SELECT RESERVE_BAND,
       COUNT(*)                                        AS n_claims,
       TO_VARCHAR(ROUND(SUM(ESTIMATED_INCURRED)/1e9, 2)) || ' miliar' AS total_reserve
FROM   NLA_HOL.ANALYTICS.CLAIM_RESERVE_ESTIMATE
GROUP  BY 1
ORDER  BY SUM(ESTIMATED_INCURRED) DESC;
```

Harapan: sekitar 400–650 klaim PENDING dengan total estimasi cadangan puluhan miliar Rupiah.

**Pertanyaan penutup yang bagus untuk ditanyakan ke CoCo:**

```
Apakah ada risiko training/serving skew pada pipeline yang baru kita buat?
Bagaimana cara Feature Store mencegahnya, dan bagaimana saya memindahkan
fitur claim severity ini ke Feature Store?
```

Ini menutup lingkaran dengan Modul 2 dan menunjukkan CoCo bisa menjadi lawan bicara arsitektur,
bukan hanya generator kode.

---

## Prompt bonus (jika waktu tersisa)

```
Buatkan Snowflake Task yang menjalankan ulang scoring cadangan klaim
ini setiap hari pukul 02:00 WIB, dan kirim email notification kalau
total estimasi cadangan naik lebih dari 20 persen dibanding hari
sebelumnya.

Tampilkan kode lengkapnya lebih dulu dan jangan langsung dijalankan - saya
yang akan menyalinnya ke cell notebook dan menjalankannya sendiri.
```

Ini mendemonstrasikan bahwa jalur dari eksperimen ke pipeline terjadwal tidak memerlukan
tool orkestrasi terpisah.

---

## Apa yang sebenarnya sedang didemonstrasikan

| Aspek | Modul 2 (manual) | Modul 3 (CoCo) |
|---|---|---|
| Waktu | 45 menit | 15 menit |
| Kendali | Penuh, tiap baris | Diarahkan lewat prompt, ditinjau manusia |
| Kapan dipakai | Model inti, perlu dipertanggungjawabkan ke regulator | Eksplorasi cepat, model pendukung, prototyping |
| Siapa yang bisa | Data scientist | Analyst dan aktuaris |

**Pesan pentingnya bukan "CoCo menggantikan data scientist".** Pesannya: pekerjaan
boilerplate — boilerplate `Pipeline`, sintaks `log_model`, kode chart — bisa didelegasikan,
sehingga waktu data scientist dipakai untuk hal yang benar-benar penting: definisi masalah,
pemilihan fitur, dan menilai apakah modelnya layak dipercaya.

Yang tetap **tidak bisa** didelegasikan: memutuskan bahwa `PAID_AMOUNT` adalah kebocoran,
memutuskan threshold mana yang tepat secara bisnis, dan memutuskan model ini boleh dipakai
mengambil keputusan yang berdampak ke nasabah.
