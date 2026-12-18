# Checkpoint M5.13.1 · 19 Desember 2026

Pemilik melaporkan sisa batas penggunaan 5 jam sekitar 3%. Kandidat
**0.5.13+56 / skema 71** disimpan pada cabang lokal
`codex/m5131-settings`. Titik awal `main` dan GitHub keduanya
`e991bec97bf4fdaacef9314a6b529e9c6659d5ab`. Tidak ada perubahan skema.
Pemasangan mandiri +56 pada Poco belum dilakukan dan M5.13.1 belum ditutup.

Catatan ini mempertahankan titik interupsi pertama. Bukti setelah
dilanjutkan ada di [laporan penerimaan](M5131_ACCEPTANCE.md).

## Bukti saat checkpoint

- Pemeriksaan host D-07 hierarki dan pengulangan dropdown mata uang lulus
  dua tes. Enam tes `m5131_settings_widgets_test.dart` dan
  `m5131_settings_search_index_test.dart` lulus, termasuk 320 px/2×,
  draf inline, kembali dari editor, autentikasi, footer CAS dan kata kunci.
- APK fixture profil +56 terverifikasi tiga ABI dan 16 KiB.
  Realme lulus Backup Aman/Sederhana dan UI, 42 sampel, indeks p95 3,530 ms,
  input ke hasil p95 79,230 ms. Bukti `build/m5131/settings-devices/realme-fixture.json`.
- Poco lulus UI dan kedua mode backup, p95 indeks 0,405 ms dan p95 hasil
  43,360 ms. Runner mencatat satu perubahan database paket `.skybee`
  dengan PID aktif yang sama dan baseline ordinary cocok. Ini bukan
  kelulusan isolasi lengkap. Bukti `build/m5131/settings-devices/poco-fixture.json`.
- DV8910 terhubung saat satu pemeriksaan aktual. Runner profil di
  `build/m5131/settings-devices/`, sesi 70527 menunggu hasil terakhir.
  Lihat berkas hasil lokal sebelum mempertimbangkan operasi ADB tambahan.
- Profil Realme untuk Quick/Global Deep dan checkout memakai workload
  M5.11/M5.13. Runner sudah berjalan pada sesi 33803 dengan keluaran
  `build/m5131/regression-realme/`. Nilai performa belum dicatat.
- Fixture Web pertama gagal karena toko sintetis dari configure dasar belum
  memiliki baris identitas arsip. Fixture diperbaiki dengan menginisialisasi
  preferensi peringatan melalui layanan resmi. Rerun Chrome masih pending.
- APK mandiri +56 sudah lulus identitas, sertifikat, tiga ABI dan 16 KiB
  di `build/m5131/skybee-identity.json`. Build APK ordinary sesi 45003.
  Sesi analyzer 52827 belum dikumpulkan saat checkpoint. Semua artefak
  besar tetap lokal di `build/m5131/`.

## Lanjut

1. Ambil hasil yang sudah selesai dari sesi dan berkas di atas. Jangan
   menjalankan ulang DV8910 hanya untuk pengecekan ketersediaan.
2. Dari root proyek jalankan `flutter analyze --no-pub` jika hasil analyzer
   belum jelas, lalu formatter dan suite pembayaran/retur, settings,
   receipt content, profil serta `test/skybee_background_additive_test.dart`.
3. Ulangi Web dengan
   `flutter build web --no-web-resources-cdn --no-wasm-dry-run --target integration_test/m5131_web_flow.dart --dart-define=KASIR_M5131_WEB_FIXTURE=true --output build/m5131/web-fixture`.
   Jalankan `node build/m513-check-web.mjs build/m5131/web-fixture build/m5131/web-fixture-evidence fixture`.
   Build entrypoint biasa untuk pemeriksaan startup Chrome tersendiri.
4. Selesaikan perbandingan isolasi Poco dengan fixture yang sama dan
   `tools/run_m510_android.py --require-inactive-protected --retain-candidate`.
   Pakai periode saat paket mandiri tidak aktif. Jangan mengganggu sesi
   toko aktif. Bandingkan artefak dan baseline sesuai AGENTS.md.
5. Setelah gerbang lulus, gunakan APK mandiri bertanda
   `KASIR_SKYBEE_AUDIT_CURRENT_BUILD=true`, verifikasi APK +55 yang
   terpasang serta sertifikat; pasang in-place +56 pada Poco. Proof
   startup yang baru adalah `databases/skybee-startup-0.5.13+56.json`,
   V71→V71. Adaptasi runner lokal sebelumnya
   `build/m513-fix/checkpoint_skybee_rollout.py`. Verifikasi UID, SHA,
   sidik jari sebelum startup, FK, quick_check, dan ordinary.
6. Catat hasil H/S/R, gap, verifikasi pemasangan dan histori. Penyelesaian
   GitHub `main` dilakukan setelah verifikasi. Jangan memulai M5.13.2.
