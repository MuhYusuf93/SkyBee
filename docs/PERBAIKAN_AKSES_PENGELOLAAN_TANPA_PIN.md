# Akses pengelolaan tanpa PIN per peran

Pada versi +91, Keamanan pengelolaan menampilkan satu pilihan **Mulai tanpa
PIN** meskipun pola tugas terpisah menolak mode itu. Mode Pemilik tunggal lama
menghapus kredensial saat berhasil. Penilaian sesi lama juga dapat mencoba
membaca kredensial yang sudah hilang ketika aplikasi kembali aktif.

Versi `0.5.17+92 / V93` menambah pilihan akses rutin terpisah untuk Pemilik dan
Gudang lokal yang sudah disiapkan. Pemilik memasukkan PIN saat mengubah
pilihan. Hak Gudang tetap terbatas pada hak yang didukung perannya. PIN
tersimpan tetap dipakai untuk tindakan sensitif, pemulihan dan kebijakan
lain yang memerlukannya. Akses tanpa PIN tidak menghasilkan bukti autentikasi
baru. Beralih peran, perubahan kebijakan, kehilangan sesi, dan penggantian
instalasi diperiksa sebelum akses digunakan.

## Verifikasi dan pemasangan

| Cakupan | Hasil |
|---|---|
| Poco F6 | **Lulus.** Dua uji UI ID/EN pada fixture SQLCipher V92 → V93 dan satu uji cadangan portabel Android. |
| Realme C11 | Tidak terdeteksi pada pemeriksaan ADB. |
| DV8910 (hardware) / AX810 (reported model) / DV8947-KIX (reported device) · Android 11 | Tidak terdeteksi pada pemeriksaan ADB. |
| SkyBee mandiri | **Terpasang.** Build `0.5.17+92` lulus pemeriksaan APK, sertifikat, tiga ABI dan alignment 16 KiB. Startup Kasir lulus. |

- Uji UI membuka **Kelola → Pengaturan toko → Data & Keamanan → Keamanan
  pengelolaan**. Uji mencakup batal, konfirmasi PIN Pemilik, kedua arah masuk,
  kunci dan masuk kembali, hak Gudang, serta pengaktifan ulang PIN Gudang
  sementara Pemilik tetap bisa masuk tanpa PIN. Rotasi identitas pemasangan
  mencabut akses lama. Mode Pemilik tunggal lama tetap bisa melanjutkan sesi.
  [Bukti Poco F6](evidence/management-pin-free-entry/poco-ui.json).
- Uji restore Android memakai arsip portabel terautentikasi dan dua kunci
  basis data fixture yang berbeda. Kedua PIN asli masih diterima dan tabel
  kebijakan pilihan akses lokal kosong sesudah restore.
  [Bukti restore](evidence/management-pin-free-entry/poco-portable-restore.json).
- Putaran awal mencatat kegagalan penyiapan dan navigasi fixture. Putaran
  berikutnya memperbaiki urutan autentikasi, locator Kelola, guard asinkron,
  pelepasan semantik, dan pembacaan tur tanpa menulis preferensi. Run akhir
  mempertahankan 3.570 sidik jari awal fixture, UID, dan APK sebelumnya, serta
  sidik jari 6 berkas operasional dan 176 berkas `.skybee` yang diperiksa.
  [Bukti putaran awal](evidence/management-pin-free-entry/poco-fixture-initial.json).
- Formatter, audit 3.994 pesan ID/EN, dan analisis terarah lulus. Analisis
  seluruh repositori melaporkan satu info kurung kurawal yang sudah ada pada
  `test/support/m561_final_ui_cases.dart`. Build mandiri lulus setelah cache
  hook SQLite yang tidak lengkap dibuat ulang.
  [Bukti APK](evidence/management-pin-free-entry/skybee-apk.json).
- Restore Web dianalisis statis. Pengujian runtime Web, cetak, Drive dan
  pairing LAN berada di luar uji perangkat pekerjaan ini. Tidak ada perubahan
  pada format keluaran, protokol LAN atau format cadangan.

Pembaruan `com.example.kasir_app.skybee` dari `+91` ke `+92` dipasang satu
kali secara in-place pada Poco F6. Checkpoint SQLCipher dan material kunci
terproteksi DPAPI diverifikasi sebelum pemasangan. SHA-256 APK terpasang,
sertifikat, UID dan 183 berkas awal cocok sebelum startup. Migrasi V92 → V93
mempertahankan fakta pada 263 tabel lama dan menghasilkan 264 tabel dengan
baris kebijakan baru masih kosong. `quick_check`, foreign key, startup Kasir
dan preferensi Tampilan lulus. Aplikasi operasional juga lulus pemeriksaan
identitas dan sidik jari berkas.
[Bukti pemasangan](evidence/management-pin-free-entry/poco-rollout.json).

## Kepatuhan UI/UX

Kontrol memakai ListTile, dialog konfirmasi Material, tema SkyBee, serta
lokalisasi ID/EN. Pemeriksaan label semantik dan target sentuh minimal 48 px
lulus, termasuk konfirmasi, pembatalan dan gerbang masuk kembali. Judul AppBar
memakai elipsis pada 320 px dan skala 2×. Kedua label tindakan tetap terbaca
dan dapat dijangkau.

| Kombinasi | Sebelum pilihan aktif | Kedua pilihan aktif |
|---|---|---|
| ID, Emerald terang | [Poco F6](evidence/management-pin-free-entry/poco-id-initial.png) | [Poco F6](evidence/management-pin-free-entry/poco-id-both-enabled.png) |
| EN, Plum gelap, 320 px dan skala teks 2× | [Poco F6](evidence/management-pin-free-entry/poco-en-initial.png) | [Poco F6](evidence/management-pin-free-entry/poco-en-both-enabled.png) |

Komponen tema dan palet memakai bukti penerimaan M5.6.1 untuk konfigurasi lain.
TalkBack fisik tetap ditunda sesuai keputusan Pemilik.
