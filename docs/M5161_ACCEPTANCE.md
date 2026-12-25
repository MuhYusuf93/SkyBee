# M5.16.1 · Integritas Bisnis dan Keuangan · CLOSED

Baseline audit dan HEAD awal `7c93f8dc0bc61ef4064e6b9658ad66b3a063aeb8`
di `main`, dengan pohon kerja bersih, versi `0.5.15+72`, skema 82.
Milestone induk M5.16 tetap OPEN. Tahap aktif hanya M5.16.1.

## Pemetaan awal sebelum perubahan kode

| Area | Pemeriksaan repositori pada baseline | Jenis |
| --- | --- | --- |
| Penerimaan | `receipt_draft_service.dart` menulis stok bersama tagihan opsional dan pembayaran awal pemasok dalam satu transaksi. `finance_sources.dart` memasangkan penerimaan dengan `inventoryFunding`. Penerimaan langsung tanpa bukti bayar tidak menggerakkan dana. | Jalur yang dipertahankan. Pembayaran langsung tanpa pemasok, bukti bayar sebelumnya, modal barang dan cakupan pendanaan perlu ditelusuri. |
| Persediaan | Jurnal memakai akun `stockAdjustment` untuk beberapa sumber. `business_reports.dart` mengurangi `writeDown` dari retur penjualan melalui kohort retur. | Perlu penyebab terstruktur dan pengakuan rugi yang mengecualikan retur yang sudah diakui. |
| Laporan dan pajak | Ringkasan memakai kohort HPP diketahui dan membedakan hasil parsial. Pajak penjualan dan retur memiliki sumber jurnal. | Perlu verifikasi cakupan biaya/pendanaan, setoran pajak, agregat dan konsistensi ekspor. |
| Presisi | Laporan keuangan baru menggunakan komponen pecahan/radix pada agregat. `sqlite_reports_repository.dart` masih menggunakan `SUM(inventory_value_micros)` untuk nilai posisi. | Risiko overflow yang dapat direproduksi dengan beberapa nilai integer sah. |
| Penutupan periode | Laporan dihasilkan dari periode dan fakta terkini melalui `_businessReportOn`. | Kontrak baru untuk snapshot opsional dan perbandingan basis. |
| Investor | Daftar versi hanya membatasi tanggal mulai terhadap akhir periode dan pemeriksaan penerus terhadap awal. Pratinjau/final memakai batas yang sama secara waktu. | Predikat memperbolehkan awal di tengah periode atau penerus di tengah periode. Perlu uji batas, jalur manual dan pembeda arsip historis. |
| Pemulihan | Jalur staging dan validasi logis telah tersedia, termasuk validasi alokasi manual investor dari perintah. | Fakta baru harus diperiksa saat restore tanpa menulis ulang bukti V82. |

Urutan verifikasi meliputi sumber dan klasifikasi, laporan dan presisi,
penutupan dan Investor, lalu rekonsiliasi lintas modul dan penerimaan.
Bukti untuk setiap revisi kandidat dibedakan di bawah.

## Kandidat implementasi `0.5.16+73 / V83`

Penerimaan memakai fakta persediaan dan satu transaksi untuk pendanaan
terkonfirmasi. Alokasi yang ditambahkan kemudian tetap terkait penerimaan.
Tagihan pemasok memakai jalur status, kredit, retur dan pembayaran lama.
Konfirmasi tanpa pendanaan mempertahankan nilai stok dan status belum
diketahui. Pengeluaran terdahulu hanya dapat dikoreksi melalui tautan
berbukti dengan nominal yang belum dipakai. Modal barang mengkredit modal
usaha tanpa menambah hak Investor. Pendanaan yang masih aktif menjadi
dependensi pembalikan penerimaan.

Opname membagi selisih bersih menurut penyebab stabil. Koreksi nilai dan
tracking tetap tercatat sebagai operasi tersendiri. Pelepasan barang
`waste` historis memiliki bukti disposisi dari jenis operasi yang tetap.
Penyesuaian historis yang ambigu ditampilkan sebagai belum terklasifikasi.
Kerugian retur pelanggan dan koreksi pemasok tetap memakai sumber asal.
Tinjauan Pemilik memakai penyebab efektif terbaru untuk selisih bersih.
Setiap revisi mencantumkan alasan, operasi asal, waktu dan audit. Tinjauan
berlaku untuk seluruh selisih operasi. Pembagian beberapa sebab tetap
tersedia pada konfirmasi opname awal.

Pembayaran pajak dibatasi oleh komponen yang diakui pada jurnal penjualan
setelah koreksi dan pembayaran yang terkait. Posisi pajak masih menandai
keterbatasan saldo awal. Penutupan periode menyimpan ringkasan dan cakupan
per periode. Bukti lengkap, ekspor aktif dan koreksi setelah penutupan
tetap memakai sumber terkini sesuai basis yang dipilih. Perubahan versi
kesepakatan di tengah periode memerlukan pemecahan periode atau jalur
penetapan manual yang dikonfirmasi.

## Rekonsiliasi terarah Windows

Uji terarah pada kandidat antara menyelesaikan satu skenario gabungan
dalam 57 detik. Angka harapan dan hasil sesuai tabel. Perubahan kandidat
sesudah pemeriksaan ini memerlukan pengujian ulang.

| Fakta | Harapan dan hasil kandidat antara |
| --- | ---: |
| Pendanaan pembelian | Dana berkurang Rp100.000, 5 unit masuk, hasil usaha sama, retry satu fakta |
| Penjualan dasar fixture | Rp1.000.000 |
| HPP dan laba kotor | Rp600.000 dan Rp400.000 |
| Kerugian opname | Rp75.000 untuk 5 unit, terdiri dari Rp45.000 rusak dan Rp30.000 hilang |
| Hasil setelah opname | Rp238.000, saldo dana sama sebelum dan sesudah opname |
| Setoran pajak | Rp10.000 kewajiban sumber. Rp4.000 disetor, sisa Rp6.000. Pelunasan menyisakan 0, pembalikan Rp4.000 membuka kembali Rp4.000. Hasil usaha sama. |
| Snapshot periode | Koreksi pendapatan Rp5.000 meningkatkan laporan terkini sebesar Rp5.000. Nilai pada laporan saat tutup periode tetap. |
| Agregat signed | `18446744073709551610` dari empat integer SQLite dengan tanda campuran |

Percobaan awal Windows mengalami dua timeout pada suite laporan dan tahap
berikutnya menemukan rujukan mata uang laci yang salah di validator.
Validator memakai metadata sesi laci pada revisi perbaikan. Percobaan
awal ketiga perangkat berhenti pada guard namespace fixture sebelum
rekonsiliasi. Runner memverifikasi hash berkas yang sudah ada, identitas
paket terlindungi dan UID fixture. APK integrasi tetap terisolasi.

Pemilik meminta memakai Poco F6 untuk keperluan pribadi. Pekerjaan
perangkat itu dijeda sebelum kandidat berikutnya dipasang. Hasil awal
tetap tercatat sebagai gagal pada setup fixture. Penerimaan Poco F6
tetap wajib. Pemilik kemudian menyatakan perangkat tersedia kembali
dan pengujian dilanjutkan menggunakan paket integrasi.

## Bukti kandidat antara per platform

| Lingkungan | Hasil aktual | Cakupan |
| --- | --- | --- |
| DV8910 / AX810 / DV8947-KIX · Android 11 | Lulus kandidat kedua, 277.461 ms. | Rekonsiliasi 147.292 ms dan restore Sederhana. Hash berkas fixture lama serta UID cocok. |
| Realme C11 | Lulus kandidat kedua, 281.326 ms. | Rekonsiliasi 152.116 ms dan restore Sederhana. Hash berkas fixture lama serta UID cocok. |
| Poco F6 | Percobaan pertama gagal pada namespace fixture. | Paket ordinary dan mandiri tetap cocok pada verifikasi hash serta identitas. Pengujian kandidat terbaru dilanjutkan setelah perangkat tersedia. |
| Chromium terisolasi | Lulus skenario V83 dan restore melalui slot browser. | Pemeriksaan pasca-reload 530 ms. Angka itu mencakup pemeriksaan snapshot yang dipulihkan dan tidak mencakup waktu pembuatan fixture. |

Kandidat kedua Android memakai SHA-256
`c2387fb3fd7dc4c534bd6650d24e8533575cb6aa43b85d524ac4392a8bde3d08`.
Putaran Chromium sebelum koreksi sempat gagal karena fixture mencoba membaca
berkas lokal dari artefak Web. Fixture membaca byte browser pada percobaan
yang lulus. Percobaan sebelumnya tetap dicatat terpisah.

## Bukti kandidat V83 sebelum tinjauan ulang penyebab stok

Windows lulus 16 uji dalam 5 menit 40 detik dengan suite laporan usaha,
analitik, Investor, widget opname, dan rekonsiliasi V83. Dua skenario lama
yang menjamin perilaku V81 dan V82 kini membuka versi skema tersebut secara
eksplisit. Analisis statis lulus pada revisi tersebut. Chromium terisolasi
lulus dengan V83 dan pemulihan via slot browser. Pemeriksaan sesudah reload
612 ms, terpisah dari penyiapan dan pemulihan fixture. Ekspor CSV dan PDF
berbasis snapshot diuji dalam fixture sebelum restore.

| Perangkat | Kasus | Rekonsiliasi awal | Total fixture | P95 ringkasan |
| --- | --- | ---: | ---: | ---: |
| DV8910 / AX810 / DV8947-KIX · Android 11 | V82→V83, arsip Sederhana dan pulihkan. [Bukti](evidence/m5161/dv-simple.json). | 203.095 ms | 304.515 ms | 621 ms |
| Realme C11 | V82→V83, arsip Sederhana dan pulihkan. [Bukti](evidence/m5161/realme-simple.json). | 207.507 ms | 308.712 ms | 533 ms |
| Poco F6 | V82→V83, arsip Sederhana dan pulihkan. [Bukti](evidence/m5161/poco-simple.json). | 135.680 ms | 205.800 ms | 533 ms |
| Poco F6, kandidat dengan cakupan biaya | Ulang rekonsiliasi, migrasi dan restore Sederhana | 137.102 ms | 208.070 ms | 564 ms |

Tiga baris pertama memakai APK
`e362be8f7ccc1c1d6f5caf21c02867f797eb13f3fc154f527f7a0c7ee3751050`.
Baris keempat memakai APK
`31348299134e67c974f8a82f0c436b2a79e1df6c6ee920f78e3c609a3228579b`.
P95 memakai sepuluh pengukuran per perangkat atas fixture kecil. Waktu
tersebut adalah waktu ujung ke ujung dari pemanggilan laporan di fixture.
Perbandingan beban besar dan pemisahan waktu antre/lease masih dibutuhkan.
Runner membandingkan UID, APK, dan hash berkas paket terlindungi serta
mempertahankan fixture integrasi. Pada pengulangan Poco F6, 153 berkas
mandiri dan 6 berkas paket biasa cocok.

## Bukti revisi klasifikasi

- Windows lulus fixture revisi dalam 1 menit 35 detik. Menandai selisih
  sebagai belum terklasifikasi mengubah hasil terkini dari Rp283.000 ke
  Rp358.000. Penetapan ulang sebagai kekurangan mengembalikan rugi Rp75.000
  dan hasil Rp283.000. Kuantitas 95, dana dan hasil saat ditutup tetap sesuai
  fakta sebelum revisi. Retry, revisi usang dan arah sebab yang keliru diuji.
- Chromium lulus pada skema 83 dengan pemulihan slot browser. Pemeriksaan
  sesudah reload 640 ms. [Bukti Chromium](evidence/m5161/chromium.json).
  Pengulangan dengan metadata aplikasi +73 juga lulus. Pemeriksaan
  sesudah reload 358 ms. [Bukti Chromium +73](evidence/m5161/chromium-v73.json).
- Regresi Windows pada V83 lulus 49 uji dalam 4 menit 17 detik. Suite
  mencakup retur pelanggan, pendanaan dan retur pemasok, pajak, laporan,
  analitik, Investor dan widget opname. Uji retur lama mencakup kesalahan
  di tengah posting, percobaan ulang, karantina, pengurangan piutang lebih
  dulu dan penyelesaian refund dengan pecahan yang benar.
- Fixture gabungan V83 dan empat uji loyalitas lulus di Windows dalam
  1 menit 17 detik. Dua penjualan Rp200.000, masing-masing dikembalikan
  Rp100.000. Pembayaran Rp50.000 menyisakan kasbon Rp50.000 tanpa refund.
  Pembayaran Rp170.000 menghasilkan kewajiban refund Rp70.000 yang baru
  mengurangi dana laci saat dibayar. Karantina mengakui Rp60.000 melalui
  retur dengan nol kerugian opname tambahan. Penerimaan Rp100.000 dibayar
  awal Rp40.000, menyisakan Rp60.000 utang pemasok, lalu dilunasi. Bukti
  beban sebelumnya Rp12.000 dan modal barang Rp8.000 mendanai penerimaan
  berikutnya dan tidak membentuk arus keluar kedua. Arsip dengan sebab
  stok yang bertentangan dengan arah selisih ditolak.
- Putaran Windows berikutnya lulus sembilan uji rekonsiliasi, metadata
  backup dan audit migrasi mandiri dalam 1 menit 31 detik. Dalam toko
  yang sama, satu penjualan barang satuan berpromo dan satu kemasan
  mengenakan Rp50.800 termasuk pajak Rp4.618, dibayar Rp20.800 tunai
  dan Rp30.000 QRIS. Laporan merekonsiliasi penjualan neto Rp46.182,
  HPP Rp20.000 dan laba kotor Rp26.182. Saldo anggota bertambah empat
  poin dan sisa empat unit kemasan bernilai Rp32.000. Pengujian metadata
  memastikan konstanta versi, label aplikasi dan versi arsip mengikuti
  `0.5.16+73`. Bukti Android sebelumnya memakai APK +73 dengan konstanta
  versi Dart +72. Perbedaannya ada pada label dan metadata versi.
- Uji batas laporan stok Windows memverifikasi satu nilai sah
  `6000000000000000000` mikro. Dua nilai menghasilkan subtotal matematis
  `12000000000000000000` mikro. Antarmuka integer lama mengembalikan
  `reportAmountOutOfRange` secara eksplisit. Fixture lintas platform juga
  menguji jumlah bertanda `18446744073709551610` terhadap oracle `BigInt`.
- APK debug biasa `com.example.kasir_app` versi `0.5.16+73` berhasil
  dibangun untuk verifikasi identitas paket lokal dengan SHA-256
  `9033753ba6fe9ecd44586c4a5fb8e81781d905542a900c8c13148c5abcd7397f`.
- Kandidat pemulihan Aman awal mencapai pemulihan dan pemeriksaan laporan
  beku pada tiga perangkat. Percobaan penjualan sesudahnya berhenti karena
  fixture mempertahankan layanan keranjang yang berasal dari generasi basis
  data sebelumnya. Kandidat berikutnya memakai komposisi ulang layanan,
  sesuai jalur produksi setelah `DatabaseReplacement`.

## Migrasi dan pemulihan dengan penjualan lanjutan

APK integrasi `9f0d3658e502f718f7aa82717e1082f3129e69239f5ed2fabedf27ad9382b831`
memeriksa V82→V83, revisi penyebab, cadangan Sederhana dan Aman, penjualan
kasbon Rp110.000 setelah restore, serta pembuatan cadangan Aman kedua.
Pembagian P95 mengambil waktu sejak antrean masuk hingga perolehan lease,
lalu waktu eksekusi saat lease dipegang. Sampel terdiri dari sepuluh
panggilan Ringkasan setelah pemulihan.

| Perangkat | Rekonsiliasi awal | Total fixture | P95 Ringkasan | P95 antre/lease | P95 eksekusi |
| --- | ---: | ---: | ---: | ---: | ---: |
| DV8910 / AX810 / DV8947-KIX · Android 11 | 222.028 ms | 453.189 ms | 620 ms | 20 ms | 580 ms |
| Realme C11 | 228.031 ms | 455.091 ms | 583 ms | 17 ms | 549 ms |
| Poco F6 | 146.224 ms | 312.489 ms | 551 ms | 17 ms | 518 ms |

Ketiga perangkat lulus tanpa ANR yang teramati pada fixture ini. DV8910
tetap menggunakan sesi pengujian biasa dengan `stay_on_while_plugged_in=0`.
[Bukti DV8910](evidence/m5161/dv-acceptance.json) ·
[status daya](evidence/m5161/dv-power.json) ·
[bukti Realme C11](evidence/m5161/realme-acceptance.json).

Pada Poco F6, identitas kedua paket terlindungi dan UID fixture cocok.
Runner mengonfirmasi kecocokan 153 berkas mandiri, 6 berkas biasa dan
berkas fixture lama. [Bukti Poco F6](evidence/m5161/poco-acceptance.json).

## Regresi beban laporan 10.000 kaki jurnal

Fixture M5.15.3 yang sama menjalankan 5.000 posting sintetis pada V83.
Runner lulus migrasi V79→V83, restore, restart, izin Pemilik, detail native,
serta pembuatan PDF/CSV. Pengukuran tunggal di bawah dipisahkan dari P95
ringkasan kecil. Angka pembanding berasal dari penerimaan awal V80.

| Perangkat | Muat V80 → V83 | Filter V80 → V83 | Detail V80 → V83 | CSV V80 → V83 |
| --- | ---: | ---: | ---: | ---: |
| DV8910 / AX810 / DV8947-KIX | 861 → 943 ms | 878 → 953 ms | 742 → 821 ms | 18.299 → 21.019 ms |
| Realme C11 | 965 → 1.066 ms | 999 → 1.096 ms | 866 → 934 ms | 21.470 → 24.233 ms |

Kedua perangkat menunjukkan waktu lebih tinggi pada sampel V83. Hasil
angka, navigasi dan ekspor lulus. Perbandingan tidak mengukur variasi antar
putaran dan belum memisahkan antre/lease untuk beban besar. Tidak ada
ambang numerik untuk fixture ini pada penerimaan sebelumnya.
[Pembanding V80](M5153_ACCEPTANCE.md#penerimaan) ·
[Bukti DV8910](evidence/m5161/dv-report-load.json) ·
[bukti Realme C11](evidence/m5161/realme-report-load.json).

## Gerbang penutupan

Rekonsiliasi gabungan mencakup penjualan tunai/dompet/kasbon, pencairan,
pendanaan sebagian dalam dua alokasi, pelaporan rugi opname, setoran pajak,
snapshot dan koreksi pendapatan. Pengujian V83 memeriksa kelebihan alokasi
yang membatalkan posting, retry dan arsip dengan alokasi sebab yang
dimanipulasi. Panduan [alur](ALUR_LENGKAP_APLIKASI_SKYBEE.md) dan
[skema](SCHEMA.md) menjelaskan dampak peran dan sumber.

Penerimaan ditutup pada 26 Desember 2026 untuk `0.5.16+73 / V83`. Sumber
aplikasi dan fixture Windows berada pada `47acce974dbc8f06a2dede5b110a784ad9a8862e`.
Analisis statis dan pemeriksaan pasangan 45 kunci katalog ID/EN lulus.
Migrasi dan pemulihan lulus pada ketiga perangkat. Implementasi dan
dependensi printer, perangkat pemindai, dan Google Drive tidak berubah.
Pemeriksaan hardware printer dan akun Drive lama tidak diulang.

Tinjauan penyebab lanjutan berlaku untuk satu operasi bersih. Selisih
antarbatch yang berimbang tetap terlihat di bukti opname. Pendanaan
penerimaan langsung dengan beberapa kelompok ditinjau dari riwayat per
penerimaan. Snapshot menyimpan ringkasan dan cakupan. Rincian akun dan sumber
dibaca dari laporan terkini. Setoran pajak internal memakai komponen asal
yang diketahui, dan saldo awal yang kurang bukti tetap parsial.

## Pemasangan mandiri Poco F6

Satu pembaruan `com.example.kasir_app.skybee` dipasang in-place pada
26 Desember 2026 sesudah commit penutupan
`c52308072d7f0ad75ff127f7e30b7cd4fd3becf4`. APK terpasang cocok dengan
artefak `d192d83f20625541bdabf476bd20f5f0bb9829a70640c165e67fe8ab816fb72e`.
Sertifikat cocok dengan versi sebelumnya dan UID tetap `10384`.
Checkpoint basis data terenkripsi cocok dengan sidik jari sumber. Sebelum
startup, sidik jari 153 berkas mandiri cocok setelah pemasangan. Setelah
startup, verifikasi migrasi V82→V83 menjaga fakta lama, foreign key valid
dan `quick_check` berhasil. Audit startup memeriksa 216 tabel dan layar
Kasir terbuka. Enam berkas dari paket biasa juga cocok.
[Bukti identitas APK](evidence/m5161/standalone-apk.json) ·
[bukti pemasangan](evidence/m5161/poco-rollout.json).
