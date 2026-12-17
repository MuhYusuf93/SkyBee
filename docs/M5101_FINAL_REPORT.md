# M5.10.1 · Penjadwalan cadangan otomatis

Kandidat **0.5.10+51 / skema 67**, dengan baseline M5.10
**0.5.10+50 / skema 66** pada commit `b05a936b`. M5.10.1 **CLOSED**
pada 17 Desember 2026 di `main`. M5.10 tetap **CLOSED**.

## Matriks penerimaan

| ID | Keputusan dan perilaku | Jalur pemeriksaan |
|---|---|---|
| B01 | Dialog jatuh tempo muncul satu kali tiap kesempatan pada beranda aman Pemilik atau Kasir, dengan waktu zona toko. | Widget ID/EN, layar kecil, font besar, tema terang/gelap. |
| B02 | Kedua peran boleh **Cadangkan sekarang** atau **Tunda 1 jam** tanpa PIN untuk jadwal yang sudah mendapat consent Pemilik. Back atau tutup menunda dan menampilkan waktu akhir. | Aksi bersama dan penolakan konfigurasi tanpa sesi Pemilik. |
| B03 | Deadline bawaan tiga jam dari target awal. Pemilik dapat mengganti target dan batas 1–3 jam. | Simulasi 21.00, 22.00, 23.00, 00.00 dan perubahan zona. |
| B04 | Pada 23.30, pilihan tunda mengikuti deadline 00.00. Dialog yang masih terbuka kehilangan pilihan tunda saat deadline lewat. | Waktu simulasi, aksi dari dialog lama, widget melewati deadline. |
| B05 | Setelah pintu checkout aktif tersedia, backup mengikuti antrean lease database. Snapshot, checkout dan mutasi host LAN memakai koordinasi yang sama. | Dua checkout dengan snapshot di antaranya, idempotensi dan rekonsiliasi transaksi. |
| B06 | Jadwal, penundaan, permintaan eksekusi dan deadline memakai satu baris persisten. Jam mundur pada boot yang sama memakai waktu monoton. Target terlewat tetap kedaluwarsa walau perangkat baru aktif setelah jadwal hari berikutnya. | Buka ulang database, simulasi boot dan jam mundur, target terlewat lintas hari, migrasi V66→V67. |
| B07 | Worker memakai constraint jaringan dan state yang sama dengan UI. Klaim lintas engine melindungi dari backup ganda. Upload terverifikasi ke akun Drive tujuan dapat memenuhi jadwal. | Worker saat foreground, saat snooze dan saat deadline, klaim ganda, akun berbeda, retry dan kegagalan penyimpanan. |
| B08 | Banner menunjukkan snapshot serta penyelesaian arsip. Checkout menampilkan status tunggu selama lease sumber dan dapat berlanjut setelah lease dilepas. | Gate snapshot dan penyelesaian arsip, transaksi yang mengantre. |
| B09 | Pemilik mengelola mode, jadwal, batas tunda, consent dan status otomatis. Format, enkripsi, fingerprint, verifikasi, pemulihan dan kebijakan retry tetap berlaku. | Regresi terfokus atas backup Drive/lokal, consent, pemulihan, SQLCipher, arsip dan retensi. |
| B10 | Pengujian berfokus pada scheduler, backup, migrasi, dan checkout. | Bukti performa dan kampanye fitur terdahulu dirujuk di bawah. |

## Batas operasional

Deadline mengakhiri hak tunda. WorkManager tetap mengikuti kebijakan OS,
konektivitas, kesiapan aplikasi, consent dan penyimpanan. Simulasi restart
dan jalur native terkontrol tidak menetapkan ketepatan waktu Android saat
Doze, force-stop atau penundaan OEM. Transport Drive fixture menggunakan
hasil sintetis, dengan pembuatan serta autentikasi arsip SQLCipher yang
nyata. Bukti upload Drive terdahulu dicatat pada [penerimaan M5](M5_FINAL_REPORT_20261019.md).

Penerimaan M5.10 pada Realme C11 tetap menggunakan batas lease khusus
7 detik (101 produk) dan 20 detik (10.001 produk). Ambang checkout,
pencarian, dan penetapan harga biasa tetap berlaku. Skenario stres dan
kampanye fitur M5.10 tidak diulang. [Penerimaan M5.10](M510_FINAL_REPORT.md).

## Hasil verifikasi

- **Host.** 10 tes baru untuk scheduler dan widget, 98 tes regresi terarah
  untuk runtime, retry, otorisasi dan transport Drive, retensi, checkout,
  pengaturan, serta pemilih pemulihan. Sembilan tes runtime dan retry
  juga lulus pada pengujian fokus. Widget lulus dalam Bahasa Indonesia dan
  Inggris pada 320 × 480 dengan skala teks 1,8 dan tema terang/gelap.
- **Android terisolasi.** Realme C11 dan DV lulus uji dua instance
  scheduler dengan gate Android dan database SQLCipher. Arsip Aman
  memuat transaksi sebelum snapshot. Checkout yang masuk selama snapshot
  berhasil setelah lease dilepas dan pengiriman ulang mengembalikan ID
  penjualan yang sama. Arsip Sederhana lulus autentikasi dan pemeriksaan
  pratinjau pemulihan. Kedua perangkat mencatat nol ANR pada run tersebut.
  APK fixture terdahulu, UID dan sidik jari berkas baseline dipulihkan.
  Realme C11 juga lulus dengan kode kandidat yang membawa target
  kedaluwarsa melintasi target kalender hari berikutnya.
- **Build final.** Formatter dan `flutter analyze` lulus. Paket operasional
  `com.example.kasir_app` dan paket pengujian mandiri
  `com.example.kasir_app.skybee` terverifikasi sebagai `0.5.10+51`,
  dengan ABI arm64-v8a, armeabi-v7a dan x86_64 serta alignment 16 KiB.

## Rollout Poco F6

Commit penutupan `d224d9df966652a20708e80eb5c06baef1797349` terverifikasi
di `origin/main` sebelum pemasangan. Paket
`com.example.kasir_app.skybee` diperbarui in-place dari +50 ke +51.
Sertifikat, UID, checksum APK terpasang dan sidik jari 106 berkas privat
yang dilindungi cocok sebelum startup. Kasir tampil setelah startup.
Audit migrasi V66→V67 mencocokkan seluruh fakta lama pada 139 tabel,
foreign key valid dan `quick_check` menghasilkan `ok`.

SHA-256 APK terpasang
`c1d9a9c1394a1ee2317447e2d56932909d68ff9241c3467a1e6bb16fbfa62527`.
