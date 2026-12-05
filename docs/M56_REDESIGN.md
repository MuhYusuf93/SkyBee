# M5.6 — Desain ulang UI/UX SkyBee Kasir

Tanggal kerja 1 Desember 2026 WIB. Baseline Git `e57aa7b` dengan perubahan
lokal M5.5, filter, tampilan, dan dokumentasi yang sudah ada. Acuan visual
adalah PDF Revisi 3. Prototipe Revisi 3 digunakan untuk menelusuri interaksi.
Aturan produksi ditelusuri dari [alur lengkap](ALUR_LENGKAP_APLIKASI_SKYBEE.md),
layanan yang dipakai rute, dan fixture pengujian. Data contoh prototipe tidak
menjadi data aplikasi.

## Rute dan kondisi

| Rute | Perubahan tampilan dan jalur yang diperiksa |
| --- | --- |
| Kasir | Header Printer/Kelola/Lainnya. Kamera dan Filter mengapit pencarian. Filter tetap berlaku pada saran dan halaman. Kode persis masuk lewat resolver dan keranjang yang sama. Info rak dari proyeksi rak yang sudah ada. Total dan Bayar tetap satu bilah. |
| Kasir → Lainnya | Piutang, Retur, kas dan pecahan, koneksi Gudang LAN bila perangkat dapat menjadi klien, bahasa, tampilan perangkat dan kunci kasir. Favorit, Piutang dan Retur memiliki pintasan sesuai pilihan Pemilik. |
| Kasir → Bayar | Tunai dengan Uang cepat atau Numpad, QRIS statis dan konfirmasi manual, transfer, Campuran, atau Piutang. Bagian cash audit tetap meminta sesi dan pecahan ketika relevan. Campuran mempertahankan nominal terpisah, memerlukan tinjau ulang, serta memblokir kekurangan sampai kasir memilih piutang dan Member layak. |
| Hasil transaksi | Referensi dan total tercatat, cetak/reprint/pengecualian dari transaksi yang sama, tindakan transaksi berikutnya mengikuti kebijakan struk. |
| Kelola → Gudang | Barang, Kategori, Supplier, Rak, Promo, kamera, penerimaan draf dan stok opname. Kondisi lama dan urutan terbaru, nama, prioritas dan popularitas dipertahankan. Tambahan Stok rendah mengikuti ambang barang dan stok layak jual. Mendekati / sudah kedaluwarsa memakai jendela lima hari yang ada. Filter Tanpa pelacakan bekerja sebelum pagination. |
| Gudang → Detail / Ubah | Stok layak jual, fisik, kedaluwarsa, reservasi bila ada, atau Tanpa pelacakan. Ubah dan Barang masuk di bagian utama. Stok opname, perubahan pelacakan/nilai, koreksi penerimaan dan arsip di kelompok stok. Riwayat, pembelian dan label QR di kelompok terpisah. |
| Gudang → Form barang | Nama dan harga eceran di awal, biaya/stok langsung terlihat, ukuran dan kemasan berkelompok. Jumlah awal, harga beli, konfirmasi nol, tanggal dan validasi bergantung kebijakan. Edit stok lewat Barang masuk. Biaya referensi barang tanpa pelacakan berbeda dari histori HPP. |
| Kelola → Pengaturan toko | Empat kelompok kebijakan dan zona reset tersendiri. Akses printer dan kalibrasi, backup/restore, keamanan, rotasi PIN, serta host hanya di rute yang berwenang. Preferensi Ringkas/Lengkap dan pintasan disimpan per instalasi toko tanpa migrasi skema. |
| Kelola → Laporan | Angka sesuai periode dipisahkan dari posisi sekarang. Grafik, tabel, ekspor, dan laporan operasional tetap terbuka bagi Pemilik. Laba & modal memiliki tiga kelompok, pencarian, dan rentang tanggal yang memakai kalender toko. |
| Penyiapan pertama | Identitas, pola kerja, PIN, recovery, pelacakan stok, fitur, printer opsional, dan tinjau akhir memakai controller lama dengan bilah aksi bersama. Draf dan proteksi layar tetap mengikuti alur awal. |

## Batas data dan keputusan implementasi

- Laba memakai harga dan HPP snapshot, pembatalan penuh, dan retur pada waktu
  posting. Penurunan nilai karantina tetap di laporan yang sudah ada.
  Kategori memakai master katalog saat ini. Supplier berasal dari penerimaan
  batch jika seluruh alokasi baris mengarah pada satu supplier. Stok awal
  tanpa supplier dan baris multi-supplier masuk kelompok tanpa atribusi agar
  nilai tidak terduplikasi atau dibagi dengan dasar yang tidak disimpan.
- **Modal awal belum tersedia.** Skema menyimpan kuantitas dan biaya penerimaan
  historis, snapshot HPP penjualan, serta nilai persediaan kini. Belum ada ukuran
  modal pembukaan per kelompok yang disepakati. Tentukan apakah tanggal acuan
  merupakan awal toko atau awal rentang, fakta stok dan dasar biaya yang ikut,
  serta pembagian nilai ketika supplier berbeda atau kosong.
- Mode penerimaan, pembaruan stok, PIN, printer, QRIS, dan LAN memakai layanan
  produksi. Uji tidak mengaktifkan Wi-Fi Direct maupun uji sif M5.5.

## Bukti pemeriksaan

Artefak dan log berada di `build/m56-verification/`.

| Pemeriksaan | Hasil |
| --- | --- |
| Formatter dan analisis | File Dart yang dikerjakan sudah diformat. `flutter analyze --no-pub` tanpa temuan. `git diff --check` lulus. |
| Lokalisasi | Audit lulus untuk 1.912 kunci ID/EN, 1.167 referensi statis, dan 245 ID persyaratan lama. |
| Regresi host terarah | 25 lulus dan satu kasus form pelacakan khusus Android. Cakupan mencakup scan/checkout, Member, akses simpan preferensi, filter, laporan, pembulatan, pecahan, caret, hapus, tempel dan batas angka. Log `host-m56-final.log`. |
| Poco F6 | 7/7 kasus native lulus dalam 1 menit 40 detik. Fingerprint DB biasa sama. Cakupan scan/checkout, laporan, pengembalian toggle pelacakan, filter stok dan tiga alur onboarding. |
| DV8910 / AX810 | 7/7 kasus native lulus dalam 3 menit 26 detik setelah layar dijaga aktif sementara. Nilai pengaturan layar asli dipulihkan dan dibaca kembali. Run terputus sebelumnya dipertahankan di `dv8910-native-interrupted.log`. Paket biasa tidak terpasang sejak sebelum run. |
| APK biasa | `skybee-m56-ordinary-release.apk` (0.5.6+18), identitas `com.example.kasir_app`, ABI ARM64/ARMv7/x86-64, ZIP alignment 16 KiB lulus. APK bertanda tangan pengembangan dan tidak dipasang. Identitas, tanda tangan, dan SHA-256 ada di `ordinary-apk.json`. |

Runner native adalah `tools/test_android.ps1`, package
`com.example.kasir_app.integration`, database fixture baru, flag background
paused, dan `--no-uninstall`. APK fixture terdahulu dikembalikan dan SHA-nya
dicocokkan. Audit mencakup 1.494 entri baseline Poco dan 1.383 entri DV8910
termasuk fakta paket lama dan checkpoint M5.5. Build DV mencakup pemolesan akhir
pembukaan rincian form dan tampilan kemasan setelah run Poco.

## Pemeriksaan terbuka

- Saat pemeriksaan awal, Realme belum tersedia. Hasil susulannya dicatat
  di bagian 4 Desember. Kamera fisik,
  scanner HID, cetak Bluetooth/USB, TalkBack, D-pad dan inspeksi visual manual
  lintas ukuran tetap memerlukan pemeriksaan. Input uji memakai event yang
  dimodelkan melalui Flutter dan fixture; transaksi, filter, dan laporan
  memakai layanan produksi pada database sintetis.
- Eksplorasi regresi luas menyimpan hasil awal, termasuk ketidakcocokan
  `cashier_search_versions` pada pemeriksaan migrasi historis M5.4 dan
  penundaan harness layout Windows. Hasil terarah pada tabel berasal dari run
  yang selesai. Skema dan kontrak migrasi berada di luar perubahan M5.6.
- Modal awal menunggu definisi dan sumber yang dapat diaudit. M5.5 satu sif
  serta Wi-Fi Direct tetap dijeda.

## Handoff pengujian mandiri .skybee · 1 Desember 2026

Entrypoint `lib/main_skybee_demo.dart` menjalankan `KasirApp` yang sama,
dengan peluncur debug dan pemeriksaan data eksplorasi yang sudah ada. APK
`com.example.kasir_app.skybee` 0.5.6+18 dibangun dengan
`KASIR_SKYBEE_DEMO=true`. Package, peluncur, sertifikat, tiga ABI dan alignment
16 KiB lulus. SHA-256 APK terpasang sama dengan artefak di
[`skybee-kasir-m56-0.5.6-18-debug.apk`](../build/m56-verification/skybee/skybee-kasir-m56-0.5.6-18-debug.apk).

Poco F6 diperbarui dengan `adb install -r`. Seluruh 61 berkas privat yang
diperiksa cocok sesudah install dan sebelum launch. Setelah aplikasi dibuka,
sidik jari DB, kesiapan handoff, dan penanda profil Android berubah. Berkas
privat lainnya dan bukti skema 56 tetap cocok. Bukti ini mencakup kesamaan data
saat pemasangan, pemeriksaan startup Kasir, dan fingerprint terpisah paket
biasa serta `.integration`, masing-masing 7 dan 1.513 berkas. Perbandingan
baris bisnis sesudah startup belum dilakukan. Tidak ada reset, seed ulang,
uninstall, atau pemasangan ke DV8910. Tombol Lainnya, kamera, Filter, dan
Bayar terdeteksi pada hierarki Kasir di Poco.

Bukti ada di `build/m56-verification/skybee/` berupa `apk.json`,
`poco-before-update.json`, `poco-after-install-before-launch.json`, dan
`poco-launch-result.json`. Wi-Fi Direct dan uji satu sif M5.5 tetap dijeda.

## Revisi visual berdasarkan prototipe · 1 Desember 2026

- Header dan kartu dipisahkan dari latar dengan warna permukaan yang
  berdekatan dan garis tepi halus. Mode gelap memakai latar arang dan
  permukaan konten yang sedikit lebih terang.
- Kontrol Pindai dan Filter memakai persegi panjang bersudut bulat. Barang
  Favorit memakai judul teks, aksi terpisah, dan kartu ringkas. Daftar
  belanja menempatkan harga, kuantitas, promo, dan total pada kartu per
  barang serta mempertahankan tombol info rak.
- Katalog Gudang memakai tab, pencarian, filter adaptif, dan kartu barang
  dengan stok layak jual. Form Tambah Barang mengutamakan Nama, Harga Jual
  dan Biaya & Stok, lalu identitas dan penempatan, ukuran dan kemasan, serta
  catatan dalam bagian terlipat.

`flutter analyze --no-pub` bersih. Regresi widget lulus 24 kasus dan melewati
satu kasus khusus Android. Cakupan mencakup kontras kedua tema, Kasir, Gudang,
dan validasi form pada tata letak sempit. Audit lokalisasi lulus. APK debug
0.5.6+18 lulus pemeriksaan identitas, tiga ABI, dan alignment 16 KiB.

Poco F6 menerima [APK revisi](../build/m56-visual/skybee-final/skybee-kasir-m56-visual-debug.apk)
secara in-place. Sebanyak 61 berkas privat cocok sebelum startup. Sesudah
startup, sidik jari DB, penanda kesiapan handoff, dan penanda profil Android
berubah. Bukti skema 56 dan fingerprint paket biasa serta `.integration`
cocok. Kasir terbuka dan warna kanvas, permukaan, serta garis terang
terdeteksi pada layar perangkat. Tema gelap dan tampilan Gudang pada
`.skybee` belum diperiksa manual pada perangkat. Bukti tersedia di
`build/m56-visual/`.

DV8910 menjalankan suite Android lewat `tools/test_android.ps1` dengan package
`.integration`. Enam kasus lulus pada run pertama. Kasus form mendeteksi
lapisan warna yang dapat menutupi umpan balik sentuhan. Setelah panel Biaya &
Stok memakai Material sebagai permukaan, pemeriksaan form tersebut lulus
pada run terarah. APK fixture lama dan pengaturan layar dipulihkan pada
kedua run. Baseline yang dilindungi cocok untuk 1.394 entri pada run pertama
dan 1.401 entri pada run terarah. Log lengkap ada di `dv8910-native.log` dan
`dv8910-form.log`.

## Tindak lanjut ANR, antarmuka, dan XLSX · 3 Desember 2026

Poco F6 mencatat ANR `.skybee` pada 01:19:48 WIB. Android menunggu
`MotionEvent(action=DOWN)` selama 5.001 ms. Pada interval yang tercatat,
satu DartWorker mengambil sekitar 46% CPU, sedangkan Sqflite sekitar 0,1%.
Thread utama menunggu pada stack engine Flutter dan frame Dart tidak
tersimbolisasi. Jejak ini mengonfirmasi jeda input. Fungsi Dart dan tindakan
layar yang memicunya belum teridentifikasi secara pasti.

Dispatch terjemahan dipecah menjadi fungsi kecil untuk mengurangi beban
kompilasi JIT pada APK debug. Laporan membuat kartu hasil saat masuk
viewport. Rincian stok dibuka saat kartu diketuk. Pergantian riwayat
penjualan/pembayaran hanya mengganti halaman riwayat. Refresh dari commit
yang berdekatan digabung, dan pemuatan awal laporan operasional mengambil
halaman pertama dari traversal ringkasan yang sama. Definisi akuntansi,
cutoff, otorisasi, dan pagination tetap memakai layanan yang sama.

Default sematan Piutang dan Retur berlaku untuk preferensi baru. Favorit
dibuka dalam mode Ringkas. Kasir dan Gudang memakai indikator gulir tipis
di luar konten. Kelola memakai keterangan submenu, kartu Member dan
Riwayat Penjualan, tabel hitungan kas, dan empat kotak PIN dengan satu editor
logis terlindung. Form barang menyediakan preferensi wajib biaya dan
jumlah awal, menghormati kebijakan pelacakan dan kebutuhan harga beli saat
modal stok benar-benar dicatat, serta menaruh kedaluwarsa dalam rincian.

Kedua workbook referensi diperiksa menggunakan pembaca XLSX. Ekspor baru
memakai tab Ringkasan dan kolom sesuai grain. Waktu dan tanggal memakai zona
toko, pengenal ditulis sebagai teks literal, nilai/kuantitas dalam batas Excel
ditulis sebagai angka, dan nominal yang melampaui 15 digit signifikan
ditulis sebagai teks agar tidak dibulatkan. Penamaan menggunakan tipe,
tanggal, filter, dan sufiks unik. File CSV mempertahankan struktur lama.
Berkas contoh hanya memuat fixture `PUBLIC`.

Regresi laporan, XLSX, dan Kasir lulus 24 kasus. Uji ulang Member, Retur
dan menu ekspor lulus 10 kasus setelah judul katalog diberi lebar fleksibel
dan tes Retur dibawa lewat Lainnya sesuai default baru. Analisis Flutter dan
audit lokalisasi lulus. Pembaca XLSX mencocokkan nominal periode dengan CSV,
23 produk stok untuk hasil operasional multi-halaman, serta 106 baris
stok pada workbook periode. Sampel dari kedua rute menu menggunakan
adapter tujuan fixture. Dialog simpan Android pada data eksplorasi tidak
dijalankan.

Regresi navigasi Laporan lulus di DV8910 (1:27, ID) dan Poco F6
(0:47, EN) melalui fixture Android terisolasi. Log Android tidak mencatat
ANR baru selama pengujian tersebut. DV8910 mengembalikan APK lama,
pengaturan layar, dan 1.402 fingerprint yang dilindungi. Audit Poco
mencocokkan baseline operasi dan fixture setelah mengecualikan penanda
profil/WorkManager yang berubah saat menjalankan ulang fixture.
APK akhir `.skybee` dipasang in-place pada Poco, cocok dengan SHA-256
artefak, dan membuka Kasir. Sebanyak 62 berkas privat cocok sebelum
startup. Setelah startup sidik jari DB, kesiapan handoff dan profil
Android berubah. Bukti skema 56 dan baseline dua paket lain cocok.
Bukti, APK dan contoh tersedia di `build/m56-dec03/`. Audit manual
TalkBack dan D-pad menunggu sesi tersendiri. Uji satu sif M5.5 tetap dijeda.

## Pemeriksaan UI/UX di Realme C11 · 4 Desember 2026

Realme RMX3231, Android 11 API 30, ARM32. Layar fisik 720 × 1600 dengan
densitas 320 dpi (lebar 360 dp). Pemeriksaan otomasi di perangkat memakai
`tools/test_android.ps1` dengan APK `.integration`, fixture SQLCipher,
dan pekerjaan latar fixture dijeda. Pengujian juga menyimulasikan 320 dp
dengan teks 2× sambil mempertahankan skala sistem perangkat.

| Area | Bukti |
| --- | --- |
| Kasir dan pembayaran | Tema terang dan gelap dirender. Kontrol Pindai, Filter dan Lainnya minimal 48 × 48 dp pada 320 dp dan teks 2×. Favorit dimulai ringkas. Keranjang, info rak dan footer Bayar terlihat. Uji Campuran, Piutang eksplisit, dan satu hasil transaksi lulus. |
| Penyiapan awal | Alur tujuh langkah, melanjutkan penyiapan, dan pembukaan toko yang sudah dikonfigurasi lulus. |
| Gudang dan form | Uji kondisi stok/kedaluwarsa, kontrol pelacakan, penempatan rak dan validasi form lulus. Uji kategori dan supplier menguji filter dan akses edit tersendiri. |
| Laporan | Delapan bagian laporan operasional, cakupan ekspor dan gate Pemilik diuji dalam bahasa Indonesia dan Inggris. Tidak ada ANR baru pada pemeriksaan yang dicatat. |

Pemeriksaan visual memakai PNG Kasir dari fixture sintetis. Judul, kartu
keranjang, total, tombol Bayar, dan indikator gulir Favorit terlihat di
kedua tema. Kontras label Bayar yang dihitung dari pasangan warna piksel
adalah 7,41:1 untuk tema terang dan 8,74:1 untuk tema gelap. Temuan kecil
pada lebar fisik 360 dp adalah teks petunjuk kolom pencarian terpotong
saat kolom tidak aktif. Kata `barcode` berakhir dengan elipsis.

Run awal menggunakan pencari widget dengan label grosir lama, sehingga
dua kasus Gudang berhenti pada asersi tersebut. Pencari uji disesuaikan
untuk label yang dibungkus tanpa mengubah perilaku aplikasi. PNG diambil
ulang setelah animasi tema selesai. Run awal mencatat 12 lulus dan 2
gagal. Uji ulang terarah mencatat 3 lulus, termasuk pengulangan Kasir,
sehingga seluruh 14 skenario unik lulus dalam dua run. Analisis Flutter
dan kedua regresi Gudang di host juga lulus.

APK fixture awal dipulihkan setelah setiap run serta diverifikasi melalui
SHA-256. Baseline yang dilindungi cocok untuk 536 entri pada run awal
dan 550 pada uji ulang. Paket operasional dan `.skybee` absen sebelum dan
sesudah, sehingga tidak ada basis data operasional yang perlu dibandingkan
di Realme pada pemeriksaan ini.

Bukti ada di `build/m56-realme-dec04/`, termasuk `full.log`,
`targeted.log`, audit hash, `visual-palette.json` dan folder
`screenshots/`. Cakupan ini tidak mencakup uji manual TalkBack, D-pad,
kamera, scanner fisik, printer, atau dialog simpan Android.
