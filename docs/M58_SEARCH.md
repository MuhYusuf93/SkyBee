# M5.8 · Pencarian barang adaptif

## Keputusan arsitektur

Audit berangkat dari commit `7f1b0e3` dan kode yang terpasang pada cabang
kerja. Pencarian Kasir lama memakai indeks istilah, antrean pembaruan, dan
cache penjualan. Pemanggilan pencarian lama dapat menghabiskan seluruh
antrean indeks dalam satu transaksi. Gudang lokal dan LAN memiliki cursor,
filter dan otorisasi sendiri. Gudang LAN hanya menyediakan pengurutan
katalog berdasarkan nama. Favorit dan pengurutan popularitas Gudang
memerlukan cache penjualan yang sama.

Aturan pencocokan bersama ada di `AdaptiveProductQuery`. Jalur awal Kasir
memakai indeks nama, alias, barcode, SKU dan ID yang sudah ada. Nama, alias
dan kategori dibaca dari katalog resmi untuk hasil lanjutan. Karena itu
perubahan katalog langsung dapat dicari meskipun antrean indeks lama belum
diproses. Sistem memakai kandidat terbatas untuk verifikasi satu edit atau
transposisi. Filter berlaku saat kandidat dipilih. Pencocokan kuat
tetap meliputi seluruh cakupan filter. Cursor mengikat query, filter,
pengurutan, revisi, generasi basis data, tanggal toko, dan batas typo yang
dipakai pada awal sesi.

Saran Kasir menampilkan hasil pertama dari indeks jika transaksi dapat
memakai produknya. Hasil lanjutan mempertahankan posisi kandidat yang masih
berlaku. Pembacaan memakai satu operasi koordinator per tahap. Pencarian
manual tidak menyegarkan cache popularitas. Nama tidak diubah pada katalog.
Nilai satuan memakai integer, dan metadata ukuran terstruktur menjadi
acuan apabila tersedia. Singkatan pendek dapat menghasilkan beberapa
kandidat. Perluasan typo dibatasi untuk tiga token yang dapat dianalisis
secara konservatif.

Saran Gudang lokal mengikuti filter stok, arsip, kategori, rak, supplier,
ukuran, dan harga. Enter mengirim pencarian ke katalog dan memakai Sort By
yang sedang dipilih. Gudang LAN memakai saran relevansi dan daftar nama
berhalaman. Negosiasi versi mengikat cursor dengan mode yang dipakai host.
Klien lama tetap dapat menggunakan jalur katalog awalan yang sudah ada.
Klien baru menampilkan aksi Cari ketika saran tidak tersedia. Host hanya
menjalankan satu permintaan saran pada saat yang sama. Transport LAN router
dan Wi-Fi Direct tetap memakai lapisan TLS dan otorisasi yang sama.

Setiap layar memiliki jadwal yang menjalankan satu permintaan dan menyimpan
satu permintaan terbaru. Profil berubah dari pengukuran operasi nyata dan
sinyal tekanan memori. Profil memengaruhi jeda dan anggaran koreksi. Sampel,
durasi agregat, dan pembatalan disimpan dalam memori tanpa teks query.
Skeleton bersifat statis, muncul setelah jeda, dan berhenti saat hasil
tersedia atau fokus hilang. Overlay ada di luar aliran tata letak utama.

## Integritas, akses, dan pembelajaran

Scanner kamera dan input kode memakai resolver persis. Filter manual
berlaku pada saran, sedangkan scanner melewati filter melalui jalur resmi.
Saran bertindak hanya setelah dipilih dan menggunakan layanan keranjang.
Stok, kedaluwarsa, reservasi, izin, harga dan hak akses diuji oleh layanan
yang sudah berwenang. Saran Gudang membuka detail atau editor penerimaan
yang berlaku untuk konteksnya.

Dua observasi typo yang berhasil dapat membentuk pola. Setelah itu dibutuhkan
dua pemilihan berhasil atas saran khusus, masing-masing dari interaksi
berbeda dan dipisahkan minimal dua detik. Bukti dibatasi pada 64 query dalam
memori dan kedaluwarsa setelah delapan jam atau ketika generasi basis data
berubah. Operasi ulang atau pemilihan gagal tidak menambah bukti penerimaan.
Sebelum penyimpanan, operasi memeriksa akses Kasir, identitas dan status
barang, kecocokan typo, serta konflik dengan nama, kode, dan alias.
Penyimpanan hanya menambah satu baris `product_aliases`. Alias tampil pada
editor produk untuk pengguna yang berwenang. Penghapusan alias tidak
menghidupkan kembali bukti yang sudah digunakan.

Skema tetap 57. Indeks yang sudah ada, SQLCipher, validasi arsip, master
barang, dan fakta transaksi tetap memakai kontrak sebelumnya. Data sintetis
terisolasi dipakai untuk seluruh pengujian transaksi dan pembelajaran.

## Benchmark Windows

SQLite FFI, Dart 3.12.2, build pengujian. Delapan sampel per pasangan
ukuran dan query. Median yang dicatat memakai sampel tengah atas dan p95
memakai sampel tertinggi. Waktu dalam milidetik mengukur pemanggilan layanan
hingga DTO tersedia. Waktu ini tidak meliputi debounce atau frame tampilan.

| Produk | Awal berindeks `aqua` median / p95 | Hasil lanjutan `aqua` median / p95 | Typo `aqau` median / p95 |
| ---: | ---: | ---: | ---: |
| 100 | 3,8 / 4,1 | 5,5 / 5,9 | 14,3 / 15,7 |
| 1.000 | 3,2 / 4,0 | 9,4 / 10,3 | 16,7 / 18,7 |
| 5.000 | 6,2 / 7,0 | 29,2 / 31,6 | 48,0 / 53,5 |
| 10.000 | 7,2 / 9,1 | 62,9 / 64,6 | 93,1 / 113,2 |
| 25.000 | 10,0 / 14,0 | 120,0 / 134,7 | 197,2 / 280,5 |
| 50.000 | 10,2 / 13,0 | 298,0 / 336,9 | 419,9 / 476,0 |

Baseline sebelum perubahan pada 1.000 produk dan 2.000 penjualan menunjukkan
42,0 ms untuk pemanggilan pertama dengan pengisian indeks/cache serta 3,8 ms
median untuk halaman pertama hangat. Jalur relevansi lama pada fixture
50.000 produk mencatat 12,9 ms median hangat untuk `aqua` dan 16,0 detik untuk
pengisian indeks pada ukuran tersebut. Kandidat M5.8 awal sebelum pembatasan
typo mencatat p95 2,44 detik pada `aqau` dalam fixture yang sama. Angka
akhir di atas menggambarkan biaya fitur yang lebih luas dan masih menunjukkan
kenaikan waktu pada hasil lanjutan. Beban host selama kedua pengukuran
berbeda. RSS proses pada akhir tahap 50.000 sekitar 265 MiB, termasuk
runner Flutter. Pengukuran ini belum mencakup puncak memori, frame jank, ANR,
waktu antre checkout/restock, atau build profile/release di perangkat.

Korpus sintetis memeriksa peringkat pertama pada 21 varian query, termasuk
nama terbalik, singkatan, nol awal, variasi ukuran, dan typo. Kasus tambahan
memeriksa kode gagal, filter ketat, arsip, kursor, dan alias. Hasil ini
belum memberi perkiraan recall untuk seluruh katalog nyata.

## Benchmark Realme C11

Realme C11 RMX3231 memakai Android 11 API 30 dan ARM32. Perangkat
melaporkan `ro.config.low_ram=true`. Benchmark memakai fixture SQLCipher
debug dan delapan sampel per query dan ukuran, dengan definisi median dan
p95 yang sama seperti pengukuran Windows. Nilai dalam milidetik mengukur
pemanggilan layanan melalui runner Android.

| Produk | Awal berindeks `aqua` median / p95 | Hasil lanjutan `aqua` median / p95 | Typo `aqau` median / p95 |
| ---: | ---: | ---: | ---: |
| 100 | 199,9 / 200,1 | 233,0 / 234,0 | 416,3 / 416,6 |
| 1.000 | 200,1 / 200,3 | 333,4 / 349,9 | 533,0 / 533,6 |
| 5.000 | 200,0 / 216,2 | 816,2 / 816,4 | 1.049,5 / 1.082,4 |
| 10.000 | 199,9 / 249,8 | 1.615,7 / 1.634,3 | 2.099,2 / 2.112,6 |

Pada 10.000 produk, tahap awal berindeks masih sekitar 200 ms median.
Tahap hasil lanjutan lebih mahal, termasuk pencarian kode melalui jalur
manual lengkap dengan p95 2.449 ms. RSS proses fixture sekitar 379 MiB
pada akhir ukuran tersebut, termasuk runner. Pengukuran ini mencakup overhead
fixture debug. Waktu input hingga tampil, memori puncak, dan performa rilis
di perangkat masih perlu diukur. Log lokal ada di `build/m58/realme-native.log`.

## LAN fisik

Fixture terisolasi memasangkan Poco F6 sebagai host dan DV8910 sebagai
klien melalui router. Host memakai listener standar dan koneksi TLS
terikat fingerprint. Klien memeriksa saran untuk `aqau 0,6 l`, hasil
Enter `600 aqua`, serta filter harga yang mengecualikan barang tersebut.
DTO menampilkan stok bebas 5 dan hasil tidak membawa HPP. Satu permintaan
saran ini memerlukan 217 ms pada interval tersebut.

Jalankan fixture dengan nomor basis data baru pada setiap percobaan.
Percobaan sebelumnya dihentikan oleh prasyarat ADB yang terlalu ketat
terhadap respons startup DV8910, dan satu percobaan memakai kembali nomor
fixture. Kedua paket fixture sebelumnya dipulihkan sebelum uji ulang.
Wi-Fi Direct memakai jalur katalog yang sama, tetapi pasangan fisik
Wi-Fi Direct belum diuji pada M5.8.

## Verifikasi dan pemasangan

| Pemeriksaan | Bukti |
| --- | --- |
| Windows | Regresi terarah mencatat 49 lulus dan satu benchmark terpisah. Audit akhir enam kasus lulus, termasuk pengujian ulang otorisasi TLS. |
| Seluruh repo | Runner macet saat teardown setelah melaporkan 75 lulus, satu dilewati, dan delapan gagal. Kegagalan checkout, tampilan Kasir, paket grosir, serta fixture pemindaian yang muncul pada interval itu juga muncul pada baseline `7f1b0e3`. Suite lengkap masih perlu diselesaikan. |
| DV8910 dan Poco F6 | Masing-masing lulus enam kasus pada putaran pertama dan empat pada pemeriksaan akhir. Paket fixture sebelumnya dipulihkan dan sidik jari yang dilindungi cocok. |
| Realme C11 | Sembilan kasus SQLCipher debug lulus, termasuk pencarian berulang, tampilan ID/EN dan respons profil terhadap tekanan yang disimulasikan. Cakupan LAN memakai TLS loopback. APK fixture 0.5.6+18 dipulihkan dan 612 sidik jari berkas cocok. Paket operasional dan `.skybee` absen sebelum dan sesudah pengujian. |
| Flutter Web | Server loopback menyajikan 0.5.8+23 dari `build/web`. Chrome membuka kembali fixture demo dari 0.5.6+18 pada asal yang sama tanpa mengunduh ulang. Ketikan `bras demo` menampilkan saran Beras Demo dan pemilihan saran mengaktifkan Bayar. Ruang Web biasa tetap membuka Penyiapan toko pada profil uji yang sama. Runner widget Chrome pada putaran awal terhenti saat memuat pengujian. |
| APK operasional | APK release 0.5.8+23 untuk ARM32 dan ARM64 lulus pemeriksaan paket `com.example.kasir_app`, tanda tangan dan alignment 16 KiB. Penandatangan kandidat memakai keystore pengembangan. |
| Pemasangan Poco F6 | `com.example.kasir_app.skybee` 0.5.8+23 dipasang in-place setelah APK dan sertifikat cocok. Kasir terbuka. UID, 77 berkas privat sebelum startup dan tujuh berkas paket operasional cocok. Skema tetap 57. |

## Panduan pengujian manual

1. Di Kasir, ketik sebagian nama dan periksa saran muncul tanpa Enter. Pastikan
   posisi keranjang serta tombol Bayar tetap. Ketuk saran dan cocokkan satu
   penambahan pada keranjang. Ulangi dengan filter aktif, kemudian pindai kode
   barang yang berada di luar filter. Gunakan fixture untuk perubahan stok.
2. Di Gudang, ketik nama terbalik dan bandingkan urutan saran dengan urutan
   katalog setelah Enter. Ulangi dengan pengurutan stok terendah, barang
   arsip, dan rentang ukuran atau harga. Ketuk saran untuk membuka detail.
3. Pada Gudang LAN, jalankan host dan klien di jaringan yang sama. Uji saran
   dan Enter, lalu pindah fokus saat pencarian berjalan. Putuskan jaringan
   saat aman untuk fixture dan gunakan Cari sesudah tersambung kembali.
4. Untuk pembelajaran, pakai nama sintetis dan typo yang tidak bertentangan
   dengan kode atau alias. Ulangi dua pemilihan biasa dan dua pemilihan atas
   saran khusus. Periksa satu alias dari editor Pemilik. Ulangi dengan
   satu add gagal dan uji penghapusan melalui editor.

Log dan APK lokal berada di `build/m58/`. Bukti per perangkat dan status
pemasangan dicatat di [STATUS.md](STATUS.md).
