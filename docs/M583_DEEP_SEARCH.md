# M5.8.3 · Pencarian katalog hibrida

## Kinerja mode profil kandidat penutupan

Realme mengukur 30 sampel per ukuran. Pada 10.000 SKU, Global idle lulus p95 1.813 ms dan seri buka ulang cepat mencapai 2.707 ms. Fence menunjukkan p95 tunggu antrean 980 ms. [Data terukur dan eskalasi](M58_C4_HIGH_HANDOFF.md).

## Rekonsiliasi penerimaan akhir

Kandidat menampilkan umpan balik statis hasil awal dan status Filter tersendiri. Saat facet gagal, daftar produk yang telah dimuat tetap tersedia. Pada Kasir, kueri yang memakai kumpulan kandidat salah ketik terbatas menampilkan petunjuk dan SKU terlacak tanpa stok layak jual menampilkan alasan. [Hasil uji kandidat](M58_FINAL_ACCEPTANCE.md). Pada DV8910 debug, delapan sampel dengan 10.000 SKU menghasilkan p95 Quick 84 ms, Global 1.457 ms, Scoped 73 ms, facet ukuran 39 ms, dan typo 1.600 ms. Global serta typo masih melampaui sasaran pada ukuran itu.

## Kandidat skema 60

Quick Search tetap menampilkan SKU individual. Entri **Lihat semua hasil**
membuka Pencarian Katalog dengan kueri dan filter yang sedang dipakai.
Tombol **Lihat semua varian** membuka kelompok aktif dengan pilihan SKU
yang tersedia. Pencarian kelompok mula-mula memakai kueri awal sebagai
urutan kecocokan. **Pencarian awal** menjadikannya pembatas eksplisit.
Kasir memakai draft keranjang yang sama sebelum, selama, dan setelah
membuka pencarian.

D.3 mengunci nilai awal pada saat pengguna membuka rute. Global membawa
salinan kueri dan filter. Scoped memakai kelompok dan petunjuk peringkat
awal, dengan pilihan filter milik rute. Kasir mempertahankan kueri serta
filter aslinya, lalu memuat halaman Quick Search yang baru saat fokus
kembali. [Checkpoint D.3](M572.md).

Pencocokan manual memakai nama SKU, metadata kelompok dan alias. Facet
kelompok, varian dan ukuran dihitung dengan kueri yang mengecualikan
pilihan pada facet itu sendiri. Beberapa pilihan pada satu facet memakai
OR. Antarfacet memakai AND. Jumlah menunjukkan SKU pada himpunan hasil.
Hasil typo dibatasi anggaran; pencocokan nama, kode dan ukuran canonical
tetap memakai himpunan kecocokan kuat. Ukuran massa dan volume memakai
identitas berbeda. Pilihan aktif dapat dibuang meskipun hasilnya kosong. Picker membatasi
jumlah opsi per halaman, menerima kata pencarian, dan memakai **Muat
lainnya** untuk melanjutkan. Cursor mengikat permintaan, facet, kata
picker, otorisasi, hari toko dan epoch katalog.

Alias kelompok disimpan pada skema 60. Editor mengecek konflik di
transaksi yang sama dengan revisi profil kelompok. Alias kelompok
membantu pencarian manual dan tidak menjadi barcode. Pembelajaran alias
SKU memeriksa ulang jumlah alternatif aktif pada transaksi. Perubahan
nama, status dan alias kelompok menginvalidasi cursor katalog.

## Akses dan perangkat

Gudang lokal membuka detail SKU. Gudang LAN mengembalikan pilihan ke
editor penerimaan. Host memproses agregasi dengan scope yang diminta dan
memeriksa binding perangkat, generasi, revisi, hari toko dan epoch
pemilihan. Respons tetap memakai DTO publik penerimaan. Host lama
tetap memiliki katalog M5.8 awal; tampilan pencarian mendalam mengikuti
negosiasi versi host, tanpa meminta seluruh katalog.

Enter tetap memakai jalur input yang sudah ada pada Kasir utama.
Pencarian mendalam membuka rute melalui tombol eksplisit. Kasir memakai resolver persis saat menerima suffix Enter dan melalui
kamera native Pencarian Katalog. Picker Gudang dapat memilih SKU dengan
kode persis sesuai akses. Klien LAN menunggu negosiasi versi kode persis
dan memeriksa versi balasan. Nama dan alias tetap menjadi kueri manual.
Cashcow pada Poco F6 lulus pembacaan barcode dan QR produk pada Kasir.
Penerimaan optik untuk setiap konteks rute masih terbuka.

## Benchmark Windows

Delapan sampel per kueri dan ukuran pada SQLite FFI. Median memakai
sampel tengah atas dan p95 memakai sampel tertinggi. Angka dalam ms
mengukur waktu layanan hingga DTO tersedia. Corpus M5.8 dipertahankan,
dengan dua SKU Aqua diberi relasi kelompok dan ukuran terstruktur.
Pengujian Windows dan pekerjaan build lain berjalan pada host yang sama.

| SKU | Quick berindeks median / p95 | Global 600 ml median / p95 | Scoped median / p95 | Facet ukuran Scoped median / p95 | Facet kelompok Global median / p95 |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 100 | 8,2 / 9,4 | 42,7 / 44,4 | 10,1 / 11,8 | 4,9 / 8,9 | 20,7 / 21,8 |
| 1.000 | 9,2 / 10,7 | 41,2 / 45,6 | 7,0 / 8,6 | 3,5 / 4,3 | 23,5 / 24,1 |
| 5.000 | 7,8 / 8,3 | 75,3 / 89,2 | 10,0 / 10,5 | 4,0 / 5,6 | 68,7 / 74,5 |
| 10.000 | 7,9 / 9,3 | 163,9 / 178,4 | 10,0 / 11,0 | 4,2 / 5,0 | 107,5 / 111,2 |
| 25.000 | 8,2 / 9,1 | 240,8 / 243,1 | 6,9 / 7,5 | 3,2 / 3,3 | 247,8 / 255,2 |
| 50.000 | 14,1 / 15,2 | 439,2 / 448,4 | 6,6 / 7,6 | 3,7 / 3,9 | 423,9 / 520,9 |

Pada 50.000 SKU, M5.8 sebelumnya mencatat p95 Quick 13,0 ms. Kondisi
beban host berbeda antarputaran. RSS proses runner pada akhir putaran
terkini sekitar 280 MiB. Waktu antarmuka, antre checkout/restock, uji
tekanan memori dan puncak RSS belum termasuk.

## Benchmark Android SQLCipher

Delapan sampel per ukuran, build debug, corpus yang sama. Angka dalam
ms. Realme C11 menyelesaikan 100, 1.000, 5.000 dan 10.000 SKU. Poco F6
menghasilkan sampel hingga 25.000 SKU sebelum satu kasus kumulatif
mencapai timeout 12 menit. Putaran terpisah memuat corpus yang sama
dari awal langsung ke ukuran 50.000. APK dan sidik jari fixture pulih
pada kedua perangkat. Observasi suhu Realme merupakan konteks pengujian.

| Perangkat dan SKU | Quick berindeks median / p95 | Global median / p95 | Scoped median / p95 | Facet ukuran median / p95 | Facet kelompok median / p95 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Realme C11 · 100 | 233 / 234 | 684 / 713 | 267 / 267 | 117 / 133 | 367 / 367 |
| Realme C11 · 1.000 | 233 / 234 | 800 / 816 | 266 / 267 | 117 / 117 | 483 / 484 |
| Realme C11 · 5.000 | 233 / 250 | 1.333 / 1.349 | 267 / 267 | 117 / 117 | 1.033 / 1.049 |
| Realme C11 · 10.000 | 233 / 283 | 2.516 / 2.532 | 266 / 267 | 117 / 117 | 2.115 / 2.116 |
| Poco F6 · 100 | 235 / 250 | 501 / 598 | 267 / 283 | 185 / 216 | 283 / 334 |
| Poco F6 · 1.000 | 234 / 236 | 465 / 517 | 266 / 268 | 166 / 183 | 284 / 468 |
| Poco F6 · 5.000 | 233 / 252 | 764 / 867 | 267 / 281 | 166 / 183 | 416 / 482 |
| Poco F6 · 10.000 | 249 / 282 | 850 / 1.812 | 267 / 280 | 182 / 184 | 816 / 948 |
| Poco F6 · 25.000 | 266 / 268 | 1.732 / 2.378 | 266 / 283 | 183 / 184 | 1.797 / 2.445 |
| Poco F6 · 50.000, putaran tersendiri | 449 / 463 | 3.641 / 5.007 | 268 / 283 | 183 / 216 | 2.845 / 3.210 |

Pada 10.000 SKU, Global pada Realme melampaui sasaran awal 300–500 ms.
Quick berindeks dan Global mengukur waktu layanan harness. Angka ini
tidak mengukur kecepatan penambahan barcode, jank atau build rilis.
RSS proses pada sampel 10.000 Realme sekitar 142 MiB. Sampel 25.000 Poco
sekitar 508 MiB dan 497 MiB pada putaran terpisah 50.000.
Pengukuran 50.000 menyertakan pembatas ukuran selama shortlist.
Quick berindeks memuat halaman awal. Penghitungan facet kelompok
dan Global masih melampaui target pada katalog besar.


## Pemeriksaan dan sisa gate

- **PASS** · Windows memeriksa Global dengan ukuran wajib, Scoped dengan
  alternatif, cursor lintas kueri ditolak, ukuran canonical, OR dan AND
  facet, alias kelompok, konflik alias, revisi, dan keranjang yang belum
  ditulis. Loopback TLS memeriksa negosiasi, count facet host, pembatas
  400 g, DTO produk publik, dan penolakan setelah revoke.
- **PASS** · Pratinjau Web +28 menjalankan penjualan sintetis Chrome
  melalui Global, keranjang asli, Uang pas dan struk dalam 7.180 ms
  sejak pengisian identitas. Skrip awal berhenti sebelum konteks
  pembayaran siap. Uji ulang menunggu kontrol pembayaran aktual.
- **PASS** · Windows memeriksa 27 facet dalam dua halaman, cursor salah
  scope, serta barcode bernol awal di TLS loopback. Tes widget ID/EN pada
  320 px dan 2× menjadi hijau setelah panel saran kosong dapat digulir.
  Windows dan Realme lulus dua scan baru berkode sama, suffix ganda
  serta penolakan nama mirip sebagai scan persis.
- **FAIL** · Kasus benchmark kumulatif Poco mencapai timeout 12 menit
  sebelum sampel 50.000 SKU. Sampel lengkap hingga 25.000 dicatat di atas.
  Putaran khusus 50.000 SKU kemudian lulus dalam 8 menit 37 detik.
- **PASS** · Poco F6 lulus satu kasus mesin C3 terisolasi. Hash database
  biasa dan 76 hash SkyBee cocok. APK fixture awal dan 1.657 hash lama
  cocok setelah pengujian. Realme C11 lulus kasus yang sama serta
  mengembalikan APK awal dan 648 hash fixture. Paket biasa dan SkyBee
  tidak terpasang pada Realme selama pemeriksaan.
- **PASS** · Router fisik dengan Poco F6 sebagai host dan Realme C11
  sebagai klien memeriksa Global 400 g, alternatif 800 g, dua hitungan
  ukuran, DTO publik dan kode persis. Quick 303 ms dan Global 675 ms
  pada satu sampel. APK fixture dan 1.750/653 hash terlindungi cocok.
- **PASS** · Wi-Fi Direct memakai Realme C11 sebagai pemilik grup dan
  Poco F6 sebagai klien. Global, dua alternatif Scoped, dua facet
  dan kode persis lulus sebelum dan setelah pembentukan ulang grup.
  Waktu Global 1.359 dan 1.523 ms untuk dua sampel. Host melakukan satu
  commit penerimaan, menutup respons untuk uji gangguan, lalu menjual
  secara lokal ketika grup diputus. Setelah reconnect, satu pemeriksaan
  status menyelesaikan draft penerimaan. Satu POST tercatat, stok
  5+2−1=6 dan ledger cocok. APK dan 1.761/658 hash cocok setelah uji.
  Router tetap menyala. Uji lanjutan pada kandidat `1cab943` membuktikan kedua HP tetap tanpa asosiasi jaringan router saat grup dibentuk, Deep dijalankan dan penerimaan diulang setelah reconnect.  PC tetap daring. Bukti dan audit fixture dicatat pada [ledger penerimaan](M58_FINAL_ACCEPTANCE.md).
- **PASS** · Cashcow di Poco F6 membaca dua scan EAN-13 yang sama dan
  satu QR identitas SKU. Keranjang terisolasi mencatat 2 dan 1 unit.
  Pada putaran awal, scanner mengirim UPC-A tanpa nol awal untuk label
  EAN-13. Pencocokan persis menolak kode tersebut. Label ulang memakai
  awalan selain nol.
- **BLOCKED** · Transport Flutter VM DV8910 berhenti pada C2 walau ADB
  terotorisasi. Dua putaran LAN di DV8910 mencapai aplikasi fixture
  tetapi gagal saat koneksi pairing. Bukti router Poco–Realme terpisah.
- **PASS** · Windows memeriksa satu checkout dan penerimaan saat dua
  pembacaan pencarian berjalan, termasuk ID SKU, HPP, harga historis,
  stok akhir, nilai stok dan FK.
- **NOT RUN** · Uji C3 dengan router dimatikan, pemasangan SkyBee
  dan promosi Web standar. Soak satu sif tetap dijeda.

Soak penuh M5.5 tetap dijeda. Laporan ini mengikuti kandidat pengembangan
dan publikasi akhir membutuhkan gate integrasi yang terpisah.

Pada pengulangan terpisah 10.000 SKU, Realme C11 mencatat p95 300 ms
untuk Quick berindeks, 3.531 ms untuk Global, 267 ms untuk Scoped, 200 ms
untuk facet ukuran, dan 2.249 ms untuk facet kelompok Global. Pengujian
selesai dan 662 sidik jari fixture serta APK awal cocok. Pada satu sampel
konkurensi SQLCipher terpisah, Scoped, facet, penerimaan, dan checkout
selesai pada 267, 450, 949 dan 2.048 ms. Asersi ID SKU, HPP, nilai dan
jumlah stok, serta FK lulus. Latensi Global tetap perlu ditangani.

Kandidat `1d0fcf8` memakai batas pemisah langsung untuk ukuran yang
tertulis di nama SKU lama. Perbandingan SQLite meliputi 7.098 kombinasi
pemisah. Uji Global mempertahankan kecocokan `0,6-l` dan menolak `600.ml`.
Uji terarah Windows lulus 17 kasus dengan satu benchmark opt-in dilewati.
Pada Realme C11 dengan korpus 10.000 SKU dan delapan sampel, p95 Global
1.928 ms dari pembanding 3.531 ms. P95 Quick berindeks 283 ms, Scoped
267 ms, serta facet kelompok Global 2.232 ms. APK lama dan 663 sidik
jari fixture cocok. Sasaran awal Global dan latensi facet tetap terbuka.

Pada pengulangan Poco F6 dengan 50.000 SKU dan delapan sampel, p95 Global
2.233 ms dari 5.007 ms. P95 Quick berindeks 465 ms dari 463 ms, Scoped
282 ms, facet ukuran 215 ms, dan facet kelompok Global 2.160 ms.
Benchmark selesai dalam 6 menit 28 detik. APK asal, 1.680 sidik jari
fixture, 81 sidik jari SkyBee, dan database biasa cocok setelah uji.
DV8910 juga lulus fixture mandiri untuk pencarian `minyak 600 ml` dari
nama lama `Minyak Demo (0,6-l)`. Batas sasaran Global tetap tercatat.
