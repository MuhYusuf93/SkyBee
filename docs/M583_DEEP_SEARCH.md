# M5.8.3 · Pencarian katalog hibrida

## Kandidat skema 60

Quick Search tetap menampilkan SKU individual. Entri **Lihat semua hasil**
membuka Pencarian Katalog dengan kueri dan filter yang sedang dipakai.
Tombol **Lihat semua varian** membuka kelompok aktif dengan pilihan SKU
yang tersedia. Pencarian kelompok mula-mula memakai kueri awal sebagai
urutan kecocokan. **Pencarian awal** menjadikannya pembatas eksplisit.
Kasir memakai draft keranjang yang sama sebelum, selama, dan setelah
membuka pencarian.

Pencocokan manual memakai nama SKU, metadata kelompok dan alias. Facet
kelompok, varian dan ukuran dihitung dengan kueri yang mengecualikan
pilihan pada facet itu sendiri. Beberapa pilihan pada satu facet memakai
OR. Antarfacet memakai AND. Jumlah menunjukkan SKU pada himpunan hasil.
Hasil typo dibatasi anggaran; pencocokan nama, kode dan ukuran canonical
tetap memakai himpunan kecocokan kuat. Ukuran massa dan volume memakai
identitas berbeda. Pilihan aktif dapat dibuang meskipun hasilnya kosong.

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
Pencarian mendalam membuka rute melalui tombol eksplisit. Form Kasir
mencoba resolver persis saat menerima suffix Enter. Bukti optik Cashcow,
kompatibilitas fokus pada seluruh rute dan pengujian dua perangkat
masih diperlukan.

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
tekanan memori, puncak RSS, dan pengukuran native belum termasuk.


## Pemeriksaan dan sisa gate

- **PASS** · Windows memeriksa Global dengan ukuran wajib, Scoped dengan
  alternatif, cursor lintas kueri ditolak, ukuran canonical, OR dan AND
  facet, alias kelompok, konflik alias, revisi, dan keranjang yang belum
  ditulis. Loopback TLS memeriksa negosiasi, count facet host, pembatas
  400 g, DTO produk publik, dan penolakan setelah revoke.
- **PASS** · Build Flutter Web +28 tersedia di direktori pratinjau. Chrome
  membuka Global dan menambahkan satu SKU pada draft asli.
- **FAIL** · Skrip Chrome awal berhenti pada kontrol pembayaran.
  Pemeriksaan ulang menemukan kontrol Kas muncul setelah konteks dimuat.
  Skrip memakai pemilih Uang pas yang ditampilkan aplikasi.
- **PASS** · Poco F6 lulus satu kasus mesin C3 terisolasi. Hash database
  biasa dan 76 hash SkyBee cocok. APK fixture awal dan 1.657 hash lama
  cocok setelah pengujian. Realme C11 lulus kasus yang sama serta
  mengembalikan APK awal dan 648 hash fixture. Paket biasa dan SkyBee
  tidak terpasang pada Realme selama pemeriksaan.
- **BLOCKED** · Pengujian C2 lanjutan di DV8910 berhenti pada transport
  Flutter VM meskipun ADB terotorisasi. Bukti hasil C3 dicatat terpisah.
- **NOT RUN** · Uji optik Cashcow, router N301 dan Wi-Fi Direct fisik C3,
  pengukuran akhir C4, pemasangan SkyBee dan promosi Web standar.

Soak penuh M5.5 tetap dijeda. Laporan ini mengikuti kandidat pengembangan
dan publikasi akhir membutuhkan gate integrasi yang terpisah.
