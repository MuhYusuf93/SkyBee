# Penyempurnaan akhir M5.16.3 · CLOSED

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

Kandidat `0.5.16+78 / V84` bersumber dari `03ff3d1`. Gerbang implementasi
dan penerimaan pada ketiga perangkat selesai. Penutupan tercatat pada
`c385e10`, diikuti satu pemasangan mandiri terverifikasi. M5.16.1 dan
M5.16.2 tetap CLOSED. M5.16.4 belum dimulai.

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

Pengukuran frame terarah mencakup input kode dan Enter, gulir dan penambahan
barang dengan perubahan harga grosir, perluasan fokus, tinjauan harga dan
pembayaran yang menunggu database. DV8910 mencatat p95 penambahan dan reprice
180,374 → 181,820 ms. Realme C11 mencatat 234,679 → 251,660 ms dengan p50
hampir sama, 232,756 → 232,658 ms. Poco F6 mencatat 118,372 → 98,250 ms dalam
satu pasangan putaran. Kedua versi menjaga kontrol Filter dan Scan Kamera, hasil harga
grosir 176.000 setelah ditinjau, serta satu checkout tunai dengan harga dasar
11.000. Sampel tidak menetapkan peningkatan dari perubahan kode Kasir.
[DV8910 +77](evidence/m5163-final/cashier-frames-dv-77.json) ·
[DV8910 +78](evidence/m5163-final/cashier-frames-dv-78.json) ·
[Realme C11 +77](evidence/m5163-final/cashier-frames-realme-77.json) ·
[Realme C11 +78](evidence/m5163-final/cashier-frames-realme-78.json) ·
[Poco F6 +77](evidence/m5163-final/cashier-frames-poco-77.json) ·
[Poco F6 +78](evidence/m5163-final/cashier-frames-poco-78.json).

## 9.5 · Definisi profil

Fixture runtime menjalankan `KasirApp` dengan database SQLCipher sintetis
yang telah disiapkan dan satu proses baru per sampel dingin. Tiga sampel
memisahkan frame Flutter pertama, rute Kasir terlihat, dan draf yang siap
dipakai. Jam internal mulai di entrypoint Dart. Android memeriksa mode
launch saat datanya tersedia. Resume memakai activity yang dibawa ke latar
dan dikembalikan dengan PID yang sama. Frame dilaporkan dengan refresh rate
yang dibaca dari display. RSS adalah memori resident proses Dart/Flutter,
termasuk alokasi native, dan tidak dipakai menyimpulkan kebocoran heap.

DV8910 melaporkan model AX810 dan device DV8947-KIX, Android 11/ARM32.
Realme C11 melaporkan model dan device RMX3231, Android 11/ARM32.
Poco F6 melaporkan model 24069PC21G dan device peridot, Android 16/ARM64.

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

### Hasil profil +78 dan pembanding +77

APK integrasi profil +78 memakai SHA-256
`12da14faf446e7d3224a2e97aaf6aa3de0acb39b905576796e1440ee831d9377`.
APK runtime +77 memakai `cee91d4fb97bf91d437b9f32a11e37d0bae75d57ec74af9979e79ccb5a8b41b6`.
Keduanya memakai SQLCipher V84. Startup memakai tiga sampel dingin per
versi. Resume memakai satu observasi. Runtime menghitung fase raster dan
build melebihi anggaran per frame secara terpisah.

| Perangkat | Siap Kasir dingin p50 dan maks +77 → +78 (ms) | Resume siap +77 → +78 (ms) | Build / raster melewati anggaran +77 → +78 | RSS awal → akhir +77 / +78 (MiB) |
| --- | --- | --- | --- | --- |
| DV8910 / AX810 / DV8947-KIX Android 11 | 1.848 / 1.869 → 1.861 / 1.893 | 16,6 → 17,5 | 2 / 1 dari 235 → 2 / 1 dari 231 pada 50 Hz | 234 → 245 / 233 → 243 |
| Realme C11 | 2.333 / 2.334 → 2.419 / 2.562 | 15,7 → 38,4 | 23 / 10 dari 286 → 17 / 7 dari 285 pada 60 Hz | 113 → 139 / 112 → 135 |
| Poco F6 | 557 / 601 → 655 / 682 | 15,8 → 8,1 | 0 / 0 dari 254 → 0 / 1 dari 249 pada 60 Hz | 303 → 328 / 307 → 334 |

Poco F6 pernah mencatat p50 dingin 644 ms pada pengukuran awal +77.
Frame Flutter pertama p50 tetap sekitar 81 ms pada pengukuran matched.
Variasi ada di fase membuka rute dan memuat draf, dengan jumlah sampel
terbatas. Tidak ada ambang baru untuk cold start. Logcat Realme menyimpan
79 dari 286 timing individual +77 dan 86 dari 285 timing +78. Hitungan
build/raster agregat di atas berasal dari seluruh frame yang diamati engine.
Puncak RSS per proses dan rangkaian lima siklus tersimpan bersama sampel
mentah. [DV8910 +77](evidence/m5163-final/runtime-dv-77.json) ·
[Realme C11 +77](evidence/m5163-final/runtime-realme-77.json) ·
[Poco F6 +77](evidence/m5163-final/runtime-poco-77.json) ·
[Poco F6 awal](evidence/m5163-final/runtime-poco-77-preliminary.json).

| Perangkat +78 | Barcode p95 (ms) | Quick p95 | Scoped p95 | Checkout p95 / maks | Penerimaan p95 | Umpan balik Global |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| DV8910 | 354,139 | 342,095 | 322,852 | 583,541 / 587,286 | 479,087 | n=20, p95 190,911, maks 194,197 ms |
| Realme C11 | 481,922 | 458,909 | 429,895 | 803,859 / 807,165 | 835,646 | Gabungan n=20, p95 204,858, maks 206,369 ms. Pengulangan n=20, p95 197,176, maks 198,423 ms. |
| Poco F6 | 167,353 | 133,602 | 118,038 | 355,030 / 359,879 | 281,232 | n=5, maks 192,495 ms. Kecukupan p95 terbatas. |

DV8910 +78 kembali di rentang pengulangan +77. Sampel lebih lambat dari
putaran gabungan +77 tetap tersimpan. Pengujian Realme yang melewati batas
menjalankan pencarian sesudah beban laporan. Pengulangan memakai fixture
pencarian terpisah dengan dua pemanasan, katalog yang sama dan tanpa
mengubah timer skeleton. Pengulangan tidak mereproduksi pelanggaran.
[Profil DV8910](evidence/m5163-final/profile-dv-78.json) ·
[Profil Realme C11](evidence/m5163-final/profile-realme-78.json) ·
[Pengulangan Realme C11](evidence/m5163-final/search-replay-realme-78.json) ·
[Profil Poco F6](evidence/m5163-final/profile-poco-78.json).

| Perangkat +78 | CSV 10.000 penjualan, dua sampel (detik) | Checkout bersama agregasi (ms) | Tunggu proses / gate pada checkout bersama agregasi (ms) |
| --- | --- | --- | --- |
| DV8910 | 31,49 dan 31,70 | 311 dan 319 | 11 / 2 dan 9 / 2 |
| Realme C11 | 42,29 dan 48,37 | 485 dan 435 | 17 / 3 dan 13 / 2 |
| Poco F6 | 17,95 dan 17,56 | 222 dan 151 | 12 / 2 dan 8 / 1 |

Gate native menyumbang sebagian kecil pada overlap. Agregasi ikut menunggu
lease checkout dan melanjutkan setelahnya. Untuk CSV, hampir seluruh durasi
berada dalam lease snapshot. Pembagian pekerjaan CSV menjadi lease berbeda
akan memerlukan solusi snapshot yang ekuivalen, sehingga koordinator,
urutan transaksi dan pembacaan snapshot dipertahankan. Paket Android tidak
menambah beban 50.000 penjualan karena 10.000 sudah mengungkap lease panjang
dan histori Windows 100.000/250.000 telah tersedia. Fixture lintas modul
terdahulu tetap menutup fakta pembalikan/retur dan penautan yang tidak
diulang pada skala ini.

## Verifikasi regresi dan artefak

Windows memeriksa 3.473 pesan ID/EN, seluruh 27 metode bertipe dan 245 ID
R-series. Uji gate mencakup 18 fixture positif dan negatif. Analisis Flutter,
uji layout, stok, file tujuan dan verifikasi keadaan sesudah pembatalan
selesai pada cakupan yang direkam. Putaran fokus finansial dan checkout
M5.16.1/M5.16.2 lulus 17 kasus, termasuk migrasi V83→V84, konservasi retur,
tender yang sama saat retry dan penolakan hasil dari database yang diganti.
Chromium terisolasi memproses sumber
5.000 baris dengan duplikat lintas halaman, penyimpanan satu baris sebelum
berhenti, 98 baris tersisa sesudah tinjau ulang dan ekspor 127 baris.
[Windows](evidence/m5163-final/windows.json) ·
[Chromium](evidence/m5163-final/chromium-staging.json).

APK biasa dan mandiri +78/V84 dibangun dari `03ff3d1`. Tiga ABI, identitas
paket, sertifikat dan penjajaran 16 KiB terverifikasi. Poco F6 lulus debug
dan profil. Pengujian fixture mencocokkan isi 160 berkas SkyBee mandiri dan
enam berkas paket biasa, serta identitas kedua paket. Pada Realme C11 dan
DV8910 runner tidak menemukan paket yang dilindungi selain fixture.
[APK biasa](evidence/m5163-final/ordinary-apk.json) ·
[APK mandiri](evidence/m5163-final/standalone-apk.json) ·
[Poco F6 debug](evidence/m5163-final/debug-poco-78.json).

Percobaan debug Realme selesai dengan 25 lulus dan satu assertion semantik
fixture saat ukuran layar dipaksa. DV8910 sempat kehilangan respons
`pidof` saat kampanye debug. Pengulangan yang ditargetkan pada indikator
memakai viewport eksplisit di view pengujian. Pengulangan lengkap DV8910
memakai APK ARM32 agar transfer LAN lebih kecil. CCTV, data pengguna dan
pengaturan perangkat Android tidak dipakai sebagai fixture.
[Realme awal](evidence/m5163-final/debug-realme-78-first-attempt.json) ·
[Realme indikator lulus](evidence/m5163-final/status-replay-realme-78.json) ·
[DV8910 awal](evidence/m5163-final/debug-dv-78-first-attempt.json) ·
[DV8910 indikator](evidence/m5163-final/status-replay-dv-78.json) ·
[DV8910 debug akhir](evidence/m5163-final/debug-dv-78.json).

| Perangkat | Hasil akhir debug | Hasil akhir profil |
| --- | --- | --- |
| DV8910 / AX810 / DV8947-KIX | Pengulangan ARM32 menyelesaikan 26 kasus. | Startup, frame, RSS, laporan, checkout, penerimaan dan umpan balik lulus pemeriksaan. |
| Realme C11 | Putaran utama 25 kasus lulus. Satu kegagalan semantik fixture teratasi pada uji ulang ID/EN. | Startup, frame, RSS, laporan, checkout dan penerimaan tuntas. Umpan balik lulus pada pengulangan terarah. |
| Poco F6 | Lima suite lulus, berkas dan identitas paket terlindung cocok. | Semua ambang terukur terpenuhi. Sinyal Global tercatat lima kali. |

Pemeriksaan final fixture tidak menemukan ANR atau crash pada tiga
perangkat. Uji perangkat keras dan soak rilis yang lebih luas masih di
M5.16.4. Paket Android biasa diverifikasi sebagai artefak build.

## Pemasangan mandiri Poco F6

Sesudah penutupan, satu pembaruan in-place memasang
`com.example.kasir_app.skybee` +77/V84 → +78/V84. Sertifikat, UID dan hash
APK terpasang cocok dengan catatan. Checkpoint database terenkripsi
dicocokkan dengan sidik jari perangkat sebelum pemasangan. Sebanyak 160
berkas terproteksi cocok sebelum startup. Kasir terbuka dan audit startup
mencocokkan fakta lama pada 222 tabel. Foreign key dan `quick_check` lulus.
Enam berkas paket biasa dan identitasnya cocok. [Bukti pemasangan](evidence/m5163-final/rollout-poco-78.json).

## Reproduksi

- `python tools/audit_localization.py` dan
  `python -m unittest tools.test_audit_localization` memeriksa generator,
  katalog, referensi dan matriks. `test/m5163_localization_test.dart`
  memeriksa seluruh getter dan 27 metode bertipe dalam ID/EN.
- `test/cashier_layout_test.dart` dengan flag
  `KASIR_M5163_REBUILD_TRACE=true` merekam hitungan hook rebuild pada
  skenario kuantitas. Perbandingan memakai uji yang sama dari dua sumber.
- Siapkan APK integrasi melalui `tools/test_android.ps1 -PrepareOnly`.
  `integration_test/m5163_refinement_test.dart` menjalankan paket debug
  dengan `KASIR_FIXTURE_BACKGROUND_PAUSED=true`. Paket profil akhir memakai
  `integration_test/m5163_refinement_profile_test.dart` dengan flag yang sama,
  `KASIR_PERFORMANCE_FIXTURE`, `KASIR_M511_SEARCH_TRACE`, `KASIR_M5163_MEASURE`,
  dan `KASIR_M5163_RECEIVING` bernilai `true`. Gunakan nama database sintetis
  baru `KASIR_FIXTURE_DATABASE=m5_acceptance_51633NNNNN.db` tiap kampanye.
- Untuk profil gunakan `--require-inactive-protected --retain-candidate`
  serta `--startup-timing --resume-marker M5163_RUNTIME_RESUME` pada runner.
  Marker restart berurutan `M5163_RUNTIME_SEEDED`, lalu
  `M5163_RUNTIME_REPEAT` dua kali. Runner membawa aplikasi fixture ke depan
  hanya setelah marker pause. Rekap menggunakan
  `tools/record_m5163_refinement.py` dan menyimpan jumlah sampel mentah yang
  benar-benar ditangkap oleh logcat.
