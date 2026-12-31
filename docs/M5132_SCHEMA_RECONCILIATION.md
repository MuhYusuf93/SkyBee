# Rekonsiliasi skema M5.13.2 · CLOSED

| Jalur | Versi | Skema | Sumber |
| --- | --- | --- | --- |
| Basis bersama | `0.5.17+91` | V92 | `e597738b8e039cfa9a5125b0239135477f1049c1` |
| Rilis pendahulu Pemilik/Gudang | `0.5.17+92` | V93 resmi | `4684f6a167dd3ba51fd9eb4279b7fe61e6cf0f03` |
| Kandidat foto historis | `0.5.17+92` | 93 eksperimental, hanya foto | `5fbcb7dc4c7f3d082b6f0a3dc43268968df84e57` |
| Rilis rekonsiliasi | `0.5.17+93` | V94 | Sumber aplikasi `a0b5c3ed2b4aa03fe0e601437a5162f632c38ddb` |

Merge maju membawa seluruh riwayat rilis PIN ke cabang kandidat. Migrasi V93
rilis dipertahankan persis. V94 menambah `store_settings.product_photos_enabled`
dengan bawaan `0` dan `product_photos`. Pembukaan basis data memeriksa bentuk
tabel dan kolom sebelum menafsirkan nomor skema. Salinan arsip Android dan Web
diperiksa sebelum dimigrasikan atau dipromosikan. V93 eksperimental dan
bentuk campuran ditolak. Bukti dan APK historis tetap memakai identitas asal.
Nomor build `+93` belum dipakai oleh 30 cabang remote yang diperiksa.

## Kontrak migrasi dan pemulihan

- Upgrade lokal V93 → V94 mempertahankan identitas pemasangan, kedua PIN,
  revisi dan pilihan akses. V92 mengikuti urutan V93 lalu V94.
- Arsip Android V93 resmi tanpa deklarasi foto dipulihkan sebagai data bisnis
  dengan foto Mati. Mulai V94, manifest terautentikasi harus menyatakan
  `included` atau `excluded`, dan daftar file harus sesuai. Cadangan manual
  Aman dan Sederhana tetap dapat menyertakan foto. Cadangan otomatis tetap
  menggunakan data bisnis. Arsip yang menyertakan foto diperiksa terhadap
  generasi, ukuran, hash dan dimensi master. Thumbnail diturunkan saat dipakai.
- Restore Android dan Web membersihkan kebijakan akses tanpa PIN dari
  pemasangan sumber. Kedua PIN dan hak masing-masing peran tetap berlaku.
  Web dan LAN memakai permukaan dan kontrak foto yang sudah ditetapkan.
- APK lama yang diperiksa adalah kandidat foto rilis operasional historis
  dengan SHA-256 `d2aed0a94ae2e5410021e8f5b9baf1505ff409f8bf9fa3e3e553ad9e5ad012a6`.
  Hash salinan lokal cocok dengan bukti historis.
  [Bukti APK historis](evidence/m5132-production/android-refinement-release.json).

## Verifikasi terarah

| Target | Status |
| --- | --- |
| Windows | **Lulus.** 42 kasus unik dan satu skip deklaratif. Jalur fresh, V92 → V94, V93 → V94, pembukaan ulang, integritas, bentuk foto historis/mixed, PIN, manifest, onboarding, foto dan validasi bisnis. Dua kasus melewati timeout standar pada run pertama lalu lulus dalam uji terarah berurutan. [Bukti host](evidence/m5132-lineage/host.json). |
| Chromium | **Lulus.** Workspace lokal terisolasi membuat arsip dari skema resmi V93, memulihkan ke V94, lalu membuka ulang melalui reload. PIN dan data barang cocok, kebijakan lokal kosong, serta pengaturan foto tetap absen di Web. [Bukti Web](evidence/m5132-lineage/web.json). |
| Poco F6 | **Lulus satu kampanye.** Fixture SQLCipher V93 berisi dua PIN, kedua pilihan akses aktif, dan stok. Semua sidik jari tabel awal yang relevan, preferensi, dan pilihan akses cocok setelah upgrade. Arsip dari basis data fixture V93 resmi dipulihkan ke V94. Kedua PIN, stok dan kondisi foto Mati terverifikasi. V94 lulus restore Aman, Sederhana dan arsip tanpa foto, derivasi thumbnail, penolakan input rusak, serta checkout dengan master atau placeholder. [Bukti Poco](evidence/m5132-lineage/poco.json). |
| Realme C11 | **Lulus satu kampanye** setelah ADB tersedia. Migrasi, default OFF, pilihan akses per peran, penolakan aksi sensitif, restore V93 dan kedua mode V94, checkout dan integritas aset lulus. UID dan 8.279 file fixture awal cocok. Paket operasional dan mandiri absen. [Bukti Realme](evidence/m5132-lineage/realme.json). |
| DV8910 (hardware) / AX810 (reported model) / DV8947-KIX (reported device) — Android 11 | **Lulus satu kampanye** pada `192.168.0.102:5555`. Migrasi, default OFF, pilihan akses per peran, penolakan aksi sensitif, restore V93 dan kedua mode V94, checkout dan integritas aset lulus. UID dan 10.312 file fixture awal cocok. Paket operasional dan mandiri absen. Proses Onvifer dan keadaan daya tetap teramati. [Bukti DV8910](evidence/m5132-lineage/dv.json). |

Kedua APK lokal memakai `0.5.17+93`, tiga ABI, tanda tangan yang cocok,
dan alignment 16 KiB. Tabel lama dihitung dari snapshot skema. Arsip fixture
V93 dibuat dengan writer kandidat yang membuka basis data pada skema resmi
rilis, tanpa memakai basis data atau cadangan pengguna. Uji negatif host
membuktikan penolakan bentuk V93 eksperimental serta pelestarian byte sebelum
migrasi. Uji manifest menolak metadata foto V93 sebelum inspeksi basis data.
[Identitas build dan SHA-256](evidence/m5132-lineage/builds.json).

Formatter, `flutter analyze`, dan audit 4.012 pesan ID/EN lulus. Putaran
analisis awal menemukan kurung kurawal yang kurang pada asersi fixture Web.
Koreksi gaya itu mempertahankan perilaku fixture yang lulus di Chromium.

Poco F6 menerima APK integrasi `+93` secara in-place setelah identitas dan
sertifikat diverifikasi. APK integrasi `+93` tetap terpasang untuk menghindari
downgrade. UID fixture dan 3.578 sidik jari berkas awal cocok. Pada paket
operasional dan `.skybee`, versi, SHA-256 APK, UID serta 6 dan 178 sidik jari
berkas yang diperiksa cocok sebelum dan sesudah uji. `.skybee` `+92` dibuka
kembali setelah audit atas persetujuan Pemilik. APK historis tetap tersimpan.

## Kepatuhan UI/UX

Kontrol akses dan foto memakai desain serta perilaku yang sudah diverifikasi.
Perubahan antarmuka terbatas pada pesan skema tidak kompatibel dalam ID/EN
di jalur buka dan restore. Render perangkat untuk pesan penolakan belum diuji
secara terpisah. Gerbang visual foto, kualitas, arsip besar dan
performa memakai bukti historis sesuai cakupannya.

Rekonsiliasi menggunakan [penilaian historis E07 yang disetujui](M5132_ACCEPTANCE.md).
Finalisasi menambah satu verifikasi native per perangkat yang sebelumnya
belum tersedia. Kedua fixture selesai tanpa retry. Perubahan fixture
memeriksa penolakan akses Pemilik bagi Gudang dan penolakan perubahan
kebijakan PIN tanpa autentikasi baru. Formatter dan analisis terarah lulus.
Build mandiri `+93` lulus pemeriksaan paket, sertifikat, tiga ABI dan
alignment 16 KiB. Poco F6 menerima satu update in-place setelah penutupan
resmi dan checkpoint terenkripsi. Migrasi V93→V94 mempertahankan 264 tabel,
kebijakan akses, tampilan dan UID, lalu startup Kasir serta audit integritas
lulus. [Bukti rollout](evidence/m5132-lineage/poco-rollout.json).
