# M5.14 · Manajemen Pajak · CLOSED

Bukti susulan perangkat pada kandidat M5.15.1 dicatat di [matriks DV8910](M5151_DV8910.md).

## Koreksi dan gerbang penutupan 5.14

Basis koreksi adalah cabang `codex/m514-tax-management` pada
`c03ff0098b88`, build +59 skema 72. Kandidat **0.5.14+60** tetap pada
skema 72. Kontrol main awal M5.14 adalah `9ea669b`, +58 skema 71.
Eksperimen foto M5.13.2 tetap terpisah dan dijeda. M5.15 belum dimulai.

- Regresi awal menghasilkan pajak tambahan Rp0 ketika kategori memakai
  mode eksklusif dan mewarisi aturan PPN toko inklusif. Resolusi
  independen memulihkan Rp11.000 tambahan atas Rp100.000. Uji invers
  memakai Rp9.910 pajak termasuk dengan tagihan Rp100.000.
- Pengaturan klasifikasi mempertahankan setiap field sebagai pilihan
  awal. **Ikuti induk** menghapus override field terpilih dan klasifikasi
  eksplisit nol tetap mengakhiri pewarisan aturan. Produk menampilkan
  asal aturan dan mode. Perubahan basi harus ditinjau ulang.
- Jadwal memakai tengah malam kalender toko sebagai batas awal inklusif
  dan akhir eksklusif. UTC, WIB, WITA, WIT, gap, overlap dan instant lama
  diuji. Batas templat dan formula yang disetujui dipertahankan. Tanggal
  lokal yang mengonversi ke instant sebelum ambang lama ditolak, sehingga
  rilis ini tidak membuka backdating templat nasional.
- Pratinjau memakai batas jadwal untuk contoh harga ecer, grosir, satuan
  dan admin. Contoh eksklusif Rp100.000 berubah dari tagihan Rp105.000
  menjadi Rp107.000. Contoh inklusif menunjukkan perubahan pajak dan
  neto pada nominal pelanggan tetap. Konfirmasi memeriksa ulang bukti
  terhadap katalog dan jendela aturan tanpa memperbarui harga.
- Kelompok laporan menyediakan dasar komersial neto sebelum pembulatan,
  potongan kas, hasil setelah pembulatan, DPP, pajak termasuk/tambahan dan
  pajak tercatat menurut komponen. Retur dan batal menggunakan nilai
  bertanda. CSV melabelkan neto sebelum pembulatan, hasil sesudah
  pembulatan dan tagihan. Baris tanpa snapshot menyajikan nilai tercatat
  dengan penjelasan keterbatasan rincian.
- Detail retur Pemilik dari Laporan dan Laporan Pajak membuka referensi
  penjualan asal, komponen, koreksi pajak, pengurangan piutang, refund
  dibayar dan sisa refund. Struk penjualan digital dan termal memakai
  renderer dan snapshot yang ada. Cetak ulang dokumen retur khusus
  ditunda karena belum ada mekanisme historis yang dapat digunakan ulang.
- Pajak OFF untuk keempat preset. Pemilik melihat sakelar dan dapat
  membuka **Konfigurasi pajak**. Aktivasi eksplisit tetap melewati
  tinjauan. Preset/reset tidak mengubah status, master, penetapan atau
  fakta historis saat pajak aktif maupun saat konfigurasi tersimpan OFF.

Gerbang wajib meliputi regresi host, SQLite dan renderer, data pra-+60,
arsip kandidat, Web, uji Gudang LAN host/klien, fixture kandidat akhir
Poco dan Realme, kinerja Realme yang terdampak serta pemasangan mandiri
Poco in-place. Transfer Drive aktual, cetak fisik/Bluetooth/kalibrasi
dan pengulangan DV8910 dikecualikan dari penutupan. Transport maupun
otorisasi Drive tidak disentuh. Penerimaan stok LAN diuji melalui jalur
host/klien yang ada. Realisasi perangkat fisik kedua tidak diperlukan.
Pencatatan pajak pembelian dan kreditabilitas tetap ditunda.

### Bukti kandidat koreksi

| Pemeriksaan | Hasil |
| --- | --- |
| Host dan renderer | 62 kasus unik lulus pada pengujian ulang lengkap. Analyzer bersih. ID/EN PDF/teks dan raster termal 384 px lulus untuk label panjang dan pajak campuran. Fixture pembulatan eksklusif mencocokkan dasar Rp100.005, pajak Rp11.001, diskon kas Rp6, hasil barang Rp99.999 dan tagihan Rp111.000 dengan laporan reguler. [Hasil host](evidence/m514-correction/host-validation.json). |
| Gudang LAN | Loopback TLS memakai host dan klien asli. Barang baru memakai default, edit harga/kategori oleh host menjaga klasifikasi SKU, klien memposting penerimaan, checkout host menagih perlakuan efektif dan sesi Gudang ditolak saat mengubah pajak. Tidak diperlukan pengulangan pada perangkat kedua. [Hasil host](evidence/m514-correction/host-validation.json). |
| Regresi awal | [Reproduksi pada +59](evidence/m514-correction/inheritance-reproduction.json). |
| Poco F6 | Fixture kandidat lulus V71→72, snapshot, preset aktif dan nonaktif, retur historis, Aman V71/V72 dan Sederhana V72. Dua arsip donor memakai kode produksi +59 persis dari `c03ff0098b88` dan pembungkus APK fixture bernomor 60 untuk pemasangan Android in-place. Arsip Aman/Sederhana +59 dipulihkan pada kandidat. [Donor](evidence/m514-correction/poco-archive-baseline.json) · [Kandidat](evidence/m514-correction/poco-sqlcipher.json). |
| Realme C11 ARM32 | Fixture lulus jalur inti V71→72, tiga arsip kandidat, preset dan retur historis. [Bukti](evidence/m514-correction/realme-sqlcipher.json). |
| Mandiri Poco F6 | +59→+60 terpasang in-place. Checkpoint terenkripsi, sertifikat, UID dan 132 berkas cocok sebelum startup. Startup memverifikasi 164 tabel V72, foreign key dan quick check. Paket operasional cocok. Penyegaran akhir +60 juga lulus dengan 133 berkas cocok sebelum startup dan mengonfirmasi bukti startup yang dipertahankan. [APK](evidence/m514-correction/skybee-apk.json) · [Pemasangan awal](evidence/m514-correction/poco-rollout.json) · [Penyegaran akhir](evidence/m514-correction/poco-final-rollout.json). |
| Web | Chrome merender workspace +60 tanpa exception. Font simbol cadangan yang sama dengan baseline tidak tersedia. Restore valid dengan aturan dari toko, mode dari kategori, Rp333.000 tagihan, Rp33.000 tambahan, Rp11.000 koreksi retur dan Rp22.000 tercatat. [Startup](evidence/m514-correction/web-startup.json) · [Restore](evidence/m514-correction/web-restore.json). |
| Audit lokal | Audit UI 162 berkas, 792 lokasi tanpa berkas hilang. 28 pesan baru memiliki pasangan ID/EN dengan metadata. Skrip audit lokalisasi penuh memiliki kegagalan yang sama pada baseline, termasuk metadata lama dan hitungan ID lama. Audit delta menunjukkan 246 ID tetap dan tanpa pelanggaran baru. [Inventaris ringkas](evidence/m514-correction/ui-audit.json) · [Lokalisasi](evidence/m514-correction/localization-delta.json). |

UI Quick/Deep memakai bukti +59 karena kueri, ranking, alur hasil dan
render pencarian tidak berubah. Realme C11 profil ARM32 mengukur p95
669,922 ms Quick dan 1.110,895 ms Global Deep pada 10.002 SKU,
20.002 satuan dan 20 sampel hangat. Kinerja scan/submit diukur ulang
pada jalur yang terdampak kutipan. Uji ukur +60 awal melaporkan V71
dan V72 OFF, lalu transport ADB terputus sebelum marker aktif terekam.
Setelah USB Realme disambungkan kembali, fixture profil ARM32 +60 lulus
tiga mode pada 10.002 SKU, 120 penjualan awal, satu sampel awal dan 16
sampel hangat tiap mode. Mode aktif memakai pajak dan Campuran. p50/p95
dalam ms mengikuti waktu total operasi.

| Mode Realme C11 +60 | Barcode ke keranjang | Kutipan | Submit |
| --- | ---: | ---: | ---: |
| V71 kontrol | 467,504 / 483,643 | 83,269 / 83,501 | 849,465 / 866,111 |
| V72 pajak OFF | 466,640 / 483,534 | 83,411 / 84,087 | 849,492 / 866,952 |
| V72 aktif, Campuran | 515,676 / 517,322 | 116,714 / 117,520 | 982,419 / 999,012 |

Gerbang aktif terpenuhi dengan batas 1.000 ms scan dan 1.200 ms submit.
UID dan seluruh berkas fixture pra-uji cocok. [Hasil final +60](evidence/m514-correction/realme-checkout-final.json) ·
[Percobaan ADB terdahulu](evidence/m514-correction/realme-checkout-partial.json) ·
[Bukti UI +59](evidence/m514/realme-search-ui.json).

**Keputusan CLOSED.** Seluruh gerbang revisi memiliki bukti. Build
mandiri +60 yang sama sudah terpasang sebelum arahan penundaan
pemasangan berikutnya. Tidak diperlukan pemasangan ulang. M5.15 tetap
rencana berikutnya.

## Pemetaan dan rencana sebelum implementasi

Basis main 9ea669b, 0.5.13+58, skema 71. Worktree foto terpisah.
CashierStore.cart membaca kebijakan, PricingRead, LoyaltyService lalu
PaymentStore.quote. Sisipkan kalkulasi murni sesudah potongan, sebelum
CheckoutSettlement. CheckoutService.submit mengulang kutipan dalam transaksi
yang sama. Simpan komponen terpisah agar harga, promo, alokasi satuan dan
biaya admin lama tidak berubah. Tambahkan hanya pajak eksklusif pada header.
SaleReturnsService memakai nilai kumulatif setelah alokasi unit dan aturan
admin. CorrectionService membalik penjualan utuh. Rekonsiliasi pada validator
restore, laporan SQLite, tier dan perolehan poin, ReceiptSnapshots dan layout.
Gudang LAN tidak melakukan checkout. Import katalog tidak menulis aturan.
Konfigurasi Pemilik terpisah dari preset, registry Pengaturan dan otorisasi
ManagementService. Uji V71→72, data lama, kedua arsip, perangkat dan APK
mandiri setelah verifikasi. Tidak ada migrasi ulang data lama atau reset.

## Penggunaan dan kebijakan

- Pemilik membuka **Pengelolaan → Pengaturan toko → Pajak & Keuangan →
  Manajemen Pajak**. Pencarian Cepat mengarahkan ke kontrol yang sesuai.
  Status PKP, konfirmasi PBJT, aturan, mode harga, default, biaya admin,
  klasifikasi dan preferensi faktor pada struk memiliki tujuan tersendiri.
- Pajak mulai nonaktif pada Sederhana, Berkembang, Operasional Lanjutan
  dan Custom. Pilih konfigurasi lanjutan bila diperlukan. Pilihan dan
  reset preset mempertahankan keputusan pajak.
- Aturan dan mode masing-masing mengikuti urutan SKU, kelompok pajak SKU,
  kategori dan default toko terkonfirmasi. Ubah masing-masing penetapan
  secara eksplisit atau biarkan nilai target. CSV/XLSX katalog dan impor
  tidak membawa penetapan pajak. Satuan jual mengikuti SKU yang sama.
- Jendela aturan tersimpan dalam UTC. Editor baru memakai kalender toko.
  Pratinjau menampilkan contoh nilai sebelum/sesudah batas jadwal dan
  jumlah SKU yang terdampak. Jendela bertabrakan, jeda antar-revisi
  kelompok dan perubahan basi ditolak. Pemungutan dengan perlakuan
  yang tidak didukung memerlukan peninjauan Pemilik.
- Kasir melihat pajak termasuk dan tambahan pada ringkasan. Ketuk untuk
  membaca DPP, neto dan kelompok. Pembayaran tersimpan ditinjau ulang saat
  revisi atau jendela efektif berubah. Draf tetap dapat diedit ketika
  kutipan tidak tersedia. Detail dan formulir barang menampilkan perlakuan
  dan asal untuk Pemilik pada saat konfigurasinya aktif.
- **Laporan → Pajak** mengikuti tanggal toko dan dapat membuka detail per
  kelompok dan penjualan. Ringkasan menyajikan bruto, koreksi dan pajak
  tercatat bersih. Kasbon masuk saat penjualan. Pelunasan dan refund
  instrumen merupakan kejadian pembayaran tersendiri. **Ekspor laporan**
  CSV memuat baris pajak terperinci. XLSX tetap memakai cakupan periode,
  penjualan dan laba yang ada tanpa lembar detail pajak.

## Pemeriksaan sumber · 20 Desember 2026

- PMK 131/2024 Pasal 2–5 dan penjelasan DJP diperiksa untuk templat PPN v1.
  Penyerahan umum yang memenuhi syarat menggunakan tarif 12% dan faktor
  DPP 11/12. Nilai efektif 11%. Perlakuan 12% penuh memakai faktor 1 sesuai
  cakupan dan tanggal. Transisi Januari 2025 bagi penyerahan barang mewah
  kepada konsumen akhir berada di luar cakupan penjualan baru. Pemilik
  mengonfirmasi status PKP dan objek yang memenuhi syarat. Jalur PPN
  memakai IDR. [PMK 131/2024](https://jdih.kemenkeu.go.id/dok/pmk-131-tahun-2024) ·
  [Penjelasan DJP](https://pajak.go.id/id/siaran-pers/kebijakan-baru-ppn-mendorong-kesejahteraan-dengan-prinsip-gotong-royong) ·
  [Pemungutan PPN oleh PKP](https://www.pajak.go.id/index.php/id/pemungutan-pajak-pertambahan-nilai).
- JDIH menunjukkan PMK 11/2025 diubah PMK 53/2025. Riwayat PMK 53 memuat
  kaitan PMK 1/2026. DPP nilai lain atau besaran tertentu yang memerlukan
  perlakuan tersendiri dan penyerahan cuma-cuma tidak dimodelkan.
  PPnBM dan kombinasi yang memerlukan lebih dari satu pajak per komponen
  berada di luar cakupan. Templat penuh hanya menghitung komponen PPN
  dalam kasus yang dapat direpresentasikan. [PMK 11/2025](https://jdih.kemenkeu.go.id/dok/pmk-11-tahun-2025) ·
  [PMK 53/2025](https://jdih.kemenkeu.go.id/dok/pmk-53-tahun-2025) ·
  [PMK 1/2026](https://www.jdih.kemenkeu.go.id/dok/pmk-1-tahun-2026/summary).
- UU 1/2022 Pasal 50–59 mendefinisikan objek PBJT, dasar pembayaran, tarif,
  pengecualian dan kewenangan Perda. Konfigurasi PBJT umum membutuhkan
  konfirmasi independen, tarif positif sampai 10% dan referensi Perda
  yang diperiksa Pemilik. Tidak ada tarif daerah bawaan. Kasus khusus
  hiburan atau tenaga listrik dengan formula, batas, atau dasar lain
  memerlukan konfigurasi di luar templat umum.
  [UU 1/2022](https://jdih.kemenkeu.go.id/api/download/770ecf1d-664b-48a1-88f4-8849b8ca7258/1TAHUN2022UU.pdf).
- Definisi Harga Jual mengecualikan diskon yang dicantumkan dalam Faktur
  Pajak. Templat operasional menghitung potongan penjual dan penukaran
  poin sebagai potongan yang dialokasikan. Konfirmasi Pemilik mencakup
  perlakuan ini. Subsidi pihak ketiga, voucher tender dan klasifikasi
  bonus kena pajak memerlukan analisis tersendiri. Pembulatan unit minor
  memakai half-up sekali per komponen. DPP yang terlihat dibulatkan
  tersendiri untuk penyajian. Kaidah pembulatan rupiah penuh DJP berlaku
  untuk dokumen resmi yang dirujuk. Struk dan CSV SkyBee hanya catatan
  operasional. [UU PPN](https://www.pajak.go.id/id/peraturan/v3eV5cO2k1) ·
  [PER-11/PJ/2025](https://www.pajak.go.id/sites/default/files/lampiran/PER-11_PJ_2025_0.pdf).

## Kontrak nominal dan fakta untuk M5.15

- Untuk dasar komersial `B` dan tarif efektif rasional `n/d`, pajak
  tambahan dihitung dari `B × n/d`, pajak termasuk dari `B × n/(d+n)`.
  Tarif tersimpan dalam basis poin dan faktor dalam pembilang/penyebut.
  Templat berlabel PPN tetap menyimpan 1.200 bp dan faktor 11/12.
  Neto adalah dasar komersial dikurangi pajak termasuk. Tagihan adalah
  jumlah neto dan kedua bagian pajak dikurangi pembulatan kas.
- Nilai barang setelah promo dan poin menjadi dasar komersial. Biaya
  admin masih dikutip dari barang setelah promo sebelum poin. Komponen
  admin memakai aturan dan mode independen. Pembulatan kas dialokasikan
  pada neto barang dan admin dengan selisih prefix bulat. Perubahan
  pembulatan tidak membentuk kejadian pajak. MDR adalah estimasi
  merchant. Pendapatan barang, laba dan loyalitas mengeluarkan pajak
  termasuk dan tambahan dengan tetap mengeluarkan biaya admin.
- Identitas penjualan adalah pasangan `sale_transaction_id, component`.
  Identitas koreksi adalah pasangan `sale_return_id, component` atau
  `sale_transaction_reversals.id, component` untuk pembatalan penuh.
  Simpan arah, mata uang dan skala dari induk, tanggal pencatatan koreksi
  dan penjualan asli, awal jendela efektif, jenis dan klasifikasi aturan,
  komponen barang atau admin, DPP, pajak termasuk, pajak tambahan dan
  alokasi pembulatan. Data V71 tidak punya klasifikasi pajak. Nilai
  eksplisit nol dalam komponen skema 72 memiliki konteks klasifikasi.
- Retur mengalokasikan selisih kumulatif terhadap nominal unit asal
  sesudah pembulatan dengan aturan satuan dan diskon awal. Retur akhir
  menghabiskan sisa yang dapat dikembalikan. Pembatalan membalik fakta
  penjualan utuh pada periode posting reversal. Penerimaan kasbon dan
  payout tidak membentuk pajak kedua. Contoh fixture mencatat pajak
  termasuk Rp11.000 dan tambahan Rp33.002. Tiga retur untuk komponen
  eksklusif mengoreksi Rp33.002 dan menyisakan Rp11.000 tercatat.
- Bukti pajak pembelian ditunda pada pencatatan aplikasi. Kontrak lanjutan
  menggunakan identitas penerimaan atau faktur supplier dengan referensi
  penerbit, tanggal dokumen, basis dan pajak yang tertera dalam unit
  minor, jenis dan status kreditabilitas `unknown` atau `pending`
  sampai diverifikasi. NULL menyatakan tidak tersedia dan 0 menyatakan
  nol eksplisit. Bukti terpisah dari alokasi biaya persediaan, HPP,
  utang, kas, retur supplier dan estimasi pajak yang bisa dikreditkan.
  Tidak ada tabel tanpa penulis atau pengubah HPP otomatis.

## Pengukuran kinerja

Fixture pencarian dan kasir menggunakan 10.002 SKU, 120 penjualan awal,
satu sampel awal dan 16 sampel hangat per mode. Sampel pencarian mengukur
operasi service sampai hasil SQL. Scan mengukur barcode sampai draf,
kutipan membaca draf dan submit mengukur transaksi. Mode aktif memakai
Campuran, dua instrumen nontunai, admin Rp2.000 dan pajak inklusif.
Waktu di bawah dalam ms dan berformat p50/p95.

| Windows | Quick | Deep | Scan | Kutipan | Submit |
| --- | ---: | ---: | ---: | ---: | ---: |
| V71 | 49,231/58,095 | 37,681/44,671 | 8,346/232,498 | 1,859/2,566 | 25,009/289,114 |
| V72 pajak nonaktif | 43,984/51,087 | 33,430/39,850 | 6,985/71,344 | 1,710/2,102 | 12,344/28,838 |
| V72 Campuran dan pajak | 41,982/49,627 | 33,229/36,050 | 6,839/9,756 | 1,945/2,843 | 12,200/15,067 |

[Waktu mentah Windows](evidence/m514/windows-perf.json). Pengukuran host
mencakup variasi beban mesin. Gerbang Realme 1.000 ms Quick, 2.000 ms
Deep, 1.000 ms scan dan 1.200 ms submit tidak disimpulkan dari host.

Pada pengukuran diagnostik Realme, suite mencapai terminal lulus, tetapi
rekaman JSON terpotong oleh log Android. Baseline V71 dan V72 nonaktif
dapat dipulihkan utuh dari log asli. p95 scan/submit 516/1.032 ms pada V71
dan 483/900 ms pada V72 nonaktif. Kueri Quick lengkap mencapai p95
3.098/2.632/1.600 ms pada baseline, nonaktif, dan aktif. Nilai ini
mengukur kueri lengkap dan tidak mewakili waktu menuju hasil pertama
pada rute Quick produksi. [Bukti parsial](evidence/m514/realme-service-partial.json).
Fixture ulang menerbitkan satu objek JSON tiap mode. Pengujian UI
Quick dan Global memakai kembali ukuran, kueri, dan 20 sampel hangat
dari gerbang M5.11.

Gerbang UI Realme C11 ARM32 mode profil diuji pada 10.002 SKU dan
20.002 satuan. Satu sampel awal dan 20 sampel hangat diambil untuk kueri
`synthetic spring water carton`. Quick diukur dari input hingga hasil
bisa diketuk. Global Deep diukur dari ketukan hingga hasil dirender.

| Realme C11 · UI | Quick p50/p95 (ms) | Deep p50/p95 (ms) |
| --- | ---: | ---: |
| V71 kontrol | 663,206/765,059 | 1.059,777/1.112,206 |
| V72 pajak aktif | 657,449/669,922 | 1.054,112/1.110,895 |

Keduanya memenuhi batas Quick 1.000 ms dan Global Deep 2.000 ms. UID
dan berkas fixture sebelumnya cocok. [Bukti UI Realme](evidence/m514/realme-search-ui.json).

Ulangan lengkap Realme C11 ARM32 mode profil memakai 10.002 SKU,
120 penjualan awal dan 16 sampel hangat per mode. Nilai berikut memakai
waktu operasi total dalam ms.

| Realme C11 · Kasir | Barcode ke keranjang p50/p95 | Kutipan p50/p95 | Submit p50/p95 |
| --- | ---: | ---: | ---: |
| V71 kontrol | 499,775/865,578 | 83,305/99,612 | 948,939/3.014,946 |
| V72 pajak nonaktif | 482,288/499,145 | 83,381/84,744 | 882,887/915,951 |
| V72 Campuran dan pajak | 516,184/516,759 | 116,613/117,167 | 1.016,127/1.033,109 |

V72 memenuhi batas scan 1.000 ms dan submit 1.200 ms di kedua mode.
Lonjakan submit V71 terlihat pada ulangan ini. Putaran V71 terdahulu
mencatat p95 1.031,811 ms. Sampel dan waktu lease disimpan di
[bukti kinerja checkout Realme](evidence/m514/realme-checkout-perf.json).
Catatan logcat terpisah per mode memungkinkan ketiga hasil direkam utuh.

## Matriks penerimaan kandidat

Tanggal fixture 20 Desember 2026. Paket mandiri 0.5.14+59, skema 72,
Android SDK 36, Flutter 3.44.7. Arsip dan basis perangkat pengujian
terisolasi menggunakan paket integrasi.

| Pemeriksaan | Hasil |
| --- | --- |
| Analyzer dan suite Windows | Analyzer bersih. 190 kasus unik lulus menurut keluaran test runner setelah retest. Mencakup revisi, default empat preset, tax OFF, campuran inklusif/eksklusif, kasbon, poin, void, ekspor, HPP, dan koreksi. |
| Keranjang besar dan rollback | 36 baris barang dengan tiga perlakuan, admin eksklusif, dua tender nontunai dan tunai. Kegagalan sesudah payment mengembalikan fingerprint basis data. Retry menghasilkan satu penjualan dan 37 komponen. |
| Akses dan layar | Rute Pencarian Cepat pajak ID/EN membuka sakelar nonaktif pada 320 px dan teks 2×. Izin Pemilik, penolakan saat terkunci dan pada sesi Gudang, arsip pascakoreksi, jadwal dan draf kedaluwarsa diperiksa pada fixture host. Audit inventaris menemukan 161 berkas dan 787 lokasi tanpa berkas hilang. Seluruh 59 pesan pajak mempunyai pasangan ID/EN dan metadata. |
| Struk | Renderer digital dan tile 384 px untuk profil 58 mm menampilkan fakta pajak. Pencetakan fisik, kalibrasi printer dan hasil kertas belum diuji. |
| Poco F6 SQLCipher | [Lulus](evidence/m514/poco-fixture.json) V71→72, Backup Aman V71/V72 dan Backup Sederhana V72. Snapshot, retur residual, UID dan data paket yang terdeteksi cocok. |
| Realme C11 ARM32 SQLCipher | [Lulus](evidence/m514/realme-fixture.json) jalur inti, ketiga arsip dan rekonsiliasi nominal. |
| DV8910 (hardware) / AX810 (reported model) / DV8947-KIX (reported device), Android 11 | [Lulus](evidence/m514/dv-fixture.json) pada `192.168.0.102:5555`. Paket fixture dipasang in-place. Ketiga arsip, nominal, UID dan sidik jari fixture cocok. |
| Chrome | [Startup](evidence/m514/web-startup.json) tanpa exception, dengan font simbol cadangan yang sudah diketahui belum tersedia. [Restore workspace](evidence/m514/web-restore.json) memulihkan skema 72, Rp333.000 payable, Rp33.000 pajak tambahan dan Rp22.000 pajak tercatat sesudah retur. |
| APK dan pemasangan mandiri | [Mandiri](evidence/m514/skybee-identity.json) dan [operasional](evidence/m514/ordinary-identity.json) lulus identitas, ABI, sertifikat dan alignment 16 KiB. APK operasional merupakan artefak. [Poco F6](evidence/m514/poco-rollout.json) lulus instalasi +58→+59, cocok 130 berkas sebelum startup dan 160 tabel faktual pada migrasi, serta FK dan quick check. Paket operasional cocok dengan baseline. |
| Realme C11 kinerja | UI Quick/Deep dan operasi scan/submit V72 aktif dan nonaktif lulus. Percobaan terdahulu mencakup kueri fixture yang gagal, pemotongan JSON dan timeout logcat. Bukti terbaru mencatat hasil utuh dan sidik jari fixture cocok. |
| Batas bukti | Transfer Drive aktual, pencetakan fisik, dan pengujian lintas perangkat LAN untuk katalog/penerimaan belum diverifikasi pada M5.14. Native inti memakai kandidat sebelum koreksi tampilan draf kedaluwarsa dan batas pembulatan ekstrem. Perubahan berikutnya lulus host dan aplikasi mandiri lulus startup/migrasi. Retur menampilkan koreksi di layar dan laporan. Cetak ulang khusus dokumen retur belum tersedia. |

Tabel di atas merekam bukti kandidat +59. Gerbang koreksi +60 mengikuti
keputusan pada bagian awal laporan. Kontrak pajak pembelian tetap tersedia
untuk pekerjaan lanjutan tanpa menambah pencatatan faktur atau HPP.
