# Penyempurnaan akhir M5.17 · Manajemen Karyawan

**Status OPEN.** Baseline `9e5bfb7`, `0.5.17+80 / V85`. Kandidat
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
