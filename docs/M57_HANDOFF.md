# Handoff M5.7 · Putaran pertama · 5 Desember 2026

## Perubahan

- Penyiapan toko baru mempunyai enam langkah dan memakai model satu orang.
  Draft lama memetakan langkah pembagian tugas ke Keamanan. PIN dan peran toko
  yang sudah berjalan tetap berlaku. Tur Pengelolaan hanya muncul untuk
  Pemilik, menyorot jalur sampai pengaturan pembagian tugas, dan menyimpan
  status selesai atau dilewati per pemasangan.
- Mutasi keranjang mengosongkan nominal dan hitungan pecahan tunai draft
  secara atomik. Refresh atau pemilihan nilai yang sama mempertahankan input.
  Pengaturan Uang Cepat dan rekonsiliasi pembayaran tetap digunakan.
- Backup Aman memakai kode pemulihan yang sudah ada. Backup Sederhana
  memakai kunci acak yang dibungkus Android Keystore. AAD mengautentikasi
  penanda mode. Folder Drive dan file ekspor membawa arsip yang sama.
  Kode lama, lembar pemulihan, pencetakan, pengelolaan kunci, penjadwalan
  Drive dan perlindungan arsip lokal tetap tersedia. Salinan keselamatan
  dari konfirmasi Zona bahaya tetap memakai kode portabel yang sudah
  diverifikasi oleh alur tersebut.
- Pemulihan menampilkan QR kamera dan input manual pada arsip yang
  memerlukan kode. Keduanya melewati validasi penuh sebelum ringkasan dan
  konfirmasi penggantian data.
- Rentang tanggal Laporan mengarsir hari di antara kedua ujung, mendukung
  pilihan tahan-seret dan tetap menyediakan input keyboard. Zona toko
  dan batas filter asli tetap dipakai.
- Layar Pengelolaan ditutupi hingga validasi sesi saat resume selesai.
  Panel notifikasi tidak diperlakukan sebagai perpindahan ke latar
  belakang. Kasir dan Gudang menampilkan nilai IDR sebagai Rp.
- Toko & Identitas menampilkan mata uang hanya-baca jika terkunci,
  menggabungkan alasannya dengan bantuan presisi dan bahasa, serta
  mempertahankan editor untuk toko yang masih memenuhi syarat. Zona
  bahaya langsung membuka layar konfirmasi lama. Pembaruan tipografi
  berlaku di Pengelolaan, Member dan kelompok Pengaturan toko.

## Bukti verifikasi

| Pemeriksaan | Hasil |
| --- | --- |
| Analisis | `flutter analyze --no-pub` tanpa masalah, format stabil dan `git diff --check` bersih. |
| Host | 4 regresi M5.7 lulus untuk rentang tanggal, reset nominal dan pecahan, serta migrasi draft. Dua widget khusus Android diperiksa pada fixture perangkat. Delapan pengujian scanner sintetis lulus, termasuk QR rusak, pembatalan dan izin ditolak. |
| Poco F6 · fixture Android | 8 kasus lulus, mencakup arsip terenkripsi, penyiapan baru/draft/toko lama, tur, pengaturan mata uang, dan Zona bahaya. Paket fixture lama dipulihkan. Sebanyak 1.520 sidik jari fixture lama dan 68 sidik jari SkyBee cocok. Hash basis data paket operasional cocok. |
| Poco F6 · panel notifikasi | Android menunjukkan fokus pada panel notifikasi. Flutter menerima `inactive → resumed`, tanpa `paused` dan tanpa layar PIN. Home menghasilkan `paused`. Kembali dalam durasi satu menit mempertahankan sesi dan membuka konten tanpa kilatan PIN. |
| DV8910 · fixture Android | 3 kasus lulus, mencakup enkripsi/pemulihan arsip, startup toko lama, mata uang hanya-baca dan rute Zona bahaya. APK fixture sebelumnya dipulihkan dan 1.411 sidik jari fixture lama cocok. Paket operasional tidak terpasang sejak sebelum pengujian. |
| Realme C11 | Dilepas sementara oleh pengguna. Tidak ada pengujian M5.7 pada perangkat ini. |
| Kamera dan Drive | QR sintetis dan input manual diuji melalui jalur autentikasi arsip. Arsip Aman dan Sederhana diunduh melalui layanan Drive dengan respons HTTP fixture, termasuk pemeriksaan hash dan pembatasan kunci. Uji optik kamera dan akun Google Drive nyata masih terbuka. |

## Pemasangan dan checkpoint

APK ARM64 `skybee-kasir-m57-round1-arm64.apk` telah dipasang in-place
pada Poco F6 sebagai `com.example.kasir_app.skybee` 0.5.7+19. Versi,
identitas, SHA-256 signer dan alignment 16 KiB cocok. Seluruh 69 sidik
jari berkas privat serta UID cocok sebelum startup. Kasir terbuka pada
skema 57, sehingga tidak ada migrasi skema. Sesudah startup, hash
basis data, catatan kesiapan dan penanda profil berubah. Bukti skema
tetap cocok, begitu juga tujuh berkas paket operasional. Artefak dan
audit berada di `build/m57-round1/`.

Pengujian satu sif tetap dijeda. Putaran berikutnya mencakup kamera
dengan lembar pemulihan fisik, Drive nyata bila dijadwalkan, dan Realme C11
setelah perangkat disambungkan kembali.

## Tindak lanjut · Checkout saat pergantian hari

Pada fixture, draft yang dibuka ketika sesi sukarela aktif menghasilkan
peringatan sesi berubah sesudah pergantian tanggal toko. Sumbernya adalah
referensi sesi yang masih tersimpan ketika kebijakan efektif sudah nonaktif.
Pemuatan ulang kini menghapus referensi tersebut sambil mempertahankan
nominal dan rincian pecahan draft. Penjualan dilakukan setelah pemeriksaan
ulang. Sesi lama tetap terbuka dan jurnalnya tidak ditulis oleh pembayaran baru.

Jika audit wajib berlaku, kasir dapat membuka sesi hari ini langsung dari
checkout. Saldo awal tetap perlu dinyatakan, termasuk pilihan tidak diketahui
dengan alasan. Pengakuan sesi lama yang belum ditutup tetap berlaku.
Penutupan pengecualian historis oleh Pemilik tetap terpisah dari pembukaan
sesi baru. Riwayat menampilkan status sesi terpisah dari jenis saldo, termasuk
batas bawah pecahan yang sudah tercatat.

Log pemeriksaan ada di `build/m57-cash-rollover/`. Tanggal toko digeser
dalam fixture. Transaksi pengujian memakai basis data terisolasi.

Analyzer dan format lulus. Tiga regresi terarah lulus di host dan tiga
lulus pada fixture SQLCipher Poco F6, termasuk akses ke pembukaan sesi
dari checkout. APK fixture sebelumnya dipulihkan. Sidik jari basis data
paket operasional, 1.532 berkas fixture lama dan 68 berkas SkyBee cocok
pada interval pengujian native.

APK ARM64 `skybee-kasir-m57-cash-rollover-arm64.apk` dipasang in-place
pada Poco F6 sebagai `.skybee` 0.5.7+20 setelah identitas, versi, signer
dan alignment 16 KiB terverifikasi. UID dan 69 sidik jari berkas privat
cocok sebelum startup. Kasir terbuka pada skema 57 tanpa migrasi.
Verifikasi pembayaran dilakukan dengan fixture, bukan sesi kas pengguna.

## Tindak lanjut · Pecahan kembalian pada pembayaran uang pas

Pembayaran uang pas dapat gagal setelah draft menyimpan pecahan kembalian
dari nominal sebelumnya. Penyegaran perhitungan kini membuang pecahan
kembalian yang tidak cocok dengan nilai yang diperlukan. Pembukaan kembali
draft menunggu kebijakan pembulatan aktual sebelum membersihkan rincian lama.
Saat kembalian bernilai nol, checkout tetap menampilkan nominal dan tidak
menawarkan editor pecahan kembalian. Audit tetap mencatat pecahan diterima
dan memerlukan rincian yang tepat jika uang benar-benar keluar dari laci.

Pemeriksaan dilakukan pada fixture dengan pembayaran sebelumnya melebihi
total, draft lama yang dibuka kembali, dan transaksi audit. Bukti berada
di `build/m57-exact-cash/`.

Tujuh regresi terarah lulus di host dan enam lulus pada fixture SQLCipher
Poco F6, termasuk regresi pergantian hari dan jalur UI uang pas. Analisis
dan format bersih. APK fixture sebelumnya dipulihkan dengan 1.537 sidik
jari lama cocok. Hash basis data paket operasional dan 68 sidik jari
SkyBee juga cocok selama interval uji native.

APK `skybee-kasir-m57-exact-cash-arm64.apk` 0.5.7+21 dipasang in-place
pada Poco F6 setelah identitas, signer dan alignment 16 KiB diverifikasi.
UID dan 69 sidik jari berkas privat cocok sebelum startup, lalu Kasir
terbuka pada skema 57. Pengujian checkout memakai fixture terisolasi.
