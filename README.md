# SkyBee Kasir

**M5.7.4 · CLOSED.** Android 0.5.17+99 / V96 menambah Penanganan
Kedaluwarsa di Gudang dan penyempurnaan pendataan opsional. DV8910, Realme
C11 dan Poco F6 lulus. Rilis mandiri +99 terpasang in-place pada Poco F6
sesudah checkpoint terenkripsi. Startup Kasir, migrasi ke V96 dan data pada
265 tabel awal terverifikasi.
[Laporan penerimaan](docs/M574_EXPIRY_VISIBILITY_AND_HANDLING.md).

**M5.8.4 · CLOSED — ACCEPTED BY OWNER.** Android 0.5.17+98 / V95. Quick Gudang lulus
40/40. Pemilik menerima empat kondisi di luar ambang numerik.
Poco F6 menyelesaikan pemasangan in-place, migrasi dan pemeriksaan singkat Kasir serta Gudang. [Laporan dan gerbang](docs/M584_ADAPTIVE_SEARCH_REFINEMENT.md).

**M5.13.2 · Foto produk · CLOSED.** Rilis Android `0.5.17+93 / V94`
menggunakan foto opsional per identitas produk dengan bawaan Mati. Cadangan
manual dapat menyertakan foto. Migrasi dari V93 mempertahankan kebijakan
akses pengelolaan per peran. Poco F6 lulus uji fisik kamera dan pemilih.
E07 diterima berdasarkan bukti historis dan kebijakan bertingkat yang
disetujui Pemilik. Finalisasi memakai nol putaran optimasi tambahan.
Ketiga perangkat lulus verifikasi migrasi dan restore V94. SkyBee mandiri
`+93 / V94` terpasang in-place di Poco F6 setelah penutupan. Startup Kasir,
integritas dan kecocokan 264 tabel awal terverifikasi.
[Rekonsiliasi V94](docs/M5132_SCHEMA_RECONCILIATION.md) ·
[Laporan M5.13.2](docs/M5132_ACCEPTANCE.md).

**Akses pengelolaan per peran · `0.5.17+92 / V93`.** Pemilik dapat
mengaktifkan akses rutin tanpa PIN atau sidik jari secara terpisah untuk
Pemilik dan Gudang lokal. Perubahan pengaturan tetap meminta PIN Pemilik.
Pembaruan terdahulu `+92` terpasang in-place pada Poco F6 setelah uji UI dan
restore. Startup Kasir serta kecocokan data 263 tabel sebelum migrasi lulus.
[Cakupan dan verifikasi](docs/PERBAIKAN_AKSES_PENGELOLAAN_TANPA_PIN.md).

**Penyempurnaan penutup M5.6.1 · CLOSED.** Versi `0.5.17+91 / V92`
menyempurnakan bahasa, konfirmasi pembalikan, pemulihan daftar dan
peringatan stok. Header Kasir mengikuti gulir keranjang, histori Pencarian
Pengaturan toko dapat dipilih, dan pratinjau Tampilan memakai Contoh tombol.
DV8910, Realme C11 dan Poco F6 lulus. TalkBack fisik ditunda atas
keputusan Pemilik. SkyBee mandiri +91 terpasang in-place pada Poco F6.
Startup Kasir, data 263 tabel dan preferensi Tampilan terverifikasi.
[Cakupan dan penerimaan](docs/M561_FINAL_REFINEMENT.md).

**M5.6.1 · Comprehensive UI/UX Refinement & Design System · CLOSED.**
Versi `0.5.17+90 / V92` memperkenalkan lima palet terang/gelap, pratinjau
draft dan warna semantik lintas modul. DV8910, Realme C11 dan Poco F6
lulus. Pemilik menyetujui pengecualian TalkBack fisik di Poco F6.
Pembaruan mandiri +90 terpasang secara in-place di Poco F6 sesudah penutupan,
dengan checkpoint, startup dan preservasi data terverifikasi.
M5.18 Manajemen Bahan Baku & Resep mengikuti instruksi Pemilik.
[Penerimaan](docs/M561_ACCEPTANCE.md) · [Panduan UI/UX](docs/SKYBEE_UI_UX_GUIDELINES.md).

**Penyempurnaan penutup M5.17.3 · CLOSED.** V92
memperbaiki kecocokan filter dan ekspor, menghitung ulang kalender dari
histori, serta memungkinkan pelepasan dan penautan ulang pengeluaran
lama. Uji Windows, Chromium dan tiga perangkat lulus. Poco F6 menjalankan
`0.5.17+89 / V92` dengan startup Kasir dan preservasi seluruh 263 tabel
terverifikasi. Pemasangan korektif memperbaiki versi runtime `+88`.
[Matriks penyempurnaan](docs/M5173_FINAL_REFINEMENT.md) ·
[Bukti pemasangan +89](docs/evidence/m5173-final/rollout-poco-89.json).

**M5.17.3 · Integrasi Keuangan dan Analitik Karyawan · CLOSED secara
teknis.** Integrasi jurnal bersifat opsional dan dimulai dengan cutover
Pemilik. Analitik Karyawan membedakan periode kerja, tanggal pengakuan
dan tanggal pembayaran. Versi `0.5.17+87 / V91` lulus di Windows,
Chromium, DV8910, Realme C11 dan Poco F6. Pembaruan mandiri Poco F6 dari
`0.5.17+86 / V90` selesai dengan migrasi dan startup terverifikasi.
[Matriks dan bukti M5.17.3](docs/M5173_ACCEPTANCE.md) ·
[Bukti pemasangan Poco F6](docs/evidence/m5173/rollout-poco-87.json).

**M5.17.2 · Penggajian dan Slip Gaji · CLOSED.** Versi
`0.5.17+85 / V89` menyediakan tarif efektif, slip gaji, kasbon dan
pembayaran operasional khusus Pemilik. Pembaruan in-place pada Poco F6
terverifikasi. **Penyempurnaan penutup · CLOSED.** Versi `0.5.17+86 / V90`
lulus pada Windows, Chromium dan tiga perangkat. Pembaruan mandiri +86
terpasang dan terverifikasi pada Poco F6.
[Penerimaan awal](docs/M5172_ACCEPTANCE.md) ·
[Bukti pemasangan +85](docs/evidence/m5172/rollout-poco-85.json) ·
[Penyempurnaan +86 / V90](docs/M5172_FINAL_REFINEMENT.md) ·
[Bukti pemasangan +86](docs/evidence/m5172-final/rollout-poco-86.json).

**M5.17.1 · Jadwal Kerja, Shift, dan Absensi · CLOSED.** Kandidat penyempurnaan
`0.5.17+84 / V88` menambah jejak pengaju tukar shift dan umpan balik
verifikasi serta pencatatan absensi. Restore arsip skala besar lulus
pada Realme C11 dan Poco F6. Penerimaan mencakup pengujian terarah
pada tiga perangkat, Windows, dan Chromium. Poco F6 telah menerima
pembaruan mandiri +84 dengan migrasi dan startup terverifikasi.
[Penyempurnaan dan bukti](docs/M5171_FINAL_REFINEMENT.md).

**Penyempurnaan akhir M5.17 · CLOSED.** Versi `0.5.17+81 / V85`
memperbaiki tanggal efektif dan validasi pemulihan serta menambahkan
kalender karyawan. Pembaruan mandiri Poco F6 terverifikasi.
[Laporan penyempurnaan](docs/M517_FINAL_REFINEMENT.md) ·
[Pemasangan +81](docs/evidence/m517-final/rollout-poco-81.json).

**M5.17 · Manajemen Karyawan · CLOSED.** Rilis `0.5.17+80 / V85`
menambahkan profil, status, riwayat dan hubungan akun Pemilik opsional.
Pembaruan mandiri Poco F6 lulus verifikasi.
[Rute dan penerimaan](docs/M517_ACCEPTANCE.md) · [Pemasangan](docs/evidence/m517/rollout-poco-80.json).

**M5.16.3 · Arsitektur, lokalisasi dan kinerja · CLOSED.** Kandidat
`0.5.16+77 / skema 84` lulus Windows, Chromium, DV8910, Realme C11
dan Poco F6. [Matriks dan bukti](docs/M5163_ACCEPTANCE.md).
Pemasangan mandiri +77 pada Poco F6 lulus verifikasi.
[Bukti pemasangan](docs/evidence/m5163/poco-rollout.json).

**Penyempurnaan akhir M5.16.2 · CLOSED** pada `0.5.16+76 / skema 84`.
Uji Windows, Chromium, DV8910, Realme C11 dan Poco F6 lulus.
Poco F6 menerima satu pembaruan mandiri in-place yang terverifikasi.
[Penerimaan penyempurnaan](docs/M5162_FINAL_REFINEMENT.md) ·
[Bukti pemasangan +76](docs/evidence/m5162-final/poco-rollout.json).

Penerimaan awal M5.16.2 **CLOSED** pada **0.5.16+75 / skema 84**. Windows, Chromium,
DV8910, Realme C11 dan Poco F6 lulus pemeriksaan terarah. Satu pembaruan
mandiri in-place pada Poco F6 lulus verifikasi.
[Penerimaan](docs/M5162_ACCEPTANCE.md) · [Bukti pemasangan](docs/evidence/m5162/poco-rollout.json).

Penyempurnaan terarah M5.15.5 **CLOSED** pada **0.5.15+72 / skema 82**.
Windows, Chromium terisolasi, DV8910, Realme C11 dan Poco F6 lulus penerimaan.
Pembaruan mandiri dipasang sekali pada Poco F6 sesudah penutupan.
[Penerimaan penyempurnaan](docs/M5155_REFINEMENT_ACCEPTANCE.md) · [Pemasangan](docs/evidence/m5155-refinement/poco-rollout.json).

M5.15.5 **CLOSED** pada **0.5.15+71 / skema 82**. Investor & Kemitraan
opsional lulus penerimaan pada DV8910, Realme C11 dan Poco F6. Satu
pembaruan mandiri dipasang pada Poco F6 setelah penutupan.
[Penerimaan](docs/M5155_ACCEPTANCE.md) · [Bukti pemasangan](docs/evidence/m5155/poco-rollout.json).

Penyempurnaan terarah M5.15.4 **CLOSED** pada **0.5.15+70 / skema 81**.
Rasio, perbandingan kategori dan ekspor lulus uji terarah ketiga perangkat.
Poco F6 menerima satu pembaruan mandiri in-place sesudah penutupan.
[Penerimaan](docs/M5154_ACCEPTANCE.md#penyempurnaan-terarah-9193--closed) ·
[Bukti pemasangan](docs/evidence/m5154-refinement/poco-rollout.json).

Penerimaan awal M5.15.4 **CLOSED** pada **0.5.15+69 / skema 81**. Analitik keuangan dan
ekspor PDF/CSV lulus penerimaan ketiga perangkat. Poco F6 menerima satu
pembaruan mandiri in-place sesudah penutupan.
[Penerimaan](docs/M5154_ACCEPTANCE.md) · [Bukti pemasangan](docs/evidence/m5154/poco-rollout.json).

M5.15.3 **CLOSED** pada **0.5.15+68 / skema 80**. Enam laporan keuangan
Pemilik dan ekspor PDF/CSV lulus penerimaan tiga perangkat. Pembaruan mandiri
terpasang in-place di Poco F6 sesudah penutupan.
[Penerimaan](docs/M5153_ACCEPTANCE.md) · [Bukti pemasangan](docs/evidence/m5153/poco-rollout.json).

Penyempurnaan akhir M5.15.2 **COMPLETE** pada **0.5.15+67 / skema 79**.
Semua perangkat uji lulus. Satu pembaruan mandiri terpasang in-place pada
Poco F6 sesudah penyelesaian.
[Penerimaan penyempurnaan](docs/M5152_ACCEPTANCE.md#penyempurnaan-akhir-pascapenutupan--23-desember-2026--complete) ·
[Bukti pemasangan +67](docs/evidence/m5152-refinement/poco-rollout.json).

M5.15.2 **CLOSED** pada **0.5.15+66 / skema 78**. Pencairan, pengamatan
saldo dan pencocokan mutasi lulus penerimaan di tiga perangkat. Satu
pembaruan mandiri ke +66/V78 terpasang in-place pada Poco F6 sesudah penutupan.
[Penerimaan M5.15.2](docs/M5152_ACCEPTANCE.md) ·
[Bukti pemasangan](docs/evidence/m5152-audit/poco-rollout.json).

Koreksi pascapenutupan M5.15.1 **CLOSED** pada versi **0.5.15+64 / skema 76**.
[Rincian koreksi dan bukti](docs/M5151_POST_CLOSURE_CORRECTION.md).

M5.15.1 **CLOSED** pada **0.5.15+63 / skema 75**. Pemasukan,
pengeluaran, transfer, kategori dan koreksi jurnal manual lulus penerimaan.
[Penerimaan M5.15.1](docs/M5151_ACCEPTANCE.md).

Koreksi M5.15 **CLOSED** pada **0.5.15+62 / skema 74** memisahkan akun tunai dari
jurnal fisik, mendukung pembukaan saldo akun individual dan memeriksa
kelengkapan jurnal dua arah. [Laporan koreksi](docs/M515_POST_CLOSURE_CORRECTION.md).

**M5.15 CLOSED** pada **0.5.15+61 / skema 73**. Fondasi keuangan
menambahkan posisi awal eksplisit, akun dana, pemetaan metode dan
jurnal sumber dengan ringkasan serta riwayat Pemilik. Bukti penerimaan
dan pembaruan mandiri setelah penutupan dicatat terpisah.
[Laporan M5.15](docs/M515_ACCEPTANCE.md).

M5.14 **CLOSED** pada **0.5.14+60 / skema 72**. Manajemen
Pajak dan Laporan Pajak memakai pewarisan aturan dan mode yang independen,
tanggal lokal toko, pratinjau jadwal dan detail retur historis. Pemungutan
mulai nonaktif di keempat preset. [Laporan dan bukti M5.14](docs/M514_ACCEPTANCE.md).

M5.13.1 **CLOSED**. Milestone ini menyusun delapan kelompok Pengaturan toko dan menambahkan
Pencarian Cepat lokal ID/EN. Editor yang sudah ada dapat dibuka dari
menu atau hasil pencarian. Build koreksi **0.5.13+57 / skema 71**
mencakup 138 pengaturan dengan tujuan yang mengikuti keadaan editor.
Build **0.5.13+58** menambahkan ikon Material pada delapan kelompok,
Tentang SkyBee, dan Zona bahaya.
[Kontrak dan penerimaan M5.13.1](docs/M5131_ACCEPTANCE.md) ·
[Koreksi pascapenutupan](docs/M5131_POST_CLOSURE_CORRECTION.md).

M5.13 **CLOSED**, versi **0.5.13+54 / skema 70**. Metode pembayaran custom,
Campuran multi-instrumen, estimasi biaya transaksi dan biaya admin layanan
telah diverifikasi. Biaya admin diaktifkan terpisah oleh Pemilik.
[Kontrak dan penerimaan M5.13](docs/M513_ACCEPTANCE.md).

Koreksi pascapenutupan M5.13 tersedia pada **0.5.13+55 / skema 71**.
Retur menyimpan metode pengembalian aktual dan referensi pembayaran asal
secara terpisah. Pemilik dapat mencatat biaya penyedia dengan autentikasi
ulang. Laporan dan ekspor memakai **Laba kotor barang setelah estimasi biaya transaksi**.
[Kontrak koreksi dan hasil verifikasi](docs/M513_ACCEPTANCE.md#koreksi-pascapenutupan-m513).

M5.12 **CLOSED**, versi **0.5.12+53 / skema 69**. Pemilik meninjau dan
mengaktifkan **Poin belanja** dan **Tingkatan loyalitas otomatis** secara
independen melalui **Pengaturan toko → Kasir & Pembayaran → Loyalitas
pelanggan**. Kasir dapat menautkan member pada draf, memilih harga per SKU
dan menukar poin sebelum menghitung pembayaran. Metode pembayaran bawaan
tetap digunakan. Paket `.skybee` di Poco F6 lulus pembaruan in-place
serta audit migrasi V68→V69. [Laporan M5.12](docs/M512_FINAL_REPORT.md).

M5.11 **CLOSED**, versi **0.5.11+52 / skema 68**. Paket pengujian mandiri
`.skybee` diperbarui in-place pada Poco F6 dan lulus audit migrasi V67→V68.
Pemilik mengelola satuan di **Pengelolaan → Gudang → Barang → Ubah barang →
Ukuran & kemasan → Multisatuan**. Kasir menambah eceran lewat nama atau
barcode dasar, lalu dapat menambah dus di keranjang melalui **Ubah satuan**.
Impor CSV/XLSX eksternal mendukung pemetaan kolom satuan Indonesia dan Inggris.
[Cakupan dan bukti M5.11](docs/M511_FINAL_REPORT.md).

Kandidat M5.10.1 **0.5.10+51** memakai **skema 67** untuk penjadwalan
cadangan otomatis. Pemilik dan Kasir dapat menunda atau menjalankan jadwal
Drive yang sudah disetujui Pemilik. Pengaturan jadwal tetap di menu Pemilik.
[Panduan backup](docs/BACKUP_RESTORE.md) · [Penerimaan M5.10.1](docs/M5101_FINAL_REPORT.md).

M5.10 harga adaptif tetap **CLOSED**. [Bukti penerimaan M5.10](docs/M510_FINAL_REPORT.md).

Pada M5.9, Pemilik dapat membuka
**Pengelolaan → Gudang → Barang → Lainnya → Impor dan ekspor katalog**.
Hasil transaksi dan riwayat penjualan menyediakan struk digital teks dan PDF.
Lihat [panduan dan hasil penerimaan M5.9](docs/M59_FINAL_REPORT.md)
serta [status proyek](docs/STATUS.md).

M5.3, M5.7.1, M5.7.2, M5.7.3, M5.8 dan M5.9 telah ditutup. Implementasi
M5.9 sudah terintegrasi ke `main`. Soak M5.5 dijeda. Publikasi Play Store
belum dijadwalkan.

## Riwayat checkpoint M5

M5.7.2 ditutup pada **0.5.8+41 / skema 64**. Lihat [laporan penerimaan](docs/M572.md)
dan [arsip artefak uji eksternal](docs/SKYBEE_EXTERNAL_RELEASE.md).

Checkpoint **M5.3 A–H, 0.5.3+13 / skema 37** mencatat pembaruan paket
mandiri di Poco sampai penyiapan pertama dan fixture pilihan 100 barang/50
transaksi. Lihat [laporan H](docs/M53_EXPLORATION_HANDOFF_REPORT.md) dan
[panduan ID/EN](docs/M53_HANDOFF_GUIDE.md).

Source checkpoint M5 historis **0.5.0+7 / schema8**: database Android SQLCipher wajib dengan key instalasi Keystore; printer Bluetooth Classic SPP/ESC-POS, preview/raster/queue; peringatan stok/batch; backup portable terenkripsi, SAF, safety restore; Google Drive opsional appDataFolder dan WorkManager best effort. Kasir tetap offline tanpa akun Google. Tidak ada rename applicationId/signing produksi atau sinkronisasi multi-device. **M6 belum dimulai.**

Hasil dan batas bukti: [M5_TEST_REPORT](docs/M5_TEST_REPORT.md), [implementasi](docs/M5_IMPLEMENTATION_REPORT.md), [temuan/perbaikan](docs/M5_FIXES_AND_VALIDATION.md), [STATUS](docs/STATUS.md), [requirement matrix](docs/REQUIREMENTS.md). Native Realme88 PASS/Windows219 PASS+2 benchmark opt-in SKIP tidak membuktikan Iware paper/OAuth Drive/ARM64 Poco/lintas perangkat; status tersebut tetap terpisah.

Panduan pemeliharaan: [SQLCipher/migration/key](docs/DATABASE_ENCRYPTION_AND_MIGRATION.md), [backup/restore](docs/BACKUP_RESTORE.md), [Google config](docs/GOOGLE_DRIVE_SETUP.md), [printer/kalibrasi](docs/PRINTER_SETUP_AND_CALIBRATION.md), [acceptance Poco](docs/M5_POCO_MANUAL_TEST.md). `pubspec.lock` mematok dependency; lisensi native pada assets/third_party dan halaman atribusi di Pengaturan.

Native integration wajib `tools/test_android.ps1 -DeviceId <confirmed-id> -AndroidSdkRoot <sdk> -TestFiles @('integration_test/<suite>.dart')`; skrip memverifikasi sandbox APK dan memakai --no-uninstall. Untuk artefak manual gunakan PrepareOnly, verifikasi hash/package sebelum direct install-r. Jangan menjalankan bare integration test pada package ordinary atau clear/uninstall untuk memperbaiki data. `flutter analyze`, `flutter test test`, `python tools/audit_localization.py` dan `python tools/audit_pin_crypto.py` merupakan pemeriksaan host. Setelah perubahan ARB, jalankan `flutter gen-l10n` lalu `python tools/audit_localization.py --write` dan simpan keluaran generator. Build ordinary `flutter build apk --release` hanya menghasilkan APK; instalasi operasional bukan bagian tes fixture.

Jalankan `python -m unittest tools.test_audit_localization` untuk regresi
kontrak lokalisasi. Audit standar memeriksa varian dari sumber Dart dan
menjaga ID lama dalam matriks. [Penyempurnaan akhir M5.16.3](docs/M5163_FINAL_REFINEMENT.md).

Pilih **Bandingkan mode operasional** dalam penyiapan toko atau
**Pengaturan toko → Katalog, Stok & Fitur → Mode Operasional** untuk
membuka PDF sesuai bahasa aplikasi. PDF disertakan bersama build.
Regenerasi memakai Flutter dan `reportlab==4.4.10` melalui
`python tools/generate_store_mode_pdf.py`. Gunakan `--check` untuk
memeriksa aset dan salinan Web terhadap default aplikasi.
[Cakupan dan penerimaan](docs/M5164_ACCEPTANCE.md).

Checkpoint berikut dipertahankan sebagai histori tahap sebelum M5.

Checkpoint M4 **0.4.0+6 / skema 7** meliputi laporan seluruh periode,
riwayat, koreksi dengan otorisasi dan rekonsiliasi. Pemeriksaan mencatat
165 uji Windows dan 120 uji Android serta benchmark terpisah pada keduanya.
Pembaruan V6→V7 lulus dengan pemeriksaan buka ulang dan isolasi.
[Keputusan M4](docs/M4-NOTES.md) dan [bukti historis](docs/VALIDATION-M4.md).


Proyek Flutter Android dibuat langsung pada folder utama ini. M1–M2 dipertahankan. **M3 menambahkan kasir/search/scanner keyboard, keranjang persisten, checkout atomik, snapshot harga/HPP, FEFO, piutang/pelunasan, riwayat dasar dan recovery hasil commit.** Development0.3.1+5/schema6. Laporan penuh/pembatalan, printer, backup/Drive, legal/rilis tetap M4–M6. AGENTS.md, START-HERE.md dan SPEC dipertahankan. [Keputusan/file M3](docs/M3-NOTES.md), [hasil aktual/batas pengujian](docs/VALIDATION-M3.md), [status](docs/STATUS.md).

Tambahan sebelum M3: ID/EN langsung tanpa PIN; currency IDR0/USD-MYR-EUR2 terproteksi dan hanya sebelum data keuangan; Money/parser/formatter eksak dan migration V4. [Panduan pemeliharaan](docs/LOCALIZATION-MONEY.md), [kontrak backup](docs/BACKUP-CONTRACT.md), [bukti pemeriksaan](docs/VALIDATION-LOCALIZATION-MONEY.md). Jalankan `flutter gen-l10n` setelah mengubah ARB, jangan mengedit generated localization.

M3.1 menambahkan harga grosir opsional per pcs/pilihan manual di kasir serta input Gudang dus/box dengan exact biaya total dan snapshot penerimaan. [Catatan pemeliharaan M3.1](docs/M31-NOTES.md), [validasi M3.1](docs/VALIDATION-M31.md).

Pemeriksaan ulang data dummy selesai pada lingkup otomatis tersedia:128Windows/84native pass, analyze/format/doctor/debug+release build, fresh DB schema6/FK/integrity, hash-isolation/reopen dan isolated release startup smoke lulus. APK biasa0.3.1+5 dipasang/dibuka pada DB baru. Signing development; full release/OEM/TalkBack/actual restore belum verified. [Bukti terkini](docs/VALIDATION-M31-RECHECK.md), [pembelajaran pengujian](docs/LESSONS-LEARNED.md). Tidak menganggap data dummy sebagai izin umum reset berikutnya.

## Membuka di Android Studio

1. Pasang plugin Flutter/Dart; buka folder yang berisi pubspec.yaml ini, bukan membuat proyek kasir_app lain di dalamnya.
2. Gunakan Flutter stable 3.44.7 dan Dart 3.12.2 (versi yang diperiksa pada mesin ini), Android SDK serta JDK Android Studio. SDK/JDK terdeteksi melalui `flutter doctor -v`.
3. `flutter doctor -v`. Doctor akhir M2 bersih dan seluruh lisensi Android terdeteksi diterima. Bila instalasi lain memperingatkan lisensi, jalankan `flutter doctor --android-licenses`, baca lalu terima yang diperlukan sendiri. Doctor M1 sebelumnya sempat memberi peringatan; bukti lama tetap tersimpan.
4. `flutter pub get`. Commit pubspec.lock untuk versi dependency aplikasi yang dapat direproduksi.
5. Jalankan emulator dari Device Manager atau `flutter emulators --launch Pixel_7` bila AVD tersebut tersedia; sambungkan HP Android jika diperlukan. `flutter devices`, lalu `flutter run -d <device-id>`.

Untuk menemukan, memverifikasi, atau memulihkan APK historis secara mandiri,
ikuti [panduan arsip SkyBee](docs/ARCHIVE_POLICY.md).

Mode utama offline/lokal. Google Drive opsional untuk cadangan. Ruang kerja
Web dan Gudang LAN memiliki alur sendiri. FFI Windows dipakai oleh pengujian.
[Alur lengkap](docs/ALUR_LENGKAP_APLIKASI_SKYBEE.md).

## Dependency yang dipilih

| Dependency | Versi resolved M1/M2 | Alasan |
| --- | --- | --- |
| Flutter / Dart | 3.44.7 / 3.12.2 stable | SDK terpasang, proyek/build/analyze/test diperiksa dengan versi ini |
| [provider](https://pub.dev/packages/provider) | 6.1.5+1 | DI dan lifecycle state layar, Selector untuk subscription sempit |
| [sqflite](https://pub.dev/packages/sqflite) | 2.4.4+1 | SQLite Android, transaksi dan migration; uji plugin Android terpisah |
| [path](https://pub.dev/packages/path) | 1.9.1 | Path database sesuai platform |
| [uuid](https://pub.dev/packages/uuid) | 4.6.0 | UUID v4 internal, tidak mengandalkan timestamp untuk identitas |
| [sqflite_common_ffi](https://pub.dev/packages/sqflite_common_ffi) | 2.4.3 dev | SQL nyata Windows, bukan fake map; native sqlite3 resolved 3.5.2 |
| flutter_test / integration_test / flutter_lints | SDK / SDK / 6.0.0 | Value/controller/widget tests dan sqflite Android regression |
| [cryptography](https://pub.dev/documentation/cryptography/latest/) | 2.9.0 | KDF PIN PBKDF2-HMAC-SHA256 di isolate dan hash idempotensi |
| [timezone](https://pub.dev/packages/timezone) | 0.11.1 | Kalender expiry memakai zona IANA toko, terpisah dari UTC timestamp |
| flutter_localizations / intl | SDK / 0.20.2 | Locale id_ID, termasuk label/tooltip/kontrol bawaan berbahasa Indonesia |

Versi tersebut diterima resolver dan diperiksa pada toolchain saat ini. Paket/SDK yang lebih baru mungkin tersedia; perbarui secara sadar dengan regresi migration, bukan upgrade serentak tanpa bukti.

## Struktur

```text
lib/app/                       composition root dan tema
lib/core/domain/               uang, biaya, quantity, ID, waktu/tanggal
lib/core/pagination/           Page dan helper state paging terbatas
lib/data/database/             koneksi/koordinator, migrasi berurutan dan validasi
lib/data/repositories/         implementasi SQLite dan query parameterized
lib/features/catalog/domain/  Product + repository/filter/cursor
lib/features/sale_history/domain/ SaleTransaction/Item + kontrak riwayat
lib/features/foundation/      startup service/controller dan shell kasir
lib/features/management/      KDF, akses/rate limit, lifecycle dan route/dialog gate
lib/features/inventory/       master/receipt/valuasi/FEFO, gudang/detail/history
lib/features/settings/        pengaturan toko dengan service terproteksi
lib/features/reports/         ringkasan SQL/filter/rincian/reconciliation
lib/features/corrections/     reversal atomik, form PIN/alasan/attestation
test/                         unit/widget dan SQLite FFI nyata
integration_test/             kontrak SQL yang sama pada sqflite Android
docs/                         SPEC, PLAN, STATUS, REQUIREMENTS, arsitektur/skema/bukti
```

## Pemeriksaan

```powershell
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test --reporter expanded
./tools/test_android.ps1 -DeviceId <ID-HP-dikonfirmasi> -AndroidSdkRoot <SDK> -VerifyOperationalDatabase -TestFiles @('integration_test/database_test.dart','integration_test/management_inventory_test.dart','integration_test/management_ui_test.dart')
flutter build apk --debug
```

Ganti device-id sesuai `flutter devices`. SQL/UI integration memakai database fixture terpisah dan menghapusnya sesudah test; tidak menyuntikkan data contoh pada database kasir. Pesan penolakan downgrade/kegagalan index yang sengaja disuntikkan pada test adalah skenario negatif. Bukti aktual ada pada [VALIDATION-M2](docs/VALIDATION-M2.md) dan checkpoint lama [VALIDATION-M1](docs/VALIDATION-M1.md).

Gunakan **Kelola** untuk membuat nama toko/PIN jika belum ada, catat recovery code di luar perangkat, lalu masuk PIN untuk Gudang/Pengaturan. PIN dikunci ulang saat background atau lima menit tidak aktif. Belum ada consent/legal final pada build review ini. Detail batas PIN, presisi, FEFO, reversal dan scope: [M2-NOTES](docs/M2-NOTES.md).

## Panduan perubahan

- [Arsitektur/lifecycle Provider dan pagination](docs/ARCHITECTURE.md). Tambah state sesuai layar/alur, aturan bisnis di service, SQL di repository; jangan membuat AppProvider serba guna.
- [Skema, presisi dan migration](docs/SCHEMA.md). Kolom baru lewat migration versi, fixture upgrade dengan relasi, dan pemeriksaan non-destructive.
- Warna/font di lib/app/theme.dart; format rupiah dan skala biaya di lib/core/domain/value_types.dart. Jangan mengubah skala database yang sudah dipakai tanpa migration.
- Ambang stok default 5, dapat diubah/dinonaktifkan di form barang; warning memakai stok layak jual. Ledger tidak ditimpa ketika master/harga diubah.
- Konfigurasi printer dan Drive dijelaskan pada panduan pemeliharaan di atas. Simpan kredensial melalui mekanisme platform yang berlaku.
- Isi/legal offline, identitas pengembang/kontak/URL, signing release, OAuth/Play Store guide dan regresi rilis masih M6. Opt-out Auto Backup/extraction minimal dipasang M2 sebelum menyimpan verifier PIN; uji transfer OEM/rilis masih pending. Package ID `com.example.kasir_app` dan signing debug adalah development. Belum ada artifact rilis/publikasi ataupun panduan legal final.

Mulai review dari [STATUS](docs/STATUS.md) dan [REQUIREMENTS](docs/REQUIREMENTS.md).


## Pengujian HP yang memisahkan data pengguna

Gunakan `./tools/test_android.ps1 -DeviceId <ID-HP> -AndroidSdkRoot <path-SDK>` setelah pengguna siap. Script memverifikasi package APK fixture, memberi flag isolasi dan --no-uninstall. **Jangan gunakan bare flutter test integration_test pada package operasional:** Flutter default-uninstall. Lihat [insiden M3.1](docs/INCIDENT-M31-ANDROID-TEST.md); data dummy lama tidak ditemukan dan tidak dipulihkan. Pengguna kemudian mengotorisasi fresh DB pada tindak lanjut M3.1; M4 mempertahankan baseline tersebut tanpa reset. Izin reset lama bukan izin umum reset berikutnya.


[Referensi pembelajaran dan runbook](docs/LESSONS-LEARNED.md) harus dibaca sebelum pengujian Android. Pengguna mengizinkan reset DB dummy pada tindak lanjut M3.1, belum data penting sampai M6 selesai. Reset explicit via tools/reset_dummy_android_db.ps1 -ConfirmDummyData, tidak merupakan cleanup rutin. TestAndroid -VerifyOperationalDatabase memeriksa hash DB ordinary quiescent sebelum/sesudah suite; membutuhkan debug app dan perangkat idle yang diizinkan.
