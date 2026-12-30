# Penerimaan M5.6.1

**Comprehensive UI/UX Refinement & Design System · CLOSED.** Pemeriksaan
berlangsung pada 30 Desember 2026 WIB.

## Baseline dan keputusan

Baseline adalah `65d910a`, `0.5.17+89 / V92`. Kandidat memakai
`0.5.17+90 / V92`. Tambahan palet berada di dokumen preferensi lokal
v1, sehingga pembacaan preferensi lama dan skema toko memakai kontrak
yang sudah berjalan. Pemesanan kerja memulai dari token, preferensi
dan rute Tampilan, lalu menyelaraskan layar yang memiliki temuan
material dan menjalankan regresi komponen bersama.

Mode dan palet terpisah. Pratinjau memakai komponen baca saja yang
menunjukkan teks, status, tindakan dan brightness draft. Pengaturan
baru memakai satu editor, satu format preferensi, serta hierarki
Pengaturan dan pintasan publik yang sama. Pembatas lebar mempertahankan
jarak baca pada layar besar. Pemilihan palet tetap mempunyai radio,
label, fokus dan swatch. Rincian blast radius disampaikan melalui
tombol informasi. Kekosongan awal, hasil terfilter dan gagal muat
Gudang mendapat penanganan berbeda. Grafik laba menggunakan posisi
di atas atau di bawah sumbu untuk tanda nominal.

## Register temuan

| ID | Prioritas | Kondisi dan dampak | Perubahan dan bukti |
| --- | --- | --- | --- |
| UXA-01 | P1 | Tema baseline memberi nilai yang sama pada beberapa role surface. Border komponen penting samar pada latar dan field. | Lima tingkatan permukaan netral, border fokus dan kartu tanpa bingkai berulang. Uji kontras dan render ID/EN, 320 px dengan pembesaran 2×. [Tema](../lib/app/theme.dart) · [Uji](../test/m561_appearance_test.dart). |
| UXA-02 | P1 | Personalisasi tidak memiliki palet, pencarian dan pratinjau komponen. Preferensi lama perlu tetap terbaca. | Lima pilihan, jangkar Palet warna dan pratinjau berdasarkan mode dan font draft. Uji penyimpanan, ulang setelah gagal dan pembacaan lama. [Editor](../lib/features/settings/presentation/appearance_screen.dart). |
| UXA-03 | P1 | Alur normal `.skybee` menampilkan galeri dokumentasi sintetis pada Tampilan. Startup khusus memakai layar dan kalimat teknis tersendiri. | Opt-in build dokumentasi plus verifikasi identitas; startup memakai tema dan pesan ID/EN. Kasir, PIN, verifikasi absensi serta Tampilan normal memakai widget produksi. [Entrypoint](../lib/main_skybee_demo.dart). |
| UXA-04 | P2 | Peringatan harga beli dan cakupan HPP memakai warna tetap tanpa token gelap bersama. | Gunakan status perhatian untuk penerimaan dan hasil parsial. Perhitungan dan output cetak tidak disentuh. [Editor penerimaan](../lib/features/inventory/presentation/receipt_line_editor.dart) · [Cakupan laba](../lib/features/reports/presentation/report_profit_value.dart). |
| UXA-05 | P2 | Grafik laba memakai merah untuk nominal negatif dan warna aksen untuk nominal positif. Di Investor beberapa segmen sulit dibedakan. | Deret independen, arah sumbu dan penanda parsial, pemisah segmen serta label nominal. [Grafik laba](../lib/features/reports/presentation/report_profit_section.dart) · [Investor](../lib/features/finance/presentation/investor_screen.dart). |
| UXA-06 | P2 | Gagal muat Gudang memakai teks tanpa tindakan di lokasi dan menampilkan kontrol halaman berikutnya. Daftar arsip kosong memakai pesan daftar barang baru. | Status galat di akhir hasil, Coba lagi pada cursor semula dan pesan untuk arsip kosong. Satu snapshot halaman dipakai selama render. [Katalog](../lib/features/inventory/presentation/inventory_screen.dart). |
| UXA-07 | P2 | Penjualan tersimpan, absensi dan printer memakai aksen primer atau warna tetap sebagai sinyal status. | Label dan ikon dengan warna berhasil, info, perhatian atau netral sesuai fakta. Feedback absensi tetap terlihat dan dapat digulir jika layar pendek. [Status](../lib/app/skybee_colors.dart) · [Absensi](../lib/features/attendance/presentation/attendance_quick_screen.dart). |
| UXA-08 | P1 | Hapus permanen bisa terlihat seperti tindakan rutin. Konfirmasi reset sebelumnya tidak mengikat foreground ke pasangan warna bahaya. | Konfirmasi destruktif memakai pasangan merah dan teks kontras. Otorisasi, konsekuensi dan transaksi tetap memakai alur yang sudah berlaku. [Arsip](../lib/features/archive/presentation/archive_selection_screen.dart) · [Reset](../lib/features/store_reset/presentation/store_reset_screen.dart). |
| UXA-09 | P2 | Layar startup Web sebelum membuka workspace memakai tema terpisah dari workspace siap. | Satu scope penampilan melayani startup dan workspace. [Web](../lib/web/start_web.dart). |
| UXA-10 | P2 | Pesan lokal Tampilan menggabungkan beberapa topik dan label Tema ambigu setelah palet ditambahkan. | Kalimat singkat di halaman dan penjelasan perangkat, backup, ukuran teks serta output di tombol informasi. Label **Mode tampilan** dan **Palet warna** setara di ID/EN. |
| UXA-11 | P2 | Uji burst penerimaan di Windows membaca hasil terlalu dini karena progres sengaja ditunda dan kontrol bisa berada di luar viewport. | Harness menunggu kesiapan aksi yang benar dan tetap mengirim 27 sufiks tanpa menunggu satu per satu. Baseline dan kandidat lulus dengan oracle nominal dan SQL yang sama. |

### Contoh sebelum dan sesudah

| Area | Sebelum | Sesudah |
| --- | --- | --- |
| Bahasa dan tombol informasi | Tema dan paragraf perangkat, backup, skala teks serta output pada halaman utama | Mode tampilan, satu kalimat perangkat dan dialog berlabel Tentang pengaturan tampilan |
| Hierarki | Kartu, kontainer, input dan panel terpilih sering berdekatan warnanya | Tingkatan netral, batas field tegas, radio dan aksen terpilih; total penjualan dan metrik utama tetap menonjol |
| Pengaturan draft | Contoh satu baris hanya memperlihatkan ukuran teks | Pratinjau menampilkan mode, ukuran, status dan warna tombol dari draft; Simpan memakai palet aktif sampai sukses |
| Memuat dan gagal | Galat Gudang berupa teks terpisah dari kontrol berikutnya | Indikator ringan untuk halaman berikutnya, pesan berikon dan Coba lagi pada posisi daftar yang sesuai |
| Kosong | Arsip kosong memakai pesan yang sama dengan katalog kosong | Belum ada arsip, belum ada barang, dan filter tanpa hasil mempunyai pesan sesuai konteks |
| Tindakan berisiko | Tindakan hapus mengikuti warna utama palet | Konfirmasi hapus permanen dan reset menggunakan pasangan merah, fokus kontras dan pilihan aman Batal/Kembali |

## Cakupan modul dan peran

Inventaris sumber lintas layar tersedia pada [alur aplikasi](ALUR_LENGKAP_APLIKASI_SKYBEE.md#inventaris-source). Ia mencakup dialog, fitur kondisional dan komponen bersama. Audit statis mencakup peran dan preset di registry, sedangkan bukti runtime mengikuti jalur berisiko yang diprioritaskan di bawah.

| Area | Variasi dan state yang diperiksa | Bukti atau batas |
| --- | --- | --- |
| Startup, Pengaturan, PIN, backup, arsip dan reset | Dari Kasir publik atau Pemilik terkunci, bahasa, jadwal, draft, gagal simpan, akses galeri, dialog yang dapat digulir | Uji preferensi, layout PIN dan Tampilan, backup UI, tombol bahaya dan scope lintas platform. |
| Kasir, checkout, struk, printer, riwayat dan retur | Keranjang aktif, input scan, filter, hasil commit, kondisi printer, ringkasan dan retensi akses | Uji Kasir, transaksi dan backup UI. Port, kertas dan protokol printer memakai bukti terdahulu karena perubahan pada indikator status. |
| Gudang lokal dan LAN, katalog, barcode, transfer, supplier, penerimaan, opname dan label | Akses Pemilik/Gudang, gudang terpasang atau belum berpasangan, daftar awal, filter, lapisan pencarian dan unit | Aplikasi memakai tema bersama. Uji regresi terhadap penerimaan dan daftar. Jalur label cetak memakai bukti terdahulu. |
| Pelanggan, Kasbon, loyalitas dan harga | Identitas, aturan preset, ringkasan, pricing dan hak Kasir | Audit perutean, kontras dan komponen bersama beserta uji checkout. |
| Pajak, keuangan, settlement, laporan, Investor dan Kemitraan | Hak Pemilik, data parsial, periode, posisi, jumlah negatif, legenda dan ekspor | Uji laporan, Investor, dan analitik yang terdampak. |
| Karyawan, Absensi, jadwal dan penggajian | Owner/Kasir, verifikasi nyata, gagal, berhasil, kebutuhan review, hak yang ditolak dan histori | Uji widget dan regresi bisnis yang relevan. Kamera dan output kehadiran mengikuti kontrak lama. |
| Sederhana, Berkembang, Operasional Lanjutan dan Custom | Ketersediaan berdasarkan fitur dan akses, alur terbatas dan mode gelap/terang | Tema berlaku global. Bukti visual dibatasi pada jalur representatif dan perubahan material. |
| Web | Startup sebelum workspace, mode lokal origin/profil serta editor yang sama setelah workspace dibuka | Fitur Android yang bergantung perangkat tetap memakai batas platform. |

## Kepatuhan UI/UX

- [Panduan UI/UX permanen](SKYBEE_UI_UX_GUIDELINES.md) mengikat M5.18 serta milestone berikutnya dan dirujuk dari [AGENTS](../AGENTS.md).
- Baseline Windows lulus 9 uji tampilan dan Kasir pada Flutter 3.44.7 dan Dart 3.12.2. Auditor source menemukan 198 berkas dengan 1.001 referensi permukaan dan seluruh berkas terkait tercantum di alur aplikasi. Referensi dapat mencakup beberapa bentuk penyajian pada satu layar.
- [Baseline Tampilan gelap](evidence/m561/baseline-display-dark.png) dan [sepuluh pratinjau aktual ID](evidence/m561/palettes.jpg) diambil dari widget Tampilan dengan Roboto dan Material Icons. Uji otomatis memeriksa varian ID/EN pada lebar 320 px dan skala teks 2×, radio terpilih, tema draft, fokus dan pasangan warna. Bukti kandidat memperlihatkan pratinjau draft serta warna tombol Simpan dari palet aktif.
- Chromium lokal pada 440 × 850 memuat pilihan Ocean Blue gelap saat startup rilis Web. Muat ulang dengan JSON preferensi versi lama tanpa palet menampilkan Emerald terang. Dua tampilan diperiksa dari warna yang benar-benar dirender setelah workspace terlihat. Browser memakai profil terisolasi. [Bukti verifikasi](evidence/m561/verification.json).

| Pasangan kontras | Terang sebelum → sesudah | Gelap sebelum → sesudah |
| --- | --- | --- |
| Batas kontrol terhadap halaman | 1,40 → 3,90 | 2,04 → 6,23 |
| Batas kontrol terhadap kartu | 1,48 → 4,60 | 1,73 → 4,98 |
| Teks utama terhadap kartu | 12,66 → 16,38 | 12,92 → 13,28 |

### Perangkat wajib

| Perangkat | Hasil otomatis kandidat +90 | Preservasi dan batas |
| --- | --- | --- |
| DV8910 / AX810 / DV8947-KIX · Android 11 · `192.168.0.102:5555` | Lulus sepuluh kombinasi per bahasa, pembacaan lama, preferensi native, lintas batas jadwal dan satu checkout SQLCipher. | Ronde awal berhenti sebelum instalasi karena transfer APK awal timeout. Paket yang sama tersedia lokal dan SHA-256 cocok. Putaran akhir mengembalikan APK awal, UID dan 3.230 berkas fixture. Penampil CCTV tidak dihentikan dan kembali terlihat sebagai aktivitas foreground. |
| Realme C11 / RMX3231 | Awalnya belum tersedia. Setelah kembali, lulus ronde awal dan akhir. Ronde akhir ARM32 mencakup sepuluh kombinasi per bahasa, jadwal, penyimpanan dan checkout. | APK awal, UID dan 1.521 berkas fixture cocok. Paket biasa dan mandiri absen selama uji. |
| Poco F6 | Lulus ronde awal dan akhir ARM64. Ronde akhir mencakup sepuluh kombinasi per bahasa, jadwal, penyimpanan dan checkout. Pemilik menyatakan tampilan fixture jelas dibaca. | UID dan 3.408 berkas fixture cocok pada ronde akhir. Paket operasional dan mandiri cocok dengan baseline pengujian. APK integrasi awal dipulihkan. Pemilik menyetujui melewati pemeriksaan fisik TalkBack dan mengizinkan penutupan tanpa pemeriksaan itu. Semantik radio tetap diuji otomatis. |

Seluruh skenario native memakai runner `-PrepareOnly` dan pemasangan in-place
paket integrasi. [SHA-256 dan hasil per perangkat](evidence/m561/verification.json).

### Regresi dan kinerja

Regresi Windows mencakup checkout, tata letak Kasir, penerimaan, laporan dan
ekspor, Investor, absensi, arsip dan pengaturan backup/printer. Ronde luas
mencatat 81 lulus, 3 skip sesuai platform dan 1 kegagalan pada kesiapan uji
burst. Ronde ulang membuktikan 27 scan, stok yang tetap nol sebelum posting,
validasi, tambah barang dan Undo dengan asersi SQL yang sama. Lima pemeriksaan
penerimaan/kinerja kandidat dan kedua pembanding baseline lulus. [Uji penerimaan](../test/support/m53_receipt_widgets_suite.dart).

Probe Windows menjalankan rangkaian yang sama pada baseline dan kandidat
dengan 48 barang sintetis. Dua ronde masing-masing mengulang lima kali
startup bertema, pencarian, posting checkout, pergantian tema dan drag
Gudang. Startup pertama pada setiap ronde dipisahkan. Waktu dinding
mencakup pump, SQL serta input sintetis. Waktu peluncuran fixture debug
Android tersimpan terpisah. [Probe](../test/m561_display_performance_test.dart) ·
[Sampel mentah dan median](evidence/m561/performance.json).

| Ukuran Windows, ms | Baseline | Kandidat |
| --- | ---: | ---: |
| Startup pertama, dua ronde | 822,5 dan 1.716,7 | 933,0 dan 2.014,1 |
| Startup setelah pemanasan, median | 194,4 | 200,5 |
| Pencarian kode, median | 187,2 | 129,5 |
| Posting checkout, median | 205,9 | 214,4 |
| Pergantian tema, median | 111,3 | 84,2 |
| Drag katalog, median | 53,9 | 44,3 |

Startup awal kandidat memerlukan 111–297 ms lebih lama dalam dua sampel
Windows. Median sesudah pemanasan berselisih sekitar 6 ms dan median
checkout sekitar 9 ms. Beban kompilasi dan pemanasan bervariasi antara
ronde. Perubahan ini belum mempunyai pembandingan startup dingin APK
rilis yang setara di tiga perangkat. Drag mengukur seluruh aksi dan pump
berikutnya. Uji perangkat mencakup layout, input dan stabilitas fixture.

Gerbang terarah Windows lulus 23 uji serta satu skip tangkapan opsional
ketika direktori keluaran tidak disetel. Regresi tambahan memastikan
`mode gelap` dan `dark mode` masih mengutamakan Tampilan dan juga
menawarkan Palet warna. Perubahan alias pencarian diverifikasi di Windows
dan ikut dalam paket kandidat. Bukti perangkat menguji editor yang sama.

Kontrak basis data, cetak, dan output memakai regresi terdahulu bila
tidak terdampak. Uji printer fisik, akun Drive dan kalibrasi kertas tidak
diulang karena perubahan hanya memengaruhi tampilan dan indikator.

## Kesetaraan produksi dan pemasangan

Paket operasional membuka `KasirApp` dari entrypoint Android. Paket mandiri
masuk ke `KasirApp` sesudah pemeriksaan startup yang sesuai. Perbedaan yang
disengaja mencakup identitas APK, pemeriksaan startup, handoff dan jalur
galeri dokumentasi yang memerlukan build opt-in. Tampilan verifikasi absensi
menggunakan hasil layanan absensi asli dan pesan yang dilokalkan.
Uji otomatis dan simulasi memakai paket integrasi. APK Android operasional
dan `.skybee` diperiksa terhadap kode versi +90, identitas, sertifikat, tiga ABI,
alignment 16 KiB dan versi runtime di dalam biner. Build Web yang sama lulus
verifikasi versi dan Chromium. `flutter analyze` lulus tanpa temuan.
[Bukti build](evidence/m561/builds.json).

Pembaruan final `.skybee` dipasang satu kali secara in-place pada Poco F6
sesudah verifikasi commit penutupan di remote. Checkpoint SQLCipher dan
perlindungan material kunci diverifikasi sebelum instalasi. APK, UID dan berkas
awal cocok sesudah instalasi. Startup Kasir, 263 tabel V92, preferensi perangkat,
`quick_check` dan foreign key lulus. Skema sudah V92 sebelum pembaruan.
Source rilis `1e0b7bd`. [Bukti pemasangan +90](evidence/m561/rollout-poco-90.json).
