# M5.15.1 · Pemasukan & Pengeluaran

[Koreksi pascapenutupan pada V76](M5151_POST_CLOSURE_CORRECTION.md) mencatat
penerimaan tersendiri. Bukti +63 dan penutupan asli tetap berlaku.

**CLOSED · 0.5.15+63 / V75.** M5.15 dan koreksi +62 tetap CLOSED.
Mandiri Poco tetap +62 selama penerimaan M5.15.1. Penutupan dicatat pada 2026-12-22 04:48:16 +07:00. Pemasangan final mengikuti penutupan. [Bukti DV8910](M5151_DV8910.md).

## Keputusan implementasi

- Sumber manual immutable dengan ID operasi stabil untuk retry. Satu transaksi SQL
  menyimpan sumber, dua kaki nominal minor, bukti posting, audit, dan fakta laci
  bila berlaku. V75 menambah proyeksi ke jurnal kanonis, mempertahankan kontrak
  arsip dan trigger operasional terdahulu. Validator membandingkan kedua arah
  dengan fakta asal, termasuk dua kaki, zona, kategori, pelaku dan hubungan laci.
- Pemasukan lain, beban dibayar, modal, prive, transfer, perolehan aset, pinjaman
  dan pembayaran pokok memakai sisi lawan bertipe. Bunga dicatat sebagai biaya.
  Transfer memindahkan dana dalam satu peristiwa tanpa menambah penghasilan.
  Rekening pending, tujuan tak terklasifikasi dan akun non-dana tidak tersedia.
- Finance aktif hanya sesudah setup dan cutoff eksplisit. Pengaturan ketersediaan
  mengikuti asal profil, dengan override Pemilik. Sederhana dan migrasi tanpa
  profil mulai OFF. Berkembang menyalakan lima jenis umum, dengan transaksi
  khusus opsional dan default OFF. Lanjutan dan Custom menyalakan seluruh jenis.
  Preview konfirmasi preset memperlihatkan perubahan ketersediaan. Terapkan/reset
  preset mengembalikan kontrol tersebut ke default, mempertahankan izin kasir,
  kategori, saldo, aktivasi, pemetaan dan pengaturan pajak.
- Pengelolaan → Keuangan membuka ringkasan, input, riwayat, akun, saldo awal,
  pemetaan, kategori dan pengaturan keuangan. Kasir → Lainnya menawarkan
  pemasukan/pengeluaran apabila diizinkan eksplisit dan akun laci terpetakan.
  Peran kasir hanya menerima kategori, nama akun laci dan hasil pencatatan,
  dengan pembuktian akses kasir saat transaksi commit. Jalur Gudang LAN tidak
  menambah perintah keuangan dan tidak mendapat wewenang memasukkan transaksi.
- Sembilan entri pencarian Pemilik di Pajak & Keuangan pada V75 meliputi
  `finance.income`, `finance.expense`, `finance.transfer`, `finance.capital`,
  `finance.withdrawal`, `finance.special`, `finance.categories`,
  `finance.manualPolicy`, dan `finance.history`. Sinonim ID/EN ada di registry.
- Kategori bawaan stabil berjumlah 17. Pemilik dapat menambah, mengganti label,
  mengarsipkan dan mengaktifkan lagi kategori sejenis. Sumber menyimpan snapshot
  nama atau identitas terjemahan. Koreksi memakai kategori aktif pilihan Pemilik.
- Waktu efektif zona toko terpisah dari waktu pencatatan. Pembukaan dan cutoff
  membatasi backdate. Koreksi memakai pembalikan tepat dan pengganti terhubung
  dalam satu commit. Batas laci fisik menahan edit/batal atas gerakan yang sudah
  terkait dengan sesi fisik agar koreksi buku tidak menciptakan kas atau
  mengubah sesi tertutup. Laci terpetakan saat tracking OFF tetap menghasilkan
  gerakan finansial. Saat ON pengguna memilih pecahan dan sesi yang benar.
- Peringatan saldo arsip ditampilkan terpisah dari dana aktif/tertunda. Jalur
  transfer khusus hanya untuk saldo diketahui dan gerakan nyata yang telah
  terjadi. Pemilik memilih rekening dan nominal, mengonfirmasi serta
  membuktikan ulang akses. Saldo diperiksa ulang dalam transaksi. Tidak ada
  pengaktifan ulang atau perubahan fakta V74. Saldo parsial tetap muncul bila
  ada bukti posisi yang belum tuntas.
- Settlement, rekonsiliasi, laporan lengkap dan analitik masih direncanakan
  terpisah pada M5.15.2–M5.15.4. Eksperimen foto M5.13.2 tetap terisolasi.

## Gerbang penerimaan

| Area | Hasil sementara |
| --- | --- |
| Windows FFI dan widget | PASS 18 kasus terarah. Jenis manual, retry, pembalikan/pengganti, hak kasir, kategori, preset/reset, laci, migrasi V72–V75, penolakan fakta rusak dan pencarian. Pada volume 10.000 fakta, ringkasan 23,333 ms dan dua halaman 70,181 ms dalam putaran ini. |
| V73→V74→V75 | PASS Windows. Sidik jari tabel V74 lama cocok. Rp100.000 terpisah pada Laci A. Transfer Rp100.000 memindahkan dana ke Laci B, Laci A tetap arsip. Pembalikan memulihkan posisi tercatat. Fixture kedua membuktikan posisi minus Rp100.000, penyelesaian Rp40.000 lalu Rp60.000 dalam arah yang benar dan penolakan pratinjau kedaluwarsa. |
| SQLCipher Android | DV8910 PASS untuk V75. Migrasi mempertahankan 177 tabel lama, arsip Aman diterima, posting seimbang yang salah ditolak, dan data target terpelihara. Realme PASS uji fokus arsip manual dengan metadata internal +63/V75. Putaran Realme panjang berhenti karena sesi Pemilik kedaluwarsa sebelum ekspor arsip rusak. Fixture kini memperoleh otorisasi baru sebelum proses arsip. Poco SKIP karena proses mandiri aktif. [DV](evidence/m5151/dv-retry.json), [Realme](evidence/m5151/realme-archive.json), [Poco](evidence/m5151/poco-blocked.json). |
| Web | PASS Chrome dengan SQLite Web dan IndexedDB terisolasi. Restore sah memuat Rp17.000 dan 17 kategori sesudah reload. Arsip dengan posting seimbang yang salah ditolak sebelum promosi dan sidik jari basis live cocok. [Bukti](evidence/m5151/web-result.json). |
| DV8910 | PASS matriks susulan dan UI, termasuk arsip historis ke V75. P95 submit tertinggi pada Campuran + pajak dan finance aktif 523,016 ms. [Matriks](M5151_DV8910.md). |
| APK mandiri kandidat | PASS verifikasi offline `com.example.kasir_app.skybee` +63, sertifikat, tiga ABI dan alignment 16 KiB. Pemasangan mengikuti status CLOSED. [Bukti APK mandiri](evidence/m5151/standalone-apk.json) dan [ordinary release](evidence/m5151/ordinary-apk.json). |

Perintah Windows memakai `flutter test --no-pub` pada
`test/m5151_manual_finance_test.dart`, `test/m515_finance_widgets_test.dart`,
`test/m515_correction_test.dart`, `test/m515_finance_test.dart` dan uji kontrak
versi dari `test/m51_backup_metadata_test.dart`. Satu uji memotong hari
Asia/Jakarta pada 23.59/00.00, menolak tanggal di luar cutoff dan masa depan,
serta memeriksa zona historis sesudah zona pengaturan berubah. Arsip Web
menggunakan `integration_test/m5151_manual_web_flow.dart` pada Chromium
headless dengan profil lokal terisolasi.

Pairing printer, scanner fisik, Drive eksternal dan eksperimen foto tidak
diulang karena jalurnya tidak berubah. Riwayat historis yang relevan tetap
tercantum pada laporan tahap asal. Pemeriksaan native baru dan batasnya
dicatat di [matriks DV8910](M5151_DV8910.md).
## Pemasangan mandiri sesudah CLOSED

Commit penutupan `3b0e71ca846daa00f6fbc0f21a9b6a26b1dc3ad2`
terverifikasi pada main dan cabang milestone sebelum satu instalasi
in-place +62→+63 pada Poco F6. Paket `com.example.kasir_app.skybee`,
sertifikat, APK SHA-256 dan UID cocok. Checkpoint SQLCipher terenkripsi
diperiksa sebelum instalasi. Sebanyak 137 sidik jari berkas cocok sebelum
startup, 176 tabel lama cocok setelah migrasi V74→V75, dan startup
memeriksa 181 tabel. Foreign key dan quick check lulus. Enam sidik jari
ordinary serta identitas paket cocok. Tidak ada reset atau uninstall.
[Bukti rollout](evidence/m5151/poco-final-rollout.json).