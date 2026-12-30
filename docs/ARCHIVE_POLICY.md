# Arsip APK hibrida dan pengembangan mandiri SkyBee

Gunakan [katalog APK](APK_ARCHIVE_CATALOG.json) dan
[indeks artefak](MILESTONE_ARTIFACT_INDEX.md) untuk mencari versi, hash,
tujuan pemulihan, atau pengujian yang memerlukan APK historis. Katalog Git
menampilkan metadata yang telah disaring dan status terakhir saat ekspor.
Manifest privat dan jurnal adalah rujukan lengkap. Dropbox adalah penyedia
utama. Lokasi MEGA yang telah diverifikasi tetap tercatat sebagai arsip
lama independen. Status cloud mencatat waktu verifikasi terakhir.

## Retensi

| Tingkat | Kebijakan |
| --- | --- |
| T0 | Pertahankan source, Git, bukti pengujian, fixture unik penting, konfigurasi, manifest dan alat pemulihan secara lokal. |
| T1 | Pertahankan APK aktif, versi diterima, rollback, baseline migrasi yang akan dipakai, dan artefak investigasi terbuka secara lokal. |
| T2 | APK historis yang belum diperlukan boleh dilepas dari checkout setelah pemeriksaan isi, round-trip Dropbox dan verifikasi online-only. |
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
`manifests/hybrid-availability.json` menyimpan root alias privat, lokasi
independen Dropbox/MEGA, batch, dan lease pemulihan. Catatan CAS lama
tetap memakai skema 1. Python standar 3.11+ dan Dropbox desktop Windows
yang telah login diperlukan untuk operasi cloud. Alat lokal CAS tetap
tersedia tanpa Dropbox.
JSON, CSV, dan Markdown juga dapat dibaca langsung di komputer lain.

Dari checkout, jalankan PowerShell ini dengan lokasi aktual.

```powershell
$archive = (Resolve-Path -LiteralPath '..\SkyBee-Preservasi-Lokal\APK-Archive').Path
py -B .\tools\hybrid_apk_archive.py --archive $archive --help
py -B .\tools\hybrid_apk_archive.py --archive $archive find --milestone M5.15.2
py -B .\tools\hybrid_apk_archive.py --archive $archive find --version 91 --role accepted-release
py -B .\tools\hybrid_apk_archive.py --archive $archive find --path build/m5173/native-legacy/dv/dv-prior.apk
py -B .\tools\hybrid_apk_archive.py --archive $archive prepare --milestone M5.13.2
py -B .\tools\hybrid_apk_archive.py --archive $archive prepare --scenario product-photos
py -B .\tools\hybrid_apk_archive.py --archive $archive prepare --scenario m518
py -B .\tools\hybrid_apk_archive.py --archive $archive export --format csv
py -B .\tools\dropbox_apk_archive.py --archive $archive health
py -B .\tools\dropbox_apk_archive.py --archive $archive inventory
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

## Dropbox online-only

Periksa kapasitas pada **Sync & storage** di Dropbox dan status sinkronisasi
pada ikon Dropbox di area notifikasi Windows. `health` mendeteksi root akun
yang sudah terkonfigurasi, registrasi Cloud Files, dan proses desktop.
Kapasitas yang hanya dilaporkan Pemilik dicatat sebagai estimasi. Atur
`--root <root-aktual>` jika ada beberapa akun. Backup manifest, catatan CAS,
ledger dan tooling secara independen sebelum berpindah komputer. Locator
memakai path relatif. Jika root berubah, selesaikan batch dan lease terlebih
dahulu, lalu pakai `--root <root-baru> reattach`. Jalankan `refresh --sha
<hash>` hanya untuk objek yang diperlukan. Receipt lama tetap tercatat
dan provider diperiksa ulang sebelum pelepasan sumber.

1. Skrining setiap APK dan daftarkan alias terpilih melalui `enroll` pada
   alat hibrida. `plan <batch> <sha> ...` pada alat Dropbox membuat whitelist
   build Git-ignored yang dapat dipulihkan. Bukti, signing key, database
   pribadi, APK aktif dan rollback tidak masuk upload.
2. `verify <batch>` membuat salinan independen, lalu memublikasikan blob
   lengkap ke folder Dropbox. Blob yang sudah ada diperiksa tanpa overwrite.
   Alat menunggu sinyal Cloud Files **in sync**, memanggil aksi Dropbox
   **Make online-only** melalui Windows Shell, lalu memeriksa alokasi nol
   tanpa membaca APK. Pembacaan berikutnya memicu hydrate dan menguji lengkap
   SHA-256 dan panjang. Aksi online-only diulang setelah verifikasi.
3. `release <batch>` hanya melepas whitelist yang cocok dengan receipt
   verifikasi. Alat memeriksa perubahan identitas, hash, hardlink, file
   aktif serta batas root sinkronisasi, dan menulis intent sebelum melepas
   path lokal. File di dalam Dropbox tidak pernah dihapus. Pemilik telah
   mengotorisasi batch yang memenuhi seluruh gate.
4. Jika sinkronisasi tertunda, simpan sumber. `status` membaca ledger
   tanpa hydrate. `reconcile` menutup intent yang terbukti dan membiarkan
   sumber atau stage yang statusnya belum jelas. Jalankan ulang `verify`
   atau `release` pada ID yang sama sesuai fase.

```powershell
py -B .\tools\dropbox_apk_archive.py --archive $archive plan <batch> <SHA256>
py -B .\tools\dropbox_apk_archive.py --archive $archive verify <batch>
py -B .\tools\dropbox_apk_archive.py --archive $archive release <batch>
py -B .\tools\dropbox_apk_archive.py --archive $archive reconcile
```

Untuk pemulihan, jalankan `restore --sha <hash> --to <APK-absolut> --dry-run`
pada alat Dropbox. Hapus `--dry-run` dan beri `--session <id>` untuk
memulihkan salinan independen. Alat memilih APK lokal yang valid jika ada,
atau mengunduh otomatis objek Dropbox yang diperlukan. Gunakan tujuan
alternatif jika isi yang berbeda sudah tersedia. `--from-dropbox` berguna
untuk menguji sumber cloud secara eksplisit. Ketika sesi selesai dan bukti
tersimpan, jalankan `discard --to <APK-absolut> --session <id>` untuk hanya
melepas salinan kerja yang direkam. `online-only --sha <hash>` memakai aksi
Dropbox yang sama dan memeriksa isi lokal nol byte. Tanpa tooling, buka
placeholder di Explorer untuk hydrate dan pilih **Make online-only**
sesudah selesai. Penghapusan file sinkron dapat menghapus objek cloud.

Objek cloud-only memerlukan koneksi, akun aktif, dan objek yang masih
tersedia. Satu receipt menyatakan byte yang berhasil dipulihkan pada
waktu tercatat. Cadangan independen tetap penting untuk artefak yang
tidak bisa diganti. APK produksi dan tooling lokal CAS tetap independen
dari langganan AI.

## Lokasi MEGA lama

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

Prosedur ini dipertahankan untuk lokasi lama yang diperlukan. Pemilik
mengelola MEGA secara manual. B01 mencatat bukti Dropbox dan MEGA secara
independen. Simpan kata sandi, link berbagi, nama akun, APK, audit mentah,
recovery sheet, signing key, dan locator privat di luar GitHub.

## Restore CAS lokal atau MEGA lama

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

Saat merencanakan pekerjaan, cocokkan permintaan artefak dengan katalog,
manifest dan filesystem. Tandai artefak wajib, bersyarat, dan tidak
diperlukan. Codex atau tooling mengambil objek Dropbox yang diperlukan
secara otomatis saat pekerjaan dimulai. Pemilik tidak perlu menyiapkan
unduhan terlebih dahulu. Bukti aplikasi pada DV8910, Realme C11 dan Poco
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

[Aksi dan status sinkronisasi Dropbox di Windows](https://help.dropbox.com/sync/sync-icons-windows) ·
[Metadata placeholder Windows Cloud Files](https://learn.microsoft.com/en-us/windows/win32/api/cfapi/nf-cfapi-cfgetplaceholderinfo)
