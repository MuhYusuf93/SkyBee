# M5.14 · Manajemen Pajak · OPEN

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
  dan Custom. Pemilihan atau reset preset mempertahankan pilihan pajak.
  Tinjau lalu konfirmasi untuk mengubah atau mematikan pemungutan.
  Pratinjau memeriksa seluruh SKU aktif dan menampilkan jumlah terdampak
  serta contoh harga eceran, grosir dan satuan berharga sendiri. Editor
  mencantumkan tanggal revisi terjadwal. Contoh harga memakai tanggal
  tinjauan saat ini, sehingga perubahan tarif terjadwal memerlukan
  pemeriksaan nilai masa depan dari tarif dan faktor yang ditampilkan.
- Urutan resolusi adalah aturan langsung SKU, kelompok pajak SKU, aturan
  kategori dan default toko yang dikonfirmasi. Nilai eksplisit di luar
  objek mengakhiri resolusi. Kategori gudang tidak mengklasifikasikan
  produk tanpa penetapan Pemilik. Satuan jual mengikuti SKU yang sama.
  Barang baru dan impor mengikuti default yang disetujui. CSV/XLSX
  katalog tidak membawa atau mengubah penetapan pajak. Perubahan kategori
  memengaruhi pewarisan untuk penjualan berikutnya.
- Setiap konfirmasi membuat satu revisi profil. Aturan kelompok memiliki
  ID dan jendela waktu UTC awal inklusif serta akhir eksklusif. Jendela
  bertabrakan dan jeda antara dua revisi kelompok ditolak. Aturan tanpa
  jendela aktif, produk hadiah yang memerlukan dasar khusus, dan status
  yang bertentangan menahan pembayaran sampai ditinjau Pemilik.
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

Status **OPEN**. Bukti pembelian tetap berupa kontrak karena penerimaan stok
saat ini menyimpan biaya valuasi dan referensi supplier tanpa nominal pajak
faktur yang bisa diverifikasi secara independen. Pencatatan faktur dan
kreditabilitas memerlukan alur dokumen tersendiri. Gerbang kinerja Realme V72 telah lulus. Bukti printer fisik, Drive aktual
dan lintas perangkat LAN tetap terbuka. Pratinjau tarif masa depan dan
cetak ulang khusus retur memiliki batas yang disebut di atas. M5.15 dapat memakai fakta penjualan dan koreksi yang ditetapkan
di atas.
