# M5.11 · Multisatuan adaptif

**Status OPEN.** Checkpoint pengembangan 0.5.11+52 memakai skema 68.
Baseline GitHub `ed7af12` memakai 0.5.10+51 dan skema 67. M5.10 dan
M5.10.1 tetap CLOSED. Payment & Loyalty ditunda tanpa nomor baru. Fondasi
Advanced Reporting & Analytics tetap pada M5.10.

## Implementasi dan keputusan

- Satu baris keranjang per SKU menyimpan total dasar dan pilihan satuan.
  Pemilihan satuan langsung memakai faktor snapshot. Barcode dasar tetap
  menambah satu unit dasar. Harga khusus bersaing dengan kandidat mesin
  M5.10, termasuk ketika satu SKU memuat beberapa satuan.
- Baris penjualan tetap satu per SKU. Struk membaca rincian dari snapshot.
  Retur satuan hanya mengambil alokasi pada satuan transaksi tersebut.
  Retur pecahan fisik memakai saldo bagian yang tersedia. Rentang retur
  disimpan untuk memeriksa batas kumulatif, nominal dan HPP saat restore.
- Penerimaan dan stok awal memakai perkalian biaya per baris sebelum
  menghitung HPP dasar. Opname menyimpan rincian hitung dan memosting
  penyesuaian dalam unit dasar. Faktor dan revisi diperiksa kembali.
- CSV/XLSX produk V2 menambah sel `Multisatuan (JSON)` atau
  `Multiple units (JSON)`. Contoh satu isi sel ialah
  `[{"label":"Dus","factor":24,"priceMinor":60000,"barcode":"00001234","purchase":true,"sale":true}]`.
  `priceMinor` mengikuti mata uang toko. Barcode harus berupa teks. Sel
  kosong mempertahankan satuan yang sudah ada. Header resmi V1 tetap dibaca.
- Gudang LAN meminta kemampuan `unitsVersion=1`. Host mengirim label,
  faktor, identitas dan revisi satuan pembelian. Host memeriksa fakta itu
  saat posting. Klien memeriksa kemampuan host sebelum mengirim muatan
  satuan yang disimpan. Jalur LAN yang sudah ada berfokus pada penerimaan.

## Matriks keputusan MU

| ID | Implementasi dan batas penerimaan |
| --- | --- |
| MU01 | Satu saldo SKU dan relasi `product_units`. Fixture inti PASS. |
| MU02 | Varian dan ukuran tetap metadata SKU M5.8.1. Verifikasi kombinasi baru masih terbuka. |
| MU03 | Label, faktor bulat, harga nullable dan barcode teks. Fixture inti PASS untuk contoh faktor/harga dan konflik kode. |
| MU04 | Flag pembelian, penjualan dan nonaktif. Fixture menunjukkan konfigurasi nonaktif dan snapshot historis tetap terbaca. |
| MU05 | Form barang menambah panel Multisatuan. Uji penerimaan UI khusus masih terbuka. |
| MU06 | Stok awal, penerimaan, draft dan opname memakai konversi gabungan. Bukti terarah tercantum di bawah. |
| MU07 | Basis stok, HPP, batch, expiry dan ledger memakai jumlah dasar. Fixture penerimaan inti PASS. |
| MU08 | Default kandidat dan penyuntingan terpilih memakai konfigurasi yang dapat diperbarui per SKU. Bukti matriks gabungan masih terbuka. |
| MU09 | Hasil tetap satu SKU. Aksi dasar dan pemilih eksplisit tersedia. Uji satu ketukan fisik masih terbuka. |
| MU10 | Resolver barcode persis, identitas unit dan guard unit aktif. Fixture layanan PASS. HID dan kamera fisik masih terbuka. |
| MU11 | Pencocokan nama/alias dan filter satuan tersedia. Penerimaan paginasi dan ambiguitas katalog besar masih terbuka. |
| MU12 | Harga khusus masuk mesin M5.10. Contoh transaksi dan pembulatan terarah PASS. Penerimaan seluruh kombinasi baru masih terbuka. |
| MU13 | Jumlah dasar agregat dan draf campuran tersedia. Fixture 39 dasar dan Rp101.000 PASS. |
| MU14 | Checkout dan struk membaca snapshot. Retur menyimpan rentang alokasi. Penerimaan ekspor laporan dan format thermal/PDF masih terbuka. |
| MU15 | V67→V68 memigrasikan kemasan lama sebagai slot pembelian. Fixture SQLCipher inti PASS. Audit seluruh tabel toko baru dilakukan pada rollout final. |
| MU16 | Konfigurasi memakai sakelar kemasan preset yang sudah ada. Pemeriksaan semua transisi dengan data multisatuan masih terbuka. |
| MU17 | Muatan transfer, snapshot backup dan negosiasi penerimaan LAN diperluas. Restore dua mode dan opname LAN masih terbuka. |
| MU18 | Nominal dan kuantitas fixture inti identik pada tiga perangkat. Pengukuran kinerja pembanding masih terbuka. |
| MU19 | Pembayaran, stok, backup dan aturan akses tetap lewat layanan asal. Regresi akhir masih terbuka. |
| MU20 | Faktor diskret langsung ke unit dasar. Saldo kemasan tersegel dan berat pecahan di luar cakupan. |

## Matriks pengujian

| ID | Status dan batas bukti |
| --- | --- |
| T01 | PASS terarah. V67→V68 SQLCipher pada tiga perangkat memeriksa contoh kemasan, fakta lama dan integritas. Audit semua jalur restore lama masih terbuka. |
| T02 | PASS terarah. ID, faktor, penonaktifan, nilai nullable, benturan dan snapshot. Siklus lengkap semua preset belum diuji. |
| T03 | NOT RUN untuk matriks kandidat dan edit terpilih M5.11. |
| T04 | PASS Windows untuk stok awal 145 dasar dengan biaya per baris. Cakupan rollback dan modal unknown/gratis campuran masih terbuka. |
| T05 | PASS fixture inti untuk 257 dasar senilai Rp517.500, nilai akhir dan retry. Verifikasi khusus koreksi dan retur pemasok masih terbuka. |
| T06 | PASS Windows untuk 140 versus 145, penyesuaian -5, dan validator snapshot. Tabrakan revisi khusus multisatuan masih terbuka. |
| T07 | PASS layanan untuk barcode dasar dan kemasan. HID/kamera fisik serta jalur fitur global nonaktif masih terbuka. |
| T08 | PASS pencarian alias terarah pada Windows. Penerimaan interaksi cepat, ambiguitas dan aksesibilitas masih terbuka. |
| T09 | Pemeriksaan Quick Search dan harga satuan terarah tersedia. Penerimaan Global/Scoped dengan konfigurasi besar masih terbuka. |
| T10 | PASS fixture inti untuk 39 dasar, Rp101.000 dan baca kembali draf. Penerimaan UI tinjau perubahan faktor masih terbuka. |
| T11 | PASS Windows untuk 24 eceran Rp67.200, dus Rp60.000, gabungan Rp68.400 dan penolakan stacking harga satuan dengan promo transaksi yang lebih mahal. |
| T12 | PASS fixture inti untuk commit dan retry, snapshot jumlah dan total. Kelengkapan penerimaan struk, retur dan pembayaran tetap terbuka. |
| T13 | PASS terarah untuk ekspor CSV berisi barcode satuan dan header V2. Round-trip multisatuan lintas toko serta batas impor serentak masih terbuka. |
| T14 | Loopback TLS menguji barcode satuan, peer lama dan revisi penerimaan. Penerimaan host/klien fisik dan opname remote masih terbuka. |
| T15 | Validator metadata V68 diuji di Windows. Restore Backup Aman dan Sederhana V68 serta bukti lintas perangkat masih terbuka. |
| T16 | NOT RUN untuk A/B UI scan→keranjang, checkout dan stress sekitar 10.000 SKU. Bukti M5.10 menjadi baseline, bukan hasil M5.11. |
| T17 | Kandidat integrasi terverifikasi. Pemeriksaan UI menyeluruh, browser dan rollout Poco masih terbuka. |

## Bukti Android inti

APK debug `com.example.kasir_app.integration` +52, skema 68, SHA-256
`3cb9a6bc265a12c176a6b56a095e8f150e6cc33260df6ca2abf93f5650026fd9`.
Ini checkpoint inti sebelum penerimaan lengkap. Hasil ketiga perangkat sama:
24 dasar pada kemasan lama, penerimaan 257 dasar senilai Rp517.500, saldo
setelah penerimaan 402 dasar, penjualan 39 dasar senilai Rp101.000.

| Perangkat | Fixture SQLCipher | Sidik jari awal paket fixture cocok | ANR tercatat |
| --- | --- | --- | --- |
| Poco F6 | PASS | 1.976 | 0 |
| Realme C11 | PASS | 277 | 0 |
| DV8910 | PASS | 1.793 | 0 |

Runner memasang fixture in-place, memeriksa signer dan UID, kemudian
memulihkan APK fixture awal. Pada Poco, enam berkas paket operasional dan
122 berkas `.skybee` cocok. Paket terlindungi absen dari Realme dan DV8910.
Putaran pertama gagal pada nama namespace kunci sintetis pada Realme dan DV.
Setelah namespace diperbaiki, hasil inti lulus seluruh perangkat. Paket
`.skybee` tetap pada versi terverifikasi M5.10.1 selama pemeriksaan ini.

## Gerbang penutupan

Selesaikan penerimaan lintas alur multisatuan, restore dua mode, Web,
uji perangkat dan ambang kinerja M5.11, lalu verifikasi APK serta startup
dan preservasi data pada pemasangan in-place Poco. Penerimaan perangkat
printer, SAF, biometrik dan akun Drive lama tetap dirujuk dari milestone
asal apabila jalurnya tidak berubah. Belum ada pengecualian penerimaan baru.

## Checkpoint jeda · 18 Desember 2026

Pengguna meminta jeda sekitar 04.00 WIB untuk mematikan PC. Cabang kerja
`codex/m511-multi-unit` tetap OPEN. Tidak ada rollout `.skybee` dan belum
ada integrasi ke `main`. Simpan bukti yang sudah ada, lalu kerjakan hanya
celah yang belum lulus saat sesi dilanjutkan.

APK fixture kedua +52 `05aa5ed1bbd92575d65a8ab10f5789ba4dc4b0c78c64b126c632fbb09ee14881`
PASS di ketiga perangkat, termasuk stok awal 145, penerimaan 257 dasar
Rp517.500, penjualan 39 dasar Rp101.000, retur satuan setelah perubahan
faktor, opname 140, serta restore Aman dan Sederhana. Runner memulihkan
semua APK fixture awal dan cocok dengan seluruh sidik jari awal paket
fixture. Enam berkas operasional dan 122 berkas `.skybee` Poco cocok.
[Bukti terstruktur](evidence/m511/fixture-summary.json).

| Perangkat | V67 dasar | V68 dasar SKU lama | V68 dasar SKU multisatuan | V68 pack |
| --- | --- | --- | --- | --- |
| DV8910 | 119,570 ms | 97,542 ms | 90,355 ms | 99,047 ms |
| Realme C11 | 515,434 ms | 482,939 ms | 566,633 ms | 570,202 ms |
| Poco F6 | 499,196 ms | 498,458 ms | 484,114 ms | 565,392 ms |

Angka p95 berasal dari 20 sampel hangat pemanggilan resolver lalu penambahan
draf pada katalog kecil dalam APK debug yang sama. Jalur V67 memakai
koordinator berskema V67. Angka ini berbeda definisi dan beban dari gerbang UI
M5.10. Uji A/B UI dan katalog sekitar 10.000 SKU tetap terbuka.

Windows menjalankan 40 tes terarah katalog, pencarian, LAN dan multisatuan
sebelum perubahan retur terakhir. Sebelas tes terarah harga dan multisatuan
lulus setelah perubahan retur. APK operasional AOT +52 beridentitas
`com.example.kasir_app`, dengan tiga ABI, signer terverifikasi dan alignment
16 KiB. SHA-256 `0d212f2cb5108095b259669f2e54b16e5eeb4f6956c87d5b8076eede1f60ca7f`.
Artefak itu mendahului perubahan terakhir pada pembulatan persen dan indeks
keluarga nama satuan. Simpan sebagai bukti build checkpoint.

Regresi luas dihentikan saat sekitar 425 lulus, dua skip dan lima kasus
gagal atau timeout. Perbaiki dua regresi yang teridentifikasi sebelum retest:
ketukan jumlah eceran kini menunggu pembacaan unit yang perlu dibundel pada
snapshot keranjang, dan DTO detail menaruh objek unit di peta mentah sehingga
perbandingan metadata tersembunyi gagal. Ulang kasus timeout KDF/otorisasi
secara terarah tanpa beban build paralel. Analyzer awal mencatat delapan
temuan lint, termasuk fallback null pada label ukuran. Build Web dijeda dan
smoke browser belum dijalankan. Jalankan pemeriksaan perubahan terakhir dan
build kandidat baru sebelum meneruskan gerbang perangkat dan rollout.
