# Penyempurnaan akhir M5.16.3 · OPEN

`main` lokal dan remote dimulai dari `99f5c87`. Sumber produksi
`29b3974` menghasilkan +77/V84 dan sudah terpasang di Poco F6.
[Penerimaan awal](M5163_ACCEPTANCE.md) tetap CLOSED. M5.16 tetap OPEN.

| Temuan | Bukti awal dan risiko | Pemeriksaan dan batas pekerjaan |
| --- | --- | --- |
| 9.1 | Generator terbagi, tetapi sebagian keluarga hanya diperiksa berdasarkan prefix dan panggilan dengan ekspresi bersarang bisa terlewat. | Validasi dari enum, daftar dan alasan historis. Uji fixture rusak, metode bertipe ID/EN, ID persyaratan dan preflight. |
| 9.2 | Indikator umum mengumumkan label ke semantik. Halaman impor memisahkan baris aktif dan jumlah sesi, tetapi belum merekonsiliasi hasil halaman. | Label terlihat setelah jeda dan bukti jumlah berdasarkan commit. Uji batal, konflik, rollback, retry dan pergantian konteks. |
| 9.3 | Log replay DV8910 dan Poco ditemukan di runner lokal +77. | Tautkan metadata dan sampel asli; pertahankan putaran gabungan dan statistik yang lebih lambat. |
| 9.4 | Header Kasir terisolasi. Pencarian dan baris masih memerlukan penelusuran dependensi kutipan. | Ukur rebuild dan frame dari baseline, lalu batasi perubahan pada jalur yang terbukti. |
| 9.5 | Baseline historis memakai mount lokalisasi, belum launch normal. Histori Android lebih kecil daripada Windows. | Profil launch, resume, frame, RSS dan laporan SQLCipher dengan fixture yang sama pada tiga perangkat. |

Gerbang penutupan dan satu pemasangan berikutnya menunggu bukti sumber akhir.

## 9.1 · Lokalisasi dan matriks

Audit mengikuti batas token Dart, termasuk argumen konteks bertingkat,
ternary, switch, callback `t` yang dikonfigurasi dan referensi dalam
interpolasi. Kontrak mengambil varian enum, daftar dan peta dari kode,
serta nilai yang ditulis produsen alasan pemeliharaan. Sufiks historis yang
tidak disediakan enum tetap didaftarkan untuk menjaga bukti lama.
Pemeriksaan menolak duplikat dan hilangnya salah satu dari 245 ID R-series.
Baris tindak lanjut pemindai tetap memuat referensi `R06-004`, dengan satu ID
kanonis dalam matriks. ID baru tetap bisa ditambahkan.

## 9.2 · Progres dan fakta tersimpan

Impor menampilkan fase pencadangan, antrean, validasi atau penyimpanan bila
operasi melewati 400 ms. Jumlah yang tersimpan bertambah sesudah `dbTxn`
selesai. Kegagalan yang diketahui mendapat nomor baris dan hitungan sendiri.
Sisa persetujuan yang terkena rollback, konflik atau pembatalan masih
menunggu. Tinjau ulang halaman yang sama untuk menyelaraskan jumlah
berdasarkan bukti penyimpanan, termasuk kelompok dari percobaan sebelumnya.
Jumlah dilewati hanya mencakup kelompok yang masih ditinjau.

Laporan membedakan penyiapan baris dari verifikasi tujuan. Konfirmasi
penulisan memerlukan hasil verifikasi positif dari Android. Layar dapat
menyiapkan laporan baru setelah percobaan dibatalkan. Penerimaan dan opname
menampilkan fase kerja lokal tanpa persentase. Preferensi kurangi animasi
mempertahankan teks sementara indikator animasi disembunyikan.

## 9.3 · Pengulangan autentik +77

Log lokal `receiving-profile-dv` dan `receiving-profile-poco` cocok dengan
APK integrasi `587b7d5a4bb256905395134d5485f7981e0803ad079189425e337dd5fc95ef5f`
dan sumber `29b39745f88a31989530d47627f4c39b1419f058`. Profil memakai 10.001
SKU, satu promo, Global `kopi`, dua pemanasan dan 20 sampel utama. Penerimaan
dijalankan sesudah distribusi checkout. p95 menggunakan nearest rank.

| Perangkat dan putaran | Checkout p95 / maks (ms) | Antrean proses p95 (ms) | Native gate p95 (ms) | Lease p95 (ms) | Umpan balik Global |
| --- | ---: | ---: | ---: | ---: | --- |
| DV8910 +76 | 576,023 / 609,432 | Tidak direkam terpisah | Tidak direkam terpisah | 295,125 | n=20, p95 192,855, maks 194,292 ms |
| DV8910 +77 gabungan | 673,079 / 1.200,019 | 313,917 | 7,584 | 341,916 | n=20, p95 194,211, maks 195,046 ms |
| DV8910 +77 pengulangan | 576,109 / 590,833 | 284,234 | 6,718 | 292,816 | n=20, p95 189,829, maks 192,504 ms |
| Poco F6 +77 gabungan | 294,684 / 311,211 | 92,718 | 3,829 | 197,519 | n=2, maks 172,628 ms |
| Poco F6 +77 pengulangan | 371,586 / 382,652 | 101,071 | 8,545 | 257,042 | n=9, median 164,797, maks 189,318 ms |

Pada DV8910 p95 pengulangan berbeda 0,086 ms dari +76. Hasil gabungan
menyimpan ekor lebih lambat. Pada pengulangan, waktu tunggu proses lebih
besar daripada native gate. Suhu dan aktivitas latar tidak direkam secara
setara, sehingga penyebab ekor dari putaran gabungan belum dapat dipastikan.
Fase p95 dihitung terpisah. Poco hanya memiliki sembilan skeleton yang
betul-betul tampil pada pengulangan. Jumlah itu tidak cukup untuk kesimpulan
p95 yang stabil.

[Pengulangan DV8910](evidence/m5163-final/replay-dv-77.json) ·
[Pengulangan Poco F6](evidence/m5163-final/replay-poco-77.json) ·
[Gabungan DV8910](evidence/m5163/native-dv-profile.json) ·
[Gabungan Poco F6](evidence/m5163/native-poco-profile.json).

## 9.4 · State Kasir dan rebuild

Pada perubahan kuantitas satu item, hook rebuild Flutter di Windows
mencatat jumlah identik untuk +77 dan +78. `AppBar` 0, panel pencarian 2,
keranjang 2, baris 2 dan aksi pembayaran 2. Fokus tetap menggunakan node
yang sama. Langganan keranjang masih diperlukan oleh tampilan harga,
member dan aturan promo. Konsumen pencarian memakai kuantitas di keranjang
untuk stok bebas, akses aksi/scan, mata uang filter dan favorit. Perubahan
selector tidak diambil karena belum ada bukti bahwa mengurangi langganan
itu memperbaiki frame tanpa meninggalkan harga atau stok usang. Form Produk,
Pengaturan Backup dan Grup Produk tetap memakai lifecycle yang ada.

## 9.5 · Definisi profil

Fixture runtime menjalankan `KasirApp` dengan database SQLCipher sintetis
yang telah disiapkan dan satu proses baru per sampel dingin. Tiga sampel
memisahkan frame Flutter pertama, rute Kasir terlihat, dan draf yang siap
dipakai. Jam internal mulai di entrypoint Dart. Android memeriksa mode
launch saat datanya tersedia. Resume memakai activity yang dibawa ke latar
dan dikembalikan dengan PID yang sama. Frame dilaporkan dengan refresh rate
yang dibaca dari display. RSS adalah memori resident proses Dart/Flutter,
termasuk alokasi native, dan tidak dipakai menyimpulkan kebocoran heap.

Fixture laporan memakai 250 barang, 10.000 transaksi dan item penjualan,
10.000 alokasi batch dan mutasi penjualan, 600 pembayaran checkout atau
pelunasan beserta link, dan saldo kasbon. Riwayat serta detail memakai cursor,
dan ringkasan menghitung cakupan periode penuh. Uji memeriksa omzet 120.000,
HPP 90.000.000.000 mikro, piutang 112.800 dan stok 15.000. Sampel CSV awal
pada ketiga perangkat memuat 31.127 baris dan 15.834.178 byte. Snapshot CSV
menahan executor sepanjang pembacaan dan penyusunan output. Overlap
checkout diukur dengan ringkasan, dengan antrean proses dan gate terpisah.

Percobaan awal profil laporan +77 menyelesaikan query, satu CSV dan satu
overlap di masing-masing perangkat. Pemeriksaan fixture keliru mengharuskan
ringkasan menang sebelum checkout. Semua perangkat mengamati hasil utuh
sesudah penjualan masuk. Fixture diperbaiki untuk menerima kedua urutan yang
sah dan tetap mengharuskan jumlah serta omzet persis cocok.

[Sampel awal DV8910](evidence/m5163-final/report-dv-77-first-attempt.json) ·
[Realme C11](evidence/m5163-final/report-realme-77-first-attempt.json) ·
[Poco F6](evidence/m5163-final/report-poco-77-first-attempt.json).
