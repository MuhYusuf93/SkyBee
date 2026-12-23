# Penyempurnaan terarah M5.15.5 · OPEN

Dasar `0d4cd6c` pada `main`. Penerimaan awal M5.15.5 tercatat terpisah
pada versi `0.5.15+71 / V82`. Kandidat penyempurnaan `0.5.15+72 / V82`
memakai skema yang sama. Bukti awal tersedia di [penerimaan M5.15.5](M5155_ACCEPTANCE.md).

| Bagian | Cakupan dan keadaan |
| --- | --- |
| 9.1 | Gunakan versi kesepakatan dan revisi profil yang tercatat untuk hak historis. Periode harus berakhir sebelum hari lokal arsip atau perubahan peran terkait. Pemilik meninjau dan mengonfirmasi hak tersebut secara eksplisit. Verifikasi masih berjalan. |
| 9.2 | Kontrak restore membandingkan identitas serta satuan minor alokasi manual dengan perintah asli. Kasus sintetis mengubah jumlah per peserta atau mengganti identitas sambil mempertahankan total. Verifikasi penolakan sebelum promosi masih berjalan. |
| 9.3 | Status peserta saat ini menyaring rincian. Total dan grafik usaha tetap memakai seluruh peserta pada cutoff. Laporan individual memakai peserta yang dipilih. Verifikasi UI, PDF dan CSV masih berjalan. |
| 9.4 | Skenario laci fisik aktif dan nonaktif serta Kasir/Gudang belum dinyatakan lulus. |

## Gerbang penyelesaian

| Lingkungan | Keadaan |
| --- | --- |
| Windows dan analisis statis | Empat uji terarah lulus, termasuk reproduksi perbaikan 9.1 serta penolakan perubahan jumlah/identitas dengan total tetap di 9.2. Uji gabungan tambahan sedang berjalan. Analisis awal menghasilkan dua temuan gaya yang sudah diperbaiki dan perlu diperiksa ulang. |
| Chromium terisolasi | Menunggu pengujian perilaku bersama dan restore. |
| DV8910 / AX810 / DV8947-KIX | Terdeteksi pada pemeriksaan awal. Uji kandidat belum dijalankan. |
| Realme C11 | Terdeteksi pada pemeriksaan awal. Uji kandidat belum dijalankan. |
| Poco F6 | Terdeteksi. Paket mandiri melaporkan `0.5.15+71`. Uji kandidat belum dijalankan. |
| Mandiri Poco F6 | Pemasangan final menunggu penutupan. |

## Checkpoint pelanjutan

Cabang `codex/m5155-targeted-refinement`, berdasarkan `main` pada
`0d4cd6c`. Batas penggunaan lima jam tersisa sekitar 3% saat checkpoint.
`main` masih memuat penutupan awal dan pemasangan versi +71. Belum ada
pemasangan mandiri +72 atau promosi kandidat.

- Reproduksi pada baseline terpisah mengembalikan `investorDependency`
  sesudah peserta diarsipkan dan menerima korupsi manual yang mengubah
  bagian per peserta dengan jumlah total tetap. Log lokal `build/m5155-refinement/baseline-reproduction.log`.
- Empat uji Windows lulus pada verifikasi awal dengan perintah
  `flutter test --no-pub test/m5155_refinement_test.dart test/m5155_investor_test.dart`.
  Log `build/m5155-refinement/host.log`. Uji baru bernama `historical settlement, archive staging validation, drawer and roles`
  dijalankan terpisah. Baca `build/m5155-refinement/host-combined.log`
  untuk hasil terminal sebelum menyatakan lulus.
- Susun ulang APK integrasi sebelum menguji perangkat. APK yang sudah
  disiapkan di `build/m5155-refinement/integration.apk` mendahului koreksi
  penyiapan peran Gudang pada fixture. Gunakan `tools/test_android.ps1`
  dengan `-PrepareOnly -BuildMode profile`, target
  `integration_test/m5155_refinement_test.dart`, definisi
  `SKYBEE_REFINEMENT_FIXTURE` dengan angka 10 digit baru dan
  `KASIR_FIXTURE_BACKGROUND_PAUSED=true`. Jalankan runner ADB in-place
  terisolasi `tools/run_m510_android.py` dengan versi 72, nama versi
  `0.5.15`, penanda `M5155R_RESULT` dan `--require-inactive-protected`.
  Pemilik telah mengonfirmasi force-stop Poco F6 untuk pengujian ini.
- Entrypoint Chromium `integration_test/m5155_refinement_web_flow.dart`
  memakai `SKYBEE_REFINEMENT_WEB=true` dan atribut hasil
  `data-m5155r-result`. Bangun ke direktori sementara dan gunakan origin
  lokal serta profil Chromium baru. `build/m5155/verify-web.mjs` dapat
  dipakai sebagai pola runner. Verifikasi PDF/CSV asli pada perangkat,
  termasuk isi dan privasi, serta cek pemulihan sebelum menutup pekerjaan.
- Tinjau ulang analisis dan skenario gabungan, perbaiki kegagalan yang
  ditemukan, lalu lengkapi laporan hasil, spesifikasi, rencana, matriks
  dan alur aplikasi. Gerbang Chromium, ketiga perangkat, verifikasi APK
  mandiri, penutupan dan pemasangan final masih terbuka.
