# Penyempurnaan akhir M5.17 · Manajemen Karyawan

**Status CLOSED.** Baseline `9e5bfb7`, `0.5.17+80 / V85`. Kandidat
`0.5.17+81 / V85` mempertahankan objek skema, ID, revisi, reservasi kode,
preset dan autentikasi yang sudah diterima. Laporan awal dan bukti
seluruh putaran +80 tetap tersedia. [Penerimaan awal](M517_ACCEPTANCE.md).

## 9.1 · Tanggal kerja dan revisi

Harness aplikasi memakai SQLite proyek dan jam sintetis. Pada +80,
koreksi mulai 1 Desember → 25 November sesudah perubahan jabatan
masih menghasilkan null pada 26 November. Koreksi akhir 20 → 15
Desember menghasilkan Aktif pada 17 Desember, sedangkan 15 → 20
Desember menghasilkan Berakhir Kerja pada 17 Desember. Tiga asersi
output layanan gagal pada baseline. Kasus keempat membuktikan
validator baseline menerima transisi ended → active dalam periode sama.

| Cara membaca | Kontrak |
| --- | --- |
| `history`, `asRecordedAt` | Timeline menjaga nilai lama dan baru, alasan, aktor dan UTC pencatatan. Lookup administratif mengikuti aturan efektif V85 yang lama. |
| `effectiveAt` | Cari periode dari batas mulai terbaru, lalu gunakan batas akhir periode itu yang telah dikoreksi. `eligible` menyatakan aktif dan tidak terarsip pada tanggal toko. Periode berakhir tetap dapat dibaca sampai periode berikutnya dimulai. |
| `snapshot(id, revision)` | Fakta persis yang pernah ditulis. `effectiveAt` menunjuk `recordedSnapshot` dan `periodSnapshot` secara terpisah agar konsumen dapat menyimpan sumber yang dipakai. |

Tanggal mulai inklusif. Tanggal berakhir adalah tanggal pertama
status Berakhir Kerja. Periode baru dimulai setelah tanggal tersebut.
Koreksi tanggal boleh mengubah batas periode tanpa menggeser tanggal
efektif jabatan, tipe, status nonaktif, arsip atau riwayat hubungan
akun. Saat batas mulai maju ke masa yang belum memiliki riwayat,
atribut pertama yang diketahui menjadi acuan. Untuk koreksi awal V85
yang menyatukan perubahan profil dan menarik tanggal efektif sebelum
tanggal mulai asli, atribut baru dipakai mulai tanggal asli, kecuali
ada revisi lain yang sah. Snapshot persis menyimpan nilai historis
semula. Perpanjangan batas akhir memakai status terakhir sebelum
pengakhiran pada rentang yang dipulihkan. Link yang pernah ditutup
tetap tercatat terputus pada tanggal efektif semula.

Editor koreksi berlaku pada periode terkini. Kronologi perubahan
administratif tetap dijaga; tanggal yang melanggar batas periode lama
atau mendahului perubahan efektif terakhir ditolak. Atribut profil
yang disimpan bersama koreksi mengikuti tanggal profil yang dipilih,
atau hari ini jika kosong. Layanan jadwal dan absensi mendatang dapat
menggunakan status/kelayakan terkoreksi; referensi payroll dapat
mengunci kedua revisi sumber. Hubungan akun historis bersifat fakta
administratif.

## 9.2 · Validasi arsip

Validasi native dan Web berjalan pada staging sebelum penggantian.
Layanan dan validator berbagi aturan transisi revisi. Validator
membandingkan proyeksi dan reservasi kode, memeriksa urutan revisi,
aksi/status, hubungan akun, metadata audit dan batas lintas periode,
lalu menolak dengan pesan histori karyawan yang spesifik.
Pembacaan revisi memakai keyset 128 baris. SQLCipher, autentikasi
arsip, pemeriksaan SQLite dan mekanisme promosi memakai jalur yang ada.
Pemulihan V84 menggunakan migrasi yang telah ada ke V85. Arsip +80
yang valid dan +81 memakai format V85 yang sama.

## 9.4 · Kalender

**Pengelolaan → Manajemen Karyawan** memakai kalender Flutter pada
tanggal mulai saat menambah atau mengubah profil, tanggal efektif
perubahan profil, pengakhiran, koreksi akhir dan kerja kembali.
Tombol input pada kalender menerima tanggal dengan format lokal
Indonesia/Inggris. Membatalkan dialog mempertahankan nilai dan
masukan lain. Batas pemilihan adalah hari ini pada kalender toko.
Layanan tetap memeriksa urutan dan keabsahan tanggal.
Riwayat menampilkan tanggal lama → baru, alasan dan waktu UTC.

## 9.3 · Keputusan Pemilik

**DEFERRED_BY_OWNER / ACCEPTED_LIMITATION.** Akun operator individual
dan banyak kasir aktif menunggu evaluasi setelah rilis Play Store.
Pemisahan peran Kasir/Gudang dan hubungan akun Pemilik tetap berlaku.
M5.17.1 dan milestone selanjutnya menunggu instruksi terpisah.

## 9.5 · Matriks penerimaan

Sumber kandidat `f0085ba5a77c8fcb147b38b236444a83734f3a59`,
`0.5.17+81 / V85`. Fixture arsip Android profile dan Chromium
arsip kandidat dibangun dari `844898ba6e18ae54b7d3ccd61c79b133bb68f5f6`.
Kondisi transisi, skema, kriptografi dan langkah promosi arsip tetap
sama pada kandidat akhir. Pengujian ulang di commit akhir mencakup
lookup historis dengan data lama. Bukti +80, termasuk timeout dan
rerun, tetap
dipertahankan di [penerimaan awal](M517_ACCEPTANCE.md) dan
[arsip historis](evidence/m517/). Putaran +81 memakai fixture baru
dan hasil masing-masing perangkat dicatat terpisah.

| ID | Jenis dan fixture kandidat | Asersi dan bukti |
| --- | --- | --- |
| R01–R02, R06 | Domain SQLite Windows dan SQLCipher Android debug, fixture efektivitas | Contoh A lulus di Windows. Tanggal mulai lebih akhir membatasi eligibilitas. Koreksi berturut-turut dan tie-break revisi menghasilkan fakta efektif yang konsisten. Snapshot kepemilikan dan jabatan asli dapat dibaca. |
| R03–R04 | Domain SQLite Windows dan SQLCipher Android debug, fixture efektivitas | B pada 17 Desember berakhir dan tidak eligible. C pada 17 Desember aktif dan eligible dengan batas 20 Desember. Keduanya mempertahankan snapshot dan hasil tautan akun sesuai tanggal tercatat. |
| R05, R07–R08, R10 | Domain SQLite Windows dan SQLCipher Android debug, fixture efektivitas | Tanggal lebih awal, akhir eksklusif, nonaktif, aktif kembali, arsip, kerja kembali, serta histori akun dan periode lama diperiksa. Konflik koreksi lintas periode ditolak. |
| R09 | Domain SQLite Windows, regresi M5.17 | Uji create dengan operasi yang sama secara paralel, injeksi gagal tulis revisi, percobaan data berbeda dengan operasi yang sama, edit revisi lama dan pembatasan grant. Reservasi kode, revisi dan proyeksi diperiksa. |
| R11–R12 | Domain SQLite Windows dan SQLCipher Android debug, restore Android profile | Histori ended → active dan tautan tersembunyi ditolak walau SQLite valid. Uji arsip membuat input terautentikasi yang salah dan memeriksa generasi DB serta fakta penerima. |
| R13–R14 | Domain SQLite Windows, restore Android profile, build Web release | Arsip sintetis mencakup koreksi, status, arsip dan kerja kembali. Android memakai V84 Aman, V85 Aman dan V85 Sederhana. Donor V85 berisi revisi sintetis dengan pola lama dan revisi yang dibuat kandidat. Chromium memulihkan arsip V85 kandidat dan, pada putaran terpisah, arsip yang dibuat dengan layanan rilis +80. |
| R15–R16 | Widget Windows dan Android debug, fixture kalender | Kalender/pengisian lokal pada rute tambah, edit, akhir kerja, koreksi dan kerja kembali. Memeriksa pembatalan, nilai wajib, tanggal tak valid, tahun kabisat, tanggal internal serta tampilan histori. |
| R17 | Domain/widget SQLite Windows, smoke SQLCipher Android debug | Mode OFF/ON, jalur Pemilik, izin dan perubahan status, persediaan, scan, pencarian cepat, checkout dan laci. Regresi lintas modul mencakup kesetaraan objek V85 dan oracle keuangan. |
| R18 | Restart Android debug dan restore Android profile | Uji memulai ulang PID fixture, membuka lagi DB V85, lalu membaca fakta terkoreksi dan versi asli. Arsip diuji di putaran terpisah. |
| R19 | Domain SQLite Windows dan SQLCipher Android debug | 102 profil, 31 revisi target, rencana indeks lookup, 21 pengukuran per kueri serta scan, search dan checkout. |
| R20 | Pelaporan | Hasil tiap putaran, perangkat, kandidat, build dan keputusan penutupan dicatat di bawah. |

### Kontrak E01–E34 sebelumnya

| Cakupan | Bukti +81 dan bukti yang tetap berlaku |
| --- | --- |
| E01–E10, E25, E31 | Regresi Windows menjalankan kembali penyiapan/checkout V84/V85, preset lama/baru, OFF/ON, navigasi Pemilik, kode, profil dan transaksi direktori. Matriks preset dan pencarian dua bahasa +80 tetap berlaku. |
| E11–E14, E26 | Revisi dan tanggal kerja diperdalam pada R01–R10, R15–R16 dan R18. |
| E15–E24 | Uji Windows menjalankan kembali role, link, konflik, grant dan sesi laci. R03–R08 memeriksa pengaruh koreksi pada akun. Paritas role LAN lama tetap mengacu ke +80. |
| E27–E28 | Kesetaraan SQL dan migrasi V84/V85 diperiksa ulang. R11–R14 memeriksa Android dan Chromium di jalur staging yang berubah. |
| E29–E30 | Uji Windows menjalankan kembali direktori 102 profil serta scan, search, checkout dan oracle. Perbandingan tambahan kueri histori ada pada R19. |
| E32–E34 | Uji aturan lokal, histori, integritas dan isolasi diulang pada cakupan yang berubah. Skema, akses peran, format penyimpanan dan audit operasional tetap memakai bukti +80 untuk bagian yang sama. |

Pencetakan fisik, OAuth Google Drive, retensi kotak masuk dan soak
umum tidak diulang. Perubahan ini menyentuh pemulihan staging dan
direktori. Pencetakan, transport Drive dan layanan latar menggunakan
implementasi sebelumnya. Berkas PDF preset diuji ulang karena versi
footer berubah.

### Cara membaca hasil kinerja

`R19` mengukur kueri lama (`asRecordedAt`) dan pembacaan terkoreksi
(`effectiveAt`) pada fixture yang sama. Data sintetis berisi 102 profil
dan 31 revisi pada profil yang diperiksa. Satu pengukuran pertama diikuti
20 pengukuran hangat. Nilai `first / p50 / p95` memakai mikrodetik.
`first` adalah panggilan pertama setelah fixture disiapkan, dengan proses
dan sambungan database yang sudah terbuka. Hasil debug perangkat dan
Windows FFI berguna untuk perbandingan dalam satu platform. Latensi
lintas perangkat atau waktu indeks yang bebas beban tidak disimpulkan
dari pengukuran ini. Uji juga memeriksa pemilihan indeks
`employee_period_history` untuk revisi terbaru per periode dan
menjalankan transaksi Kasir.

| Platform | Tercatat (µs, first / p50 / p95) | Terkoreksi (µs, first / p50 / p95) |
| --- | --- | --- |
| Windows FFI | 6030 / 4444 / 5142 | 4837 / 4780 / 5225 |
| DV8910 | 199413 / 200274 / 201250 | 221106 / 219494 / 221305 |
| Realme C11 | 166118 / 166530 / 167131 | 183620 / 183273 / 183911 |
| Poco F6 | 163527 / 166219 / 169267 | 183962 / 182910 / 184671 |

Latensi p95 lookup terkoreksi pada fixture Android naik sekitar
9–10% dibanding lookup tercatat. Lookup historis diukur di luar
checkout atau scanner. Smoke Kasir lulus pada ketiga perangkat.

### Arsip yang benar-benar dibuat layanan +80

Fixture Chromium terpisah membangun donor dari `9e5bfb7` dan
menulis tiga revisi lewat layanan rilis. Data sintetis berisi jadwal
mulai 1 Desember, koreksi ke 25 November yang digabung dengan
perubahan jabatan, dan relasi Pemilik. Arsip lokal yang sama dipakai
untuk dua percobaan. Pada `a84ebd8` tahap restore dapat dibuka, lalu
asersi histori gagal karena versi awal menutupi jabatan hasil
koreksi pada 1 Desember. Pada `f0085ba` versi awal berlaku pada
26 November dan versi koreksi berlaku pada 1 Desember. Pemeriksaan
memastikan snapshot revisi kedua tetap persis, tiga revisi pulih,
dan PDF dapat diunduh saat browser offline. Hash arsip sintetis dan
kedua hasil dicatat pada [bukti platform](evidence/m517-final/platforms.json).

### Pemeriksaan platform dan build

| Lingkungan | Mode dan hasil |
| --- | --- |
| Windows | **PASS**, 18 uji FFI/domain/widget. Formatter dan `flutter analyze` lulus. |
| Chromium | **PASS**, arsip V85 kandidat, arsip sintetis dari layanan +80, dan unduhan PDF offline. |
| Android | **PASS** untuk build release paket biasa, build debug `.skybee`, dan verifikasi tiga ABI serta alignment 16 KiB. Percobaan terdahulu memakai `--no-pub` dan gagal saat registrant debug tetap memuat plugin integrasi. Build release dengan regenerasi plugin lulus. |
| Web | **PASS** untuk build release dari entrypoint aplikasi. |

Hash, versi, mode dan entrypoint ada pada
[bukti build](evidence/m517-final/builds.json).

### Perangkat fisik

| Perangkat | Restore SQLCipher profile | Domain, kalender dan smoke Kasir debug | Restart debug |
| --- | --- | --- | --- |
| DV8910 (hardware) / AX810 (reported model) / DV8947-KIX (reported device), Android 11 | **PASS**, tiga arsip sah dan penolakan arsip invalid | **PASS** pada rerun setelah timeout fixture. | **PASS**, satu restart PID |
| Realme C11 | **PASS**, tiga arsip sah dan penolakan arsip invalid | **PASS**, 11 uji Flutter dan pemulihan APK fixture terverifikasi pada putaran terpisah. | **PASS**, satu restart PID |
| Poco F6 | **PASS** pada rerun setelah Pemilik menghentikan SkyBee. Upaya awal diblokir sebelum pemasangan fixture. | **PASS** pada rerun setelah timeout fixture. | **PASS**, satu restart PID |

Setiap arsip kandidat sah mempertahankan sepuluh revisi. Urutan
invalid ditolak sebelum penerima diganti. Pada DV8910, sesi restore
dimulai dalam keadaan dreaming. Nilai stay-awake sementara berubah
dari `0` ke `7` dan pembacaan akhir memastikan kembali `0`. Proses
penampil CCTV tidak terlihat pada pemeriksaan awal dan tidak dihentikan.
Bukti per perangkat mencatat kondisi dan tindakan secara terpisah.

[DV8910](evidence/m517-final/dv.json) ·
[Realme C11](evidence/m517-final/realme.json) ·
[Poco F6](evidence/m517-final/poco.json).

Percobaan domain awal memakai batas 30 detik, sedangkan bootstrap
SQLCipher di perangkat membutuhkan waktu lebih lama. Fixture
DV8910 dan Poco F6 dihentikan setelah timeout. Realme mencatat
tujuh timeout. Putaran akhir memakai batas tiga menit untuk
kasus domain pendek dengan asersi yang sama.

Pada putaran akhir Realme, seluruh 11 uji Flutter lulus. Android
sempat menolak pengembalian APK fixture dengan
`INSTALL_FAILED_INSUFFICIENT_STORAGE`. Setelah Pemilik menyediakan
ruang, APK fixture sebelumnya dipulihkan in-place. Hash APK,
sertifikat, UID, dan hash 1367 berkas fixture diperiksa.
Perbandingan berkas mencakup keadaan sebelum dan sesudah pemulihan.
Percobaan yang terhambat tetap tercatat pada bukti Realme.

Gerbang R01–R20 dan tiga perangkat lulus. Penutupan tercatat pada
commit `e4d8b92` sebelum pembaruan mandiri.

### Pembaruan mandiri Poco F6

Satu instalasi in-place `com.example.kasir_app.skybee` dari +80 ke +81
berhasil. Identitas paket, sertifikat, SHA-256 APK dan UID terverifikasi.
Checkpoint terenkripsi berisi dua berkas dan hash 171 berkas awal
tetap sama sebelum startup. Skema tetap V85. Pemeriksaan startup
mencocokkan fakta di 225 tabel, menuntaskan pemeriksaan foreign key
dan `quick_check`, serta mencapai layar Kasir. Paket biasa dan hash
11 berkasnya tetap sama. [Bukti pemasangan](evidence/m517-final/rollout-poco-81.json).
