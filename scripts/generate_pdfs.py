"""
Generate the four synthetic Nusantara Life Assurance PDF documents used by Cortex Search.

Content is written so that it can ONLY be answered from the documents (policy rules,
exclusions, SLAs, procedures) and NOT from the structured tables -- that is what makes
the two-tool Cortex Agent in Module 4 meaningful.

Run:
    uv run --with reportlab scripts/generate_pdfs.py
"""

from __future__ import annotations

import os

from reportlab.lib import colors
from reportlab.lib.enums import TA_JUSTIFY
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.platypus import (
    PageBreak,
    Paragraph,
    SimpleDocTemplate,
    Spacer,
    Table,
    TableStyle,
)

OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "docs")
os.makedirs(OUT_DIR, exist_ok=True)

NAVY = colors.HexColor("#0B2545")
ACCENT = colors.HexColor("#1B7F9E")
LIGHT = colors.HexColor("#EEF3F7")

ss = getSampleStyleSheet()
H1 = ParagraphStyle("H1", parent=ss["Heading1"], fontSize=19, leading=23, textColor=NAVY, spaceAfter=10)
H2 = ParagraphStyle("H2", parent=ss["Heading2"], fontSize=13.5, leading=17, textColor=ACCENT, spaceBefore=12, spaceAfter=6)
H3 = ParagraphStyle("H3", parent=ss["Heading3"], fontSize=11.5, leading=14, textColor=NAVY, spaceBefore=8, spaceAfter=4)
BODY = ParagraphStyle("BODY", parent=ss["BodyText"], fontSize=9.8, leading=14.2, alignment=TA_JUSTIFY, spaceAfter=6)
SMALL = ParagraphStyle("SMALL", parent=BODY, fontSize=8.6, leading=12, textColor=colors.HexColor("#54606E"))
BULLET = ParagraphStyle("BULLET", parent=BODY, leftIndent=12, bulletIndent=3, spaceAfter=3)


CELL = ParagraphStyle("CELL", parent=ss["BodyText"], fontSize=8.4, leading=11, spaceAfter=0)
CELL_H = ParagraphStyle("CELL_H", parent=CELL, textColor=colors.white, fontName="Helvetica-Bold")


def tbl(data, widths):
    """Build a table; every cell is wrapped in a Paragraph so long text never clips."""
    wrapped = [
        [Paragraph(str(c), CELL_H if r == 0 else CELL) for c in row]
        for r, row in enumerate(data)
    ]
    t = Table(wrapped, colWidths=widths, repeatRows=1)
    t.setStyle(
        TableStyle(
            [
                ("BACKGROUND", (0, 0), (-1, 0), NAVY),
                ("VALIGN", (0, 0), (-1, -1), "TOP"),
                ("GRID", (0, 0), (-1, -1), 0.4, colors.HexColor("#BFCBD6")),
                ("ROWBACKGROUNDS", (0, 1), (-1, -1), [colors.white, LIGHT]),
                ("LEFTPADDING", (0, 0), (-1, -1), 5),
                ("RIGHTPADDING", (0, 0), (-1, -1), 5),
                ("TOPPADDING", (0, 0), (-1, -1), 4),
                ("BOTTOMPADDING", (0, 0), (-1, -1), 4),
            ]
        )
    )
    return t


def bullets(items):
    return [Paragraph(f"\u2022 {x}", BULLET) for x in items]


def build(filename: str, title: str, subtitle: str, story_body: list) -> None:
    path = os.path.join(OUT_DIR, filename)
    doc = SimpleDocTemplate(
        path,
        pagesize=A4,
        leftMargin=20 * mm,
        rightMargin=20 * mm,
        topMargin=18 * mm,
        bottomMargin=18 * mm,
        title=title,
        author="Nusantara Life Assurance",
    )

    def footer(canvas, d):
        canvas.saveState()
        canvas.setFont("Helvetica", 7.4)
        canvas.setFillColor(colors.HexColor("#7A8794"))
        canvas.drawString(20 * mm, 11 * mm, "PT Nusantara Life Assurance - Dokumen sintetis untuk keperluan pelatihan")
        canvas.drawRightString(A4[0] - 20 * mm, 11 * mm, f"Halaman {d.page}")
        canvas.setStrokeColor(colors.HexColor("#D2DBE3"))
        canvas.line(20 * mm, 14 * mm, A4[0] - 20 * mm, 14 * mm)
        canvas.restoreState()

    story = [
        Paragraph("PT NUSANTARA LIFE ASSURANCE", SMALL),
        Paragraph(title, H1),
        Paragraph(subtitle, SMALL),
        Spacer(1, 8),
    ] + story_body
    doc.build(story, onFirstPage=footer, onLaterPages=footer)
    print(f"  wrote {filename:<42} {os.path.getsize(path)/1000:>7.1f} KB")


# ===========================================================================
# 1. PRODUCT BROCHURE
# ===========================================================================
def product_brochure():
    s = []
    s += [Paragraph("1. Tentang Nusantara Life Assurance", H2)]
    s += [Paragraph(
        "PT Nusantara Life Assurance (NLA) adalah perusahaan asuransi jiwa yang memasarkan produk "
        "proteksi dan investasi melalui kemitraan bancassurance, telemarketing, dan kanal digital. "
        "Dokumen ini merangkum fitur utama delapan produk aktif NLA beserta ketentuan pembayaran premi, "
        "masa tenggang, dan opsi cuti premi. Dokumen ini bukan polis; ketentuan yang mengikat adalah "
        "yang tercantum pada Polis dan Ringkasan Informasi Produk dan Layanan (RIPLAY) masing-masing nasabah.", BODY)]

    s += [Paragraph("2. Ringkasan Portofolio Produk", H2)]
    s += [tbl(
        [
            ["Kode", "Nama Produk", "Jenis", "Masa Pertanggungan", "Uang Pertanggungan Minimum"],
            ["NLA-UL01", "Nusantara Prima Investa", "Unit Link", "Minimum 10 tahun", "Rp 100.000.000"],
            ["NLA-UL02", "Nusantara Maxi Invest Plus", "Unit Link", "Minimum 10 tahun", "Rp 250.000.000"],
            ["NLA-EN01", "Nusantara Sejahtera Endowment", "Endowment", "15 - 20 tahun", "Rp 75.000.000"],
            ["NLA-EN02", "Nusantara Edukasi Berencana", "Endowment", "18 - 22 tahun", "Rp 50.000.000"],
            ["NLA-TL01", "Nusantara Proteksi Term Life", "Term Life", "5 - 20 tahun", "Rp 50.000.000"],
            ["NLA-TL02", "Nusantara Kredit Protection", "Term Life (kredit)", "Sesuai tenor kredit", "Sesuai baki debet"],
            ["NLA-HR01", "Nusantara Sehat Rider", "Rider Kesehatan", "Tahunan, dapat diperbarui", "Sesuai plan kamar"],
            ["NLA-CI01", "Nusantara Critical Care 100", "Rider Penyakit Kritis", "Minimum 10 tahun", "Rp 100.000.000"],
        ],
        [21 * mm, 44 * mm, 25 * mm, 33 * mm, 47 * mm],
    )]

    s += [Paragraph("3. Ketentuan Pembayaran Premi", H2)]
    s += [Paragraph(
        "Nasabah dapat memilih frekuensi pembayaran bulanan, kuartalan, semesteran, atau tahunan. "
        "Pembayaran secara tahunan memperoleh diskon administrasi sebesar 3% dari premi tahunan, "
        "sedangkan pembayaran bulanan dikenakan biaya frekuensi sebesar 2% dari premi tahunan.", BODY)]
    s += bullets([
        "<b>Autodebit rekening tabungan</b> - metode yang direkomendasikan; percobaan penarikan dilakukan pada H, H+7, dan H+21 dari tanggal jatuh tempo.",
        "<b>Autodebit kartu kredit</b> - berlaku untuk premi tahunan minimum Rp 6.000.000.",
        "<b>Virtual Account</b> - nasabah membayar manual melalui kanal bank partner.",
        "<b>Counter teller</b> - hanya untuk premi pertama atau atas permintaan khusus nasabah.",
    ])
    s += [Paragraph(
        "Premi pertama wajib dibayarkan penuh sebelum polis diterbitkan. Polis tidak berlaku sebelum "
        "premi pertama diterima dan proses underwriting dinyatakan selesai.", BODY)]

    s += [Paragraph("4. Masa Tenggang (Grace Period)", H2)]
    s += [Paragraph(
        "NLA memberikan masa tenggang <b>45 hari kalender</b> sejak tanggal jatuh tempo premi. "
        "Selama masa tenggang, polis tetap berlaku dan klaim tetap dapat diproses, namun premi yang "
        "belum dibayar akan dipotong dari manfaat yang dibayarkan. Apabila premi tetap tidak diterima "
        "sampai hari ke-46, status polis berubah menjadi <b>LAPSE</b> dan seluruh manfaat proteksi berhenti.", BODY)]
    s += [tbl(
        [
            ["Hari sejak jatuh tempo", "Status polis", "Tindakan NLA"],
            ["0 - 5", "Aktif", "Notifikasi SMS dan email otomatis"],
            ["6 - 20", "Aktif (dalam masa tenggang)", "Reminder WhatsApp dan percobaan autodebit ke-2"],
            ["21 - 45", "Aktif (dalam masa tenggang)", "Panggilan retensi dari tim Customer Care"],
            ["46 dan seterusnya", "LAPSE", "Surat pemberitahuan lapse dan penawaran pemulihan polis"],
        ],
        [38 * mm, 50 * mm, 82 * mm],
    )]

    s += [PageBreak()]
    s += [Paragraph("5. Cuti Premi (Premium Holiday)", H2)]
    s += [Paragraph(
        "Khusus produk unit link (NLA-UL01 dan NLA-UL02), nasabah dapat mengajukan cuti premi setelah "
        "polis berjalan minimum <b>3 tahun penuh</b> dan nilai dana investasi mencukupi untuk menutup "
        "biaya asuransi serta biaya administrasi bulanan. Cuti premi maksimum <b>24 bulan berturut-turut</b> "
        "dan dapat diajukan paling banyak dua kali sepanjang masa polis. Selama cuti premi, manfaat "
        "proteksi tetap berjalan namun nilai dana investasi akan tergerus oleh biaya bulanan.", BODY)]
    s += [Paragraph(
        "Produk endowment dan term life <b>tidak memiliki fasilitas cuti premi</b>. Untuk produk tersebut, "
        "alternatif yang tersedia adalah penurunan uang pertanggungan atau perubahan frekuensi pembayaran.", BODY)]

    s += [Paragraph("6. Pemulihan Polis (Reinstatement)", H2)]
    s += [Paragraph(
        "Polis yang berstatus lapse dapat dipulihkan dalam jangka waktu maksimum <b>24 bulan</b> sejak "
        "tanggal lapse, dengan syarat:", BODY)]
    s += bullets([
        "Melunasi seluruh tunggakan premi beserta bunga pemulihan sebesar 1,25% per bulan tunggakan.",
        "Mengisi ulang Surat Pernyataan Kesehatan; NLA dapat meminta pemeriksaan medis apabila usia tertanggung di atas 45 tahun atau uang pertanggungan melebihi Rp 1.000.000.000.",
        "Menyetujui masa tunggu baru selama 90 hari untuk manfaat penyakit kritis dan 30 hari untuk manfaat rawat inap.",
    ])
    s += [Paragraph(
        "Polis yang telah lapse lebih dari 24 bulan tidak dapat dipulihkan; nasabah harus mengajukan "
        "polis baru dengan proses underwriting penuh.", BODY)]

    s += [Paragraph("7. Free Look Period dan Penebusan (Surrender)", H2)]
    s += [Paragraph(
        "Nasabah memiliki hak <b>free look selama 14 hari kalender</b> sejak polis diterima. Dalam periode "
        "tersebut nasabah dapat membatalkan polis dan menerima pengembalian premi penuh dikurangi biaya "
        "pemeriksaan medis dan biaya materai yang telah dikeluarkan.", BODY)]
    s += [Paragraph("Nilai penebusan (surrender value) untuk produk unit link mengikuti tabel berikut:", BODY)]
    s += [tbl(
        [
            ["Tahun polis", "Persentase nilai dana yang dibayarkan", "Biaya penebusan"],
            ["1", "Tidak ada nilai tunai", "-"],
            ["2", "20% dari nilai dana", "5% dari nilai dana"],
            ["3", "40% dari nilai dana", "5% dari nilai dana"],
            ["4", "70% dari nilai dana", "3% dari nilai dana"],
            ["5", "90% dari nilai dana", "2% dari nilai dana"],
            ["6 dan seterusnya", "100% dari nilai dana", "Tidak dikenakan"],
        ],
        [30 * mm, 78 * mm, 62 * mm],
    )]
    s += [Paragraph(
        "Produk endowment memiliki nilai tunai terjamin mulai akhir tahun polis ke-3 sesuai tabel nilai "
        "tunai pada polis. Produk term life tidak memiliki nilai tunai.", BODY)]

    s += [Paragraph("8. Manfaat Utama per Produk", H2)]
    s += [tbl(
        [
            ["Produk", "Manfaat meninggal", "Manfaat hidup / tambahan"],
            ["NLA-UL01", "100% UP + nilai dana investasi", "Penarikan sebagian setelah tahun ke-3"],
            ["NLA-UL02", "150% UP + nilai dana investasi", "Loyalty bonus 5% pada tahun ke-10"],
            ["NLA-EN01", "100% UP", "100% UP dibayarkan saat jatuh tempo"],
            ["NLA-EN02", "100% UP + pembebasan premi", "Dana pendidikan bertahap pada tahun ke-6, 9, 12, 15, 18"],
            ["NLA-TL01", "100% UP", "Tidak ada nilai tunai"],
            ["NLA-TL02", "Sisa baki debet kredit", "Tidak ada nilai tunai"],
            ["NLA-HR01", "-", "Rawat inap cashless sesuai plan kamar, maksimum 365 hari per tahun"],
            ["NLA-CI01", "-", "100% UP dibayarkan sekaligus atas 42 kondisi kritis"],
        ],
        [24 * mm, 62 * mm, 84 * mm],
    )]
    s += [Spacer(1, 8), Paragraph(
        "Seluruh angka dan nama produk dalam dokumen ini bersifat fiktif dan hanya digunakan untuk "
        "keperluan pelatihan teknologi.", SMALL)]

    build("NLA_Product_Brochure.pdf", "Brosur Produk dan Ketentuan Premi",
          "Versi 4.2 - Berlaku sejak 1 Januari 2026 - Untuk penggunaan internal dan tenaga pemasar", s)


# ===========================================================================
# 2. CLAIMS HANDBOOK
# ===========================================================================
def claims_handbook():
    s = []
    s += [Paragraph("1. Prinsip Penanganan Klaim", H2)]
    s += [Paragraph(
        "NLA berkomitmen menyelesaikan klaim secara cepat, transparan, dan sesuai ketentuan polis. "
        "Panduan ini mengatur jenis klaim, dokumen wajib, batas waktu pelaporan, service level agreement "
        "(SLA) penyelesaian, serta mekanisme cashless dan reimbursement.", BODY)]

    s += [Paragraph("2. Batas Waktu Pelaporan Klaim", H2)]
    s += [tbl(
        [
            ["Jenis klaim", "Batas waktu pelaporan", "Konsekuensi keterlambatan"],
            ["Rawat inap (cashless)", "Maksimum 1 x 24 jam sebelum atau sesudah admisi", "Klaim diproses sebagai reimbursement"],
            ["Rawat inap (reimbursement)", "Maksimum 30 hari sejak tanggal keluar rumah sakit", "Klaim dapat ditolak"],
            ["Pembedahan", "Maksimum 30 hari sejak tindakan", "Klaim dapat ditolak"],
            ["Penyakit kritis", "Maksimum 90 hari sejak tanggal diagnosis", "Klaim dapat ditolak"],
            ["Kecelakaan", "Maksimum 30 hari sejak kejadian", "Klaim dapat ditolak"],
            ["Meninggal dunia", "Maksimum 90 hari sejak tanggal meninggal", "Perlu justifikasi tertulis penerima manfaat"],
        ],
        [42 * mm, 62 * mm, 66 * mm],
    )]

    s += [Paragraph("3. Dokumen Wajib per Jenis Klaim", H2)]
    s += [Paragraph("3.1 Klaim Rawat Inap dan Pembedahan", H3)]
    s += bullets([
        "Formulir Pengajuan Klaim Kesehatan yang ditandatangani nasabah.",
        "Surat Keterangan Dokter (formulir NLA-CLM-02) yang diisi lengkap oleh dokter yang merawat.",
        "Kuitansi asli dan rincian biaya rumah sakit.",
        "Hasil pemeriksaan laboratorium, radiologi, dan resume medis.",
        "Fotokopi identitas nasabah dan halaman polis.",
    ])
    s += [Paragraph("3.2 Klaim Penyakit Kritis", H3)]
    s += bullets([
        "Formulir Pengajuan Klaim Penyakit Kritis (NLA-CLM-03).",
        "Diagnosis definitif dari dokter spesialis yang relevan disertai hasil histopatologi untuk kanker.",
        "Rekam medis lengkap termasuk riwayat pengobatan 12 bulan terakhir.",
        "Untuk stroke: hasil CT scan atau MRI yang menunjukkan defisit neurologis permanen minimum 3 bulan.",
    ])
    s += [Paragraph("3.3 Klaim Meninggal Dunia", H3)]
    s += bullets([
        "Formulir Pengajuan Klaim Meninggal (NLA-CLM-01) dari penerima manfaat.",
        "Akta kematian dari Dinas Kependudukan dan Pencatatan Sipil.",
        "Surat Keterangan Sebab Kematian dari dokter atau rumah sakit.",
        "Berita Acara Kepolisian apabila kematian disebabkan kecelakaan atau tidak wajar.",
        "Identitas penerima manfaat dan bukti hubungan dengan tertanggung.",
    ])

    s += [PageBreak()]
    s += [Paragraph("4. Service Level Agreement Penyelesaian Klaim", H2)]
    s += [Paragraph(
        "SLA dihitung dalam hari kerja sejak dokumen dinyatakan <b>lengkap</b> oleh tim Klaim, bukan sejak "
        "tanggal pelaporan awal.", BODY)]
    s += [tbl(
        [
            ["Jenis klaim", "SLA keputusan", "SLA pembayaran setelah disetujui"],
            ["Rawat inap cashless", "1 hari kerja (pre-approval)", "Langsung ke rumah sakit mitra"],
            ["Rawat inap reimbursement", "5 hari kerja", "3 hari kerja"],
            ["Pembedahan", "7 hari kerja", "3 hari kerja"],
            ["Penyakit kritis", "14 hari kerja", "5 hari kerja"],
            ["Kecelakaan", "7 hari kerja", "3 hari kerja"],
            ["Meninggal dunia (non-investigasi)", "10 hari kerja", "5 hari kerja"],
            ["Meninggal dunia (perlu investigasi)", "Maksimum 90 hari kalender", "5 hari kerja"],
        ],
        [56 * mm, 52 * mm, 62 * mm],
    )]
    s += [Paragraph(
        "Investigasi klaim wajib dilakukan apabila klaim meninggal terjadi dalam <b>24 bulan pertama</b> "
        "sejak polis diterbitkan atau dipulihkan, atau apabila uang pertanggungan melebihi "
        "<b>Rp 2.000.000.000</b>.", BODY)]

    s += [Paragraph("5. Cashless versus Reimbursement", H2)]
    s += [tbl(
        [
            ["Aspek", "Cashless", "Reimbursement"],
            ["Jaringan", "Hanya di 1.240 rumah sakit mitra NLA", "Rumah sakit mana pun di Indonesia"],
            ["Kartu peserta", "Wajib ditunjukkan saat admisi", "Tidak diperlukan"],
            ["Pra-otorisasi", "Wajib, maksimum 1 x 24 jam", "Tidak berlaku"],
            ["Pembayaran", "NLA membayar langsung ke rumah sakit", "Nasabah membayar dahulu lalu mengajukan penggantian"],
            ["Ekses biaya", "Ditagihkan kepada nasabah saat pulang", "Dipotong dari nilai penggantian"],
        ],
        [32 * mm, 68 * mm, 70 * mm],
    )]

    s += [Paragraph("6. Koordinasi Manfaat (Coordination of Benefit)", H2)]
    s += [Paragraph(
        "Apabila nasabah memiliki penjaminan lain termasuk BPJS Kesehatan atau asuransi kumpulan dari "
        "pemberi kerja, NLA menerapkan prinsip koordinasi manfaat. Nasabah wajib mengungkapkan penjaminan "
        "lain pada formulir klaim. NLA membayar selisih biaya yang belum ditanggung penjamin pertama, "
        "maksimum sebesar limit manfaat polis. Menyembunyikan keberadaan penjaminan lain dikategorikan "
        "sebagai indikasi fraud dan dapat berujung pada penolakan klaim serta pembatalan polis.", BODY)]

    s += [Paragraph("7. Banding atas Penolakan Klaim", H2)]
    s += [Paragraph(
        "Nasabah dapat mengajukan banding dalam waktu <b>60 hari kalender</b> sejak surat penolakan "
        "diterbitkan, dengan melampirkan dokumen medis tambahan. Komite Klaim akan meninjau ulang dalam "
        "14 hari kerja. Apabila nasabah tetap tidak menerima hasil banding, sengketa dapat diteruskan ke "
        "Lembaga Alternatif Penyelesaian Sengketa Sektor Jasa Keuangan (LAPS SJK).", BODY)]

    s += [Paragraph("8. Kontak Layanan Klaim", H2)]
    s += [tbl(
        [
            ["Kanal", "Detail", "Jam operasional"],
            ["Call center klaim", "1500-NLA (1500-652)", "24 jam setiap hari"],
            ["WhatsApp klaim", "+62 811 1500 652", "07.00 - 21.00 WIB"],
            ["Email klaim", "klaim@nusantaralife.co.id", "Respons maksimum 1 hari kerja"],
            ["Pra-otorisasi cashless", "1500-652 ekstensi 2", "24 jam setiap hari"],
        ],
        [42 * mm, 66 * mm, 62 * mm],
    )]

    build("NLA_Claims_Handbook.pdf", "Panduan Penanganan Klaim",
          "Versi 6.0 - Berlaku sejak 1 Maret 2026 - Untuk tim Klaim, Customer Care, dan tenaga pemasar", s)


# ===========================================================================
# 3. UNDERWRITING & EXCLUSIONS
# ===========================================================================
def underwriting_exclusions():
    s = []
    s += [Paragraph("1. Ruang Lingkup", H2)]
    s += [Paragraph(
        "Dokumen ini memuat pedoman underwriting NLA: batas penerimaan otomatis, persyaratan pemeriksaan "
        "medis, klasifikasi kelas pekerjaan, masa tunggu, serta daftar pengecualian yang berlaku pada "
        "seluruh produk NLA.", BODY)]

    s += [Paragraph("2. Batas Penerimaan Otomatis (Non-Medical Limit)", H2)]
    s += [tbl(
        [
            ["Usia tertanggung", "Uang pertanggungan", "Persyaratan"],
            ["18 - 40 tahun", "Sampai Rp 1.500.000.000", "Surat Pernyataan Kesehatan saja"],
            ["18 - 40 tahun", "Di atas Rp 1.500.000.000", "Medical check-up dasar dan tes darah"],
            ["41 - 50 tahun", "Sampai Rp 750.000.000", "Surat Pernyataan Kesehatan saja"],
            ["41 - 50 tahun", "Di atas Rp 750.000.000", "MCU lengkap, EKG, dan profil lipid"],
            ["51 - 60 tahun", "Sampai Rp 300.000.000", "Surat Pernyataan Kesehatan dan tes urine"],
            ["51 - 60 tahun", "Di atas Rp 300.000.000", "MCU lengkap, EKG istirahat, HbA1c"],
            ["61 - 70 tahun", "Semua nilai", "MCU lengkap dan treadmill test"],
        ],
        [36 * mm, 54 * mm, 70 * mm],
    )]
    s += [Paragraph(
        "Perokok aktif dikenakan ekstra premi sebesar <b>20% sampai 35%</b> tergantung jumlah konsumsi "
        "harian. Indeks massa tubuh di atas 32 dikenakan ekstra premi 15% sampai 50% atau dapat ditunda.", BODY)]

    s += [Paragraph("3. Klasifikasi Kelas Pekerjaan", H2)]
    s += [tbl(
        [
            ["Kelas", "Deskripsi", "Contoh pekerjaan", "Ekstra premi"],
            ["Kelas 1", "Pekerjaan kantor, risiko minimal", "Karyawan swasta, PNS, guru, akuntan, dokter", "Tidak ada"],
            ["Kelas 2", "Sebagian lapangan, risiko ringan", "Sales, teknisi, supervisor produksi, wiraswasta", "25%"],
            ["Kelas 3", "Lapangan, risiko sedang", "Kontraktor, petani, nelayan, driver logistik", "50% - 75%"],
            ["Kelas 4", "Risiko tinggi", "Pekerja tambang, pekerja rig, petugas ketinggian", "100% atau ditolak"],
        ],
        [20 * mm, 42 * mm, 68 * mm, 30 * mm],
    )]
    s += [Paragraph(
        "Rider penyakit kritis (NLA-CI01) <b>tidak tersedia</b> untuk pekerjaan Kelas 4. Perubahan pekerjaan "
        "ke kelas yang lebih tinggi wajib dilaporkan dalam 30 hari; kelalaian melaporkan dapat mengurangi "
        "manfaat secara proporsional.", BODY)]

    s += [PageBreak()]
    s += [Paragraph("4. Masa Tunggu (Waiting Period)", H2)]
    s += [tbl(
        [
            ["Manfaat", "Masa tunggu", "Dihitung sejak"],
            ["Rawat inap karena penyakit", "30 hari", "Tanggal mulai berlaku polis"],
            ["Rawat inap karena kecelakaan", "Tidak ada masa tunggu", "-"],
            ["Penyakit kritis", "90 hari", "Tanggal mulai berlaku polis"],
            ["Kanker", "90 hari", "Tanggal mulai berlaku polis"],
            ["Persalinan dan komplikasi kehamilan", "365 hari", "Tanggal mulai berlaku polis"],
            ["Penyakit bawaan yang baru diketahui", "365 hari", "Tanggal mulai berlaku polis"],
            ["Kondisi khusus (hernia, katarak, tonsil, batu ginjal)", "365 hari", "Tanggal mulai berlaku polis"],
        ],
        [66 * mm, 40 * mm, 54 * mm],
    )]

    s += [Paragraph("5. Kondisi yang Sudah Ada Sebelumnya (Pre-existing Condition)", H2)]
    s += [Paragraph(
        "Kondisi yang sudah ada sebelumnya adalah penyakit atau cedera yang gejalanya telah muncul, telah "
        "didiagnosis, atau telah mendapat pengobatan sebelum tanggal mulai berlaku polis, baik diketahui "
        "maupun tidak diketahui nasabah.", BODY)]
    s += [Paragraph(
        "<b>Ketentuan NLA:</b> kondisi pre-existing <b>tidak ditanggung selama 24 bulan pertama</b> sejak "
        "polis mulai berlaku. Setelah 24 bulan, kondisi tersebut dapat ditanggung dengan syarat nasabah "
        "telah mengungkapkannya pada Surat Pernyataan Kesehatan dan NLA tidak memberikan pengecualian "
        "khusus (exclusion rider) atas kondisi tersebut. Kondisi pre-existing yang <b>tidak diungkapkan</b> "
        "pada saat pengajuan tetap dikecualikan selama masa polis dan dapat menjadi dasar pembatalan polis "
        "karena non-disclosure.", BODY)]

    s += [Paragraph("6. Daftar Pengecualian Umum", H2)]
    s += [Paragraph("Manfaat tidak dibayarkan apabila klaim timbul secara langsung atau tidak langsung karena:", BODY)]
    s += bullets([
        "<b>Bunuh diri dalam 12 bulan pertama</b> sejak polis mulai berlaku atau sejak polis dipulihkan, baik dalam keadaan sadar maupun tidak sadar.",
        "Tindakan melanggar hukum, termasuk mengemudi tanpa Surat Izin Mengemudi yang berlaku.",
        "Penyalahgunaan narkotika, psikotropika, atau alkohol di atas batas yang diizinkan.",
        "Perang, invasi, aksi terorisme, huru-hara, dan pemberontakan.",
        "Kontaminasi nuklir, radioaktif, biologis, dan kimia.",
        "Olahraga dan aktivitas berbahaya: terbang layang, panjat tebing tanpa pengaman, menyelam di kedalaman lebih dari 30 meter, balap motor dan mobil, seni bela diri kontak penuh kompetitif.",
        "Penerbangan selain sebagai penumpang pada penerbangan komersial berjadwal.",
        "HIV/AIDS dan penyakit terkait, kecuali akibat transfusi darah di fasilitas kesehatan resmi atau kecelakaan kerja tenaga medis.",
        "Kehamilan, persalinan, keguguran, dan sterilisasi - kecuali pada produk dengan manfaat maternitas setelah masa tunggu 365 hari.",
        "Bedah kosmetik, perawatan kecantikan, pengobatan kesuburan, dan program penurunan berat badan.",
        "Perawatan gigi rutin, kacamata, dan alat bantu dengar - kecuali akibat kecelakaan.",
        "Gangguan jiwa, gangguan perilaku, dan gangguan tidur - kecuali disertakan sebagai manfaat tambahan.",
        "Pengobatan eksperimental yang belum memperoleh persetujuan otoritas kesehatan Indonesia.",
        "Cedera atau penyakit yang timbul saat menjalani hukuman pidana.",
    ])

    s += [Paragraph("7. Pengecualian Khusus Penyakit Kritis", H2)]
    s += [Paragraph(
        "Untuk rider NLA-CI01, klaim <b>tidak dibayarkan</b> apabila diagnosis ditegakkan dalam masa tunggu "
        "90 hari, atau apabila tertanggung meninggal dalam waktu <b>14 hari</b> sejak tanggal diagnosis "
        "(survival period). Kanker stadium sangat dini, karsinoma in situ, kanker kulit non-melanoma, dan "
        "tumor jinak dikecualikan dari definisi kanker yang dapat diklaim.", BODY)]

    s += [Paragraph("8. Kewajiban Pengungkapan Informasi", H2)]
    s += [Paragraph(
        "Nasabah wajib mengungkapkan seluruh informasi material secara jujur dan lengkap. NLA memiliki hak "
        "<b>contestability selama 24 bulan</b> sejak polis mulai berlaku untuk meninjau ulang validitas "
        "pengungkapan. Terbukti adanya keterangan tidak benar yang material dapat mengakibatkan penolakan "
        "klaim dan pembatalan polis, dengan pengembalian premi tanpa bunga setelah dikurangi biaya yang "
        "telah dikeluarkan NLA.", BODY)]

    build("NLA_Underwriting_Exclusions.pdf", "Pedoman Underwriting dan Daftar Pengecualian",
          "Versi 3.5 - Berlaku sejak 1 Februari 2026 - Untuk tim Underwriting, Klaim, dan tenaga pemasar", s)


# ===========================================================================
# 4. OPERATIONAL COMPLIANCE SOP
# ===========================================================================
def compliance_sop():
    s = []
    s += [Paragraph("1. Tujuan dan Dasar Hukum", H2)]
    s += [Paragraph(
        "Standard Operating Procedure ini mengatur kewajiban kepatuhan operasional NLA yang mencakup "
        "perlindungan data pribadi nasabah, penerapan program Anti Pencucian Uang dan Pencegahan Pendanaan "
        "Terorisme (APU-PPT), penanganan pengaduan nasabah, praktik pemasaran yang wajar, serta pengendalian "
        "risiko mis-selling pada kanal bancassurance dan telemarketing.", BODY)]

    s += [Paragraph("2. Klasifikasi Data Nasabah", H2)]
    s += [tbl(
        [
            ["Klasifikasi", "Contoh data", "Kontrol wajib"],
            ["Sangat Rahasia", "NIK, data medis, hasil MCU, data biometrik", "Masking wajib, akses berbasis role, audit log 100%"],
            ["Rahasia", "Nomor rekening, penghasilan, nomor polis", "Masking untuk role non-otorisasi, audit log"],
            ["Terbatas", "Nama, alamat, nomor telepon", "Akses berbasis kebutuhan tugas"],
            ["Publik", "Nama produk, tarif publikasi", "Tanpa pembatasan"],
        ],
        [30 * mm, 62 * mm, 68 * mm],
    )]
    s += [Paragraph(
        "Data medis nasabah <b>hanya boleh diakses</b> oleh tim Underwriting, tim Klaim, dan Medical Advisor. "
        "Tim pemasaran, telemarketing, dan analitik <b>tidak diperkenankan</b> mengakses data medis dalam "
        "bentuk yang dapat diidentifikasi.", BODY)]

    s += [Paragraph("3. Retensi dan Pemusnahan Data", H2)]
    s += [tbl(
        [
            ["Jenis data", "Masa retensi", "Perlakuan setelah masa retensi"],
            ["Dokumen polis aktif", "Selama polis berlaku", "Tetap disimpan"],
            ["Dokumen polis berakhir atau lapse", "10 tahun sejak berakhir", "Pemusnahan terkontrol"],
            ["Dokumen klaim", "10 tahun sejak keputusan klaim", "Pemusnahan terkontrol"],
            ["Rekaman panggilan telemarketing", "5 tahun sejak panggilan", "Pemusnahan otomatis"],
            ["Data prospek yang tidak menjadi nasabah", "12 bulan sejak kontak terakhir", "Pemusnahan otomatis"],
            ["Log audit akses data", "5 tahun", "Arsip dingin lalu pemusnahan"],
        ],
        [58 * mm, 48 * mm, 54 * mm],
    )]

    s += [PageBreak()]
    s += [Paragraph("4. Program APU-PPT", H2)]
    s += [Paragraph("4.1 Customer Due Diligence", H3)]
    s += bullets([
        "Verifikasi identitas nasabah dan pemilik manfaat sebenarnya sebelum polis diterbitkan.",
        "Enhanced Due Diligence wajib untuk Politically Exposed Person, nasabah dari yurisdiksi berisiko tinggi, dan premi tahunan di atas <b>Rp 500.000.000</b>.",
        "Pemutakhiran data nasabah minimum setiap 3 tahun untuk nasabah risiko rendah dan setiap tahun untuk nasabah risiko tinggi.",
    ])
    s += [Paragraph("4.2 Indikator Transaksi Mencurigakan", H3)]
    s += bullets([
        "Pembayaran premi tunggal bernilai besar yang tidak sejalan dengan profil penghasilan nasabah.",
        "Penebusan polis dalam periode free look secara berulang oleh nasabah yang sama.",
        "Permintaan perubahan penerima manfaat kepada pihak tanpa hubungan kepentingan yang jelas.",
        "Pembayaran premi dari rekening pihak ketiga tanpa penjelasan yang memadai.",
        "Penebusan dini dengan kerugian besar tanpa alasan ekonomi yang wajar.",
    ])
    s += [Paragraph(
        "Transaksi yang teridentifikasi mencurigakan wajib dilaporkan kepada unit APU-PPT dalam "
        "<b>1 hari kerja</b> dan diteruskan sebagai Laporan Transaksi Keuangan Mencurigakan dalam "
        "<b>3 hari kerja</b> sejak diketahui.", BODY)]

    s += [Paragraph("5. Penanganan Pengaduan Nasabah", H2)]
    s += [tbl(
        [
            ["Tahap", "Pelaksana", "SLA"],
            ["Penerimaan dan pencatatan pengaduan", "Customer Care", "Hari yang sama"],
            ["Konfirmasi penerimaan ke nasabah", "Customer Care", "1 hari kerja"],
            ["Investigasi pengaduan sederhana", "Unit terkait", "5 hari kerja"],
            ["Investigasi pengaduan kompleks", "Komite Pengaduan", "20 hari kerja, dapat diperpanjang 20 hari kerja"],
            ["Penyampaian hasil kepada nasabah", "Customer Care", "2 hari kerja setelah keputusan"],
            ["Eskalasi ke LAPS SJK", "Nasabah", "Apabila tidak sepakat atas hasil akhir"],
        ],
        [56 * mm, 44 * mm, 60 * mm],
    )]

    s += [Paragraph("6. Pengendalian Mis-selling", H2)]
    s += [Paragraph(
        "Mis-selling adalah penjualan produk yang tidak sesuai dengan kebutuhan, profil risiko, atau "
        "kemampuan finansial nasabah, termasuk penyampaian informasi yang menyesatkan mengenai manfaat "
        "atau proyeksi hasil investasi.", BODY)]
    s += [Paragraph("Kontrol wajib:", H3)]
    s += bullets([
        "<b>Welcome call</b> wajib dilakukan dalam 7 hari kerja sejak polis diterbitkan untuk seluruh polis kanal telemarketing dan polis unit link dari kanal mana pun.",
        "Rekaman seluruh percakapan telemarketing wajib disimpan dan diuji petik minimum 5% per bulan per agen.",
        "Tenaga pemasar wajib memiliki sertifikasi AAJI yang berlaku; polis yang dijual oleh agen tanpa sertifikasi aktif wajib ditinjau ulang.",
        "Proyeksi hasil investasi unit link wajib menggunakan tiga skenario (rendah, sedang, tinggi) dan tidak boleh dinyatakan sebagai jaminan.",
        "Rasio premi terhadap penghasilan tahunan nasabah <b>tidak boleh melebihi 30%</b>; pengecualian memerlukan persetujuan Kepala Kepatuhan.",
        "Agen dengan tingkat lapse polis tahun pertama di atas <b>20%</b> wajib masuk program pembinaan dan penghentian sementara insentif.",
    ])

    s += [Paragraph("7. Indikator Pemantauan Kepatuhan", H2)]
    s += [tbl(
        [
            ["Indikator", "Ambang batas", "Frekuensi pemantauan"],
            ["Lapse rate polis tahun pertama", "Maksimum 15%", "Bulanan per agen dan per cabang"],
            ["Persistency 13 bulan", "Minimum 85%", "Bulanan"],
            ["Rasio pengaduan mis-selling", "Maksimum 0,5% dari polis baru", "Bulanan"],
            ["Penyelesaian pengaduan dalam SLA", "Minimum 95%", "Bulanan"],
            ["Penebusan dalam free look period", "Maksimum 1,5% dari polis baru", "Bulanan"],
            ["Cakupan welcome call", "Minimum 98%", "Mingguan"],
        ],
        [58 * mm, 50 * mm, 52 * mm],
    )]

    s += [Paragraph("8. Sanksi Internal", H2)]
    s += [Paragraph(
        "Pelanggaran SOP ini dikenakan sanksi berjenjang: teguran tertulis, penundaan insentif, pencabutan "
        "kewenangan pemasaran, sampai pemutusan hubungan kemitraan. Pelanggaran yang berkaitan dengan "
        "kebocoran data pribadi nasabah dan pelanggaran APU-PPT dikategorikan sebagai pelanggaran berat "
        "dan langsung dieskalasi kepada Direktur Kepatuhan.", BODY)]

    build("NLA_Operational_Compliance_SOP.pdf", "SOP Kepatuhan Operasional",
          "Versi 2.8 - Berlaku sejak 1 April 2026 - Untuk seluruh unit kerja dan mitra distribusi", s)


def main() -> None:
    print("Generating Nusantara Life Assurance PDF documents...")
    product_brochure()
    claims_handbook()
    underwriting_exclusions()
    compliance_sop()
    total = sum(os.path.getsize(os.path.join(OUT_DIR, f)) for f in os.listdir(OUT_DIR) if f.endswith(".pdf"))
    print(f"\n  total docs/ size: {total/1000:.1f} KB")


if __name__ == "__main__":
    main()
