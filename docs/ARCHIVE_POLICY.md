# Arsip APK hibrida dan pengembangan mandiri SkyBee

Gunakan [katalog APK](APK_ARCHIVE_CATALOG.json) dan
[indeks artefak](MILESTONE_ARTIFACT_INDEX.md) untuk mencari versi, hash,
tujuan pemulihan, atau pengujian yang memerlukan APK historis. Katalog Git
menampilkan metadata yang telah disaring dan status terakhir saat ekspor.
Manifest privat dan jurnal adalah rujukan lengkap. Status cloud mencatat
waktu verifikasi terakhir. Ketersediaan MEGA saat ini diperiksa oleh Pemilik.

## Retensi

| Tingkat | Kebijakan |
| --- | --- |
| T0 | Pertahankan source, Git, bukti pengujian, fixture unik penting, konfigurasi, manifest dan alat pemulihan secara lokal. |
| T1 | Pertahankan APK aktif, versi diterima, rollback, baseline migrasi yang akan dipakai, dan artefak investigasi terbuka secara lokal. |
| T2 | APK historis yang belum diperlukan boleh dipindahkan ke MEGA setelah pemeriksaan isi, verifikasi byte dan persetujuan batch. |
| T3 | Pertahankan satu objek per SHA-256 jika kompatibel dengan penggunaan, cadangan independen dan jalur pemulihan. Lima blob CAS lama tetap lokal pada pelaksanaan ini. |
| T4 | Bersihkan hanya cache yang diketahui bisa dibuat kembali, setelah memeriksa proses, identitas berkas, dan perlindungan artefak. |

Pilih tingkat perlindungan tertinggi jika satu SHA-256 mempunyai beberapa
peran. Gunakan SHA-256 penuh dan panjang byte untuk identitas APK. APK hasil
rebuild dapat mendukung uji fungsional. Uji yang memerlukan binary historis
mensyaratkan byte yang sama. Perhitungan ruang fisik menghitung satu alokasi
per identitas NTFS dan memperhitungkan seluruh hard link.

## Lokasi, prasyarat, dan pencarian offline

Checkout memuat `lib/`, `pubspec.lock`, `docs/SPEC.md`, `docs/STATUS.md`,
`docs/evidence/`, dan tooling. Git menyimpan branch dan riwayat source.
Di folder induk checkout, `SkyBee-Preservasi-Lokal/APK-Archive` menyimpan
blob asli, `manifests/records/`, indeks CAS, `tools/`, dan `transactions/`.
`manifests/hybrid-availability.json` menambahkan root alias privat, batch,
status lokasi, serta ledger salinan sementara, tanpa mengubah skema 1 dari
catatan lama. Python standar 3.11+ diperlukan untuk tooling Windows/NTFS.
JSON, CSV, dan Markdown juga dapat dibaca langsung di komputer lain.

Dari checkout, jalankan PowerShell ini dengan lokasi aktual.

```powershell
$archive = (Resolve-Path -LiteralPath '..\SkyBee-Preservasi-Lokal\APK-Archive').Path
py -B .\tools\hybrid_apk_archive.py --archive $archive --help
py -B .\tools\hybrid_apk_archive.py --archive $archive find --milestone M5.15.2
py -B .\tools\hybrid_apk_archive.py --archive $archive find --version 91 --role accepted-release
py -B .\tools\hybrid_apk_archive.py --archive $archive find --path build/m5173/native-legacy/dv/dv-prior.apk
py -B .\tools\hybrid_apk_archive.py --archive $archive prepare --milestone M5.13.2
py -B .\tools\hybrid_apk_archive.py --archive $archive export --format csv
```

`find` menampilkan path absolut dan locator privat bila ada. Bagikan hanya
keluaran `export` yang telah ditinjau. Root alias `main` diarahkan ke
checkout utama. `photo-experiment` menunjuk worktree eksperimen Pemilik.
Gabungkan root alias dengan path relatif dari katalog untuk menemukan
tujuan. Setelah memindahkan root, pakai `relocate <alias> <direktori-baru>`
sesudah transaksi selesai. Perintah memverifikasi kembali file yang wajib
lokal. Untuk mapping CAS lama yang menyimpan lokasi asal absolut, gunakan
`restore --sha <SHA256> --to <tujuan-baru>` dari alat lama atau hibrida
setelah memeriksa catatan versi. Cadangkan manifest, indeks, jurnal dan
tooling secara independen. CAS lama dapat membentuk kembali indeks dari
catatan immutable. Salinan manifest hibrida tetap diperlukan untuk riwayat
cloud, persetujuan dan lokasi privat.

## Upload, verifikasi, dan pelepasan lokal

1. Tinjau satu objek pada satu waktu. Rekam hash, panjang, root, path,
   tingkat, peran, asosiasi bukti, status privasi, dan whitelist. `enroll`
   membaca JSON privat yang disiapkan dari audit. `plan <batch> --sha <hash>`
   memvalidasi file ignored di `build/`, membaca identitas NTFS dan memberi
   lokasi MEGA, sumber upload, dan path staging yang tepat. Cek ruang
   cloud, kuota transfer dan ruang staging sebelum membuat batch.
2. Pemilik mengunggah manual ke folder privat MEGA sesuai locator. Gunakan
   nama kanonis `<sha256>.apk`. Setelah upload, unduh file dari MEGA ke
   lokasi staging yang tercetak. Gunakan folder di luar sinkronisasi dan
   simpan sumber lokal. Jalankan `Get-FileHash -LiteralPath <unduhan>
   -Algorithm SHA256` bila ingin memeriksa secara manual.
3. Jalankan `verify-download <batch>`. Alat membandingkan SHA-256, ukuran,
   dan identitas independen hasil unduhan dengan sumber. Uji pemulihan ke
   tujuan baru dari unduhan yang sama sebelum melepas sumber. Pemilik
   menyetujui whitelist batch. `release <batch> --approve <batch>`
   memeriksa ulang hash, identitas, proteksi, proses dan handle NTFS.
4. Setelah batch `committed`, `discard-download <batch>` dapat membuang
   unduhan verifikasi yang identitasnya masih cocok. Ukur ruang bebas
   dan ekspor kembali katalog. `cloud-unavailable --sha <hash>` menahan
   pelepasan bila Pemilik kehilangan akses atau melihat masalah integritas.

MEGA bisa menjadi satu-satunya salinan yang diketahui untuk objek
cloud-only. Kehilangan akun, kuota, atau objek dapat menghambat pemulihan.
Pertahankan cadangan independen untuk artefak yang tidak dapat diganti.
MEGA dikelola manual oleh Pemilik. APK SkyBee berjalan tanpa MEGA dan
tooling ini. Simpan kata sandi, link berbagi, nama akun, APK, audit mentah,
recovery sheet, signing key, dan locator privat di luar GitHub.

## Restore dan melanjutkan sesi

1. Cari hash atau path, lalu pilih versi dan tujuan. Untuk cloud-only,
   temukan folder cloud privat dari `find`, unduh ke staging batch, dan
   jalankan `restore --sha <hash> --to <APK-absolut> --download <unduhan>
   --dry-run`. Gunakan tujuan alternatif bila isi yang berbeda sudah ada.
   Tujuan harus mempunyai folder induk. Untuk objek CAS lokal, hilangkan
   `--download`. CLI lama masih dapat memulihkan lima blob lokal.
2. Untuk pemulihan aktual objek hibrida, hilangkan `--dry-run` dan
   tambahkan `--session <id-sesi>`. Salinan yang selesai berstatus dipegang
   untuk sesi tersebut. Sesudah konsumen selesai dan bukti tersimpan,
   `discard-restore --to <APK-absolut> --session <id-sesi>` memeriksa
   kepemilikan, hash, tautan, proses dan verifikasi cloud sebelum pelepasan.
3. Setelah interupsi gunakan `reconcile`. Status `planned` menunggu
   unduhan, `verified` menunggu persetujuan pelepasan, dan `releasing`
   memerlukan rekonsiliasi sebelum dilanjutkan dengan batch yang sama.
   Rekonsiliasi menutup intent yang terbukti dan melepas stage sementara
   milik transaksi. Konflik atau identitas stage yang tidak diketahui
   memerlukan pemeriksaan. `committed` berarti whitelist selesai.

## Pekerjaan berikutnya dan pemantauan

Saat merencanakan pekerjaan, periksa daftar artefak pada instruksi Pemilik
dan cocokkan hash dengan manifest serta filesystem. Kelompokkan hanya
unduhan yang diperlukan. Bukti aplikasi pada DV8910, Realme C11 dan Poco
F6 tetap mengikuti AGENTS.md. Untuk pengembangan tanpa AI, buka checkout
dengan [petunjuk toolchain dan build](../README.md#membuka-di-android-studio).
Gunakan Flutter 3.44.7, Dart 3.12.2 serta konfigurasi SDK/JDK proyek,
`flutter pub get` dan `flutter build apk --release` sesuai kebutuhan.

`Get-PSDrive C | Select-Object Used,Free` menunjukkan kapasitas yang
dipakai dan ruang bebas volume. Pantau pertumbuhan setelah penutupan kerja.

| Ruang bebas | Tindakan |
| --- | --- |
| ≥100 GB | Pengembangan normal. |
| 50 hingga <100 GB | Pantau pertumbuhan pada penutupan pekerjaan. |
| 25 hingga <50 GB | Identifikasi cache dan kandidat arsip yang aman. |
| 10 hingga <25 GB | Tinjau kebutuhan ruang operasi besar. |
| 1 hingga <10 GB | Beri tahu Pemilik dan rencanakan tindakan berdasarkan penggunaan puncak. |
| <1 GB | Dahulukan penyelamatan kecil yang aman dan tunda penulisan besar. |

Pedoman ini tidak menetapkan batas ukuran/jumlah artefak, penghapusan
otomatis, atau kebijakan berbasis umur. Setelah perubahan status penting,
ekspor ulang JSON dan CSV, tinjau sanitasi, jalankan tes tooling dan simpan
snapshot Git agar persiapan pekerjaan bisa dilakukan offline atau dari GitHub.
