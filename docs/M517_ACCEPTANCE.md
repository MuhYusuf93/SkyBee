# M5.17 · Manajemen Karyawan

**Status OPEN.** Kandidat `0.5.17+80 / V85` berangkat dari
`c72d57f`, dengan produk dasar `0.5.16+79 / V84`. M5.16.4 telah
ditutup sesuai [penerimaan M5.16.4](M5164_ACCEPTANCE.md).

## Operasi dan hak akses

- Pemilik membuka **Kasir → Kelola → Pengaturan toko → Toko & Operasional
  → Manajemen Karyawan**. Pencarian Pengaturan mengenali “manajemen
  karyawan”, “pegawai”, “employee management” dan “staff management”.
  Setelah perubahan dipratinjau dan disimpan, **Pengelolaan → Manajemen
  Karyawan** membuka daftar. Filter awal adalah Aktif.
- Nama cukup untuk membuat profil. Kode otomatis memakai awalan `K-`.
  Kode manual dinormalisasi ke huruf besar dan memakai A–Z, angka, garis
  bawah atau tanda hubung. Kode yang pernah digunakan tetap dicadangkan
  untuk profil itu. Tanggal mulai memakai kalender zona toko dan bawaan hari
  ini. Jabatan bebas dan tipe kerja bersifat administratif.
- Detail berisi informasi, status, akun dan **Riwayat Kepegawaian**.
  Perubahan status, arsip, relasi, serta koreksi tanggal atau edit yang
  berlaku surut membutuhkan alasan. Tanggal efektif memakai format
  `YYYY-MM-DD`. Perubahan dalam tanggal yang sama diurutkan menurut revisi.
  Koreksi yang akan mendahului perubahan efektif terakhir dibatasi agar
  urutan riwayat tetap konsisten. Riwayat menampilkan waktu pencatatan UTC
  dan peran Pemilik. Kontak dan catatan tidak diambil oleh kueri daftar.
- Pemilik dapat menonaktifkan, mengakhiri masa kerja, mengarsipkan, atau
  memakai kembali identitas yang sama. Pengaktifan setelah masa kerja
  berakhir membuat periode baru yang dimulai setelah tanggal akhir lama.
  Pemulihan arsip mempertahankan status kepegawaian dan histori.
- Akun Pemilik lokal adalah satu-satunya identitas akun individual yang
  dapat dihubungkan. Satu profil aktif per akun, dan akun Kasir/Gudang
  bersama tidak memenuhi syarat. Profil, jabatan dan hubungan tidak
  memberikan hak. Pada penghentian profil yang terhubung, Pemilik
  mengonfirmasi bahwa akses akun dipertahankan dan hubungan diakhiri.
  Bila laci toko masih terbuka, dialog mengarahkan Pemilik ke Riwayat Kas.
  Periode baru tidak memulihkan hubungan secara otomatis. Perubahan akses
  tetap melalui **Pengaturan toko → Data & Keamanan**.
- Hanya kapabilitas Pemilik yang ada yang boleh membaca, mengubah,
  meninjau audit, menautkan akun atau mengaktifkan modul. Kapabilitas
  Gudang tidak mendelegasikan tugas tersebut. Layanan memeriksa grant,
  epoch akses dan aktivasi di bawah lease database. Operasi tidak
  memerlukan jaringan.

## Preset, migrasi dan sumber historis

Custom baru atau preset Custom yang diterapkan atau direset eksplisit
mengaktifkan modul. Sederhana, Berkembang dan Operasional Lanjutan
menonaktifkan modul secara bawaan. Migrasi V84 → V85 memakai nilai OFF,
termasuk untuk Custom yang sudah ada. Saat OFF, menu operasi disembunyikan
dan layanan menolak pembacaan serta mutasi profil. Pengaturan aktivasi
tetap dapat dibuka Pemilik. Menonaktifkan modul mempertahankan seluruh
riwayat; penyiapan kasir tidak meminta profil atau hubungan akun.

- V85 menambahkan `store_feature_policy.employee_management_enabled`,
  proyeksi `employees`, reservasi `employee_codes` dan
  `employee_revisions` yang append-only. Mutasi menyimpan proyeksi, kode,
  revisi dan audit dalam satu transaksi. Pengajuan pembuatan memakai UUID
  yang dipakai kembali pada retry. Mutasi lain memakai nomor revisi aktual.
- `EmployeeService.effectiveAt` mengambil versi efektif pada tanggal
  toko. `snapshot(employeeId, revision)` mengambil fakta persis yang dapat
  disimpan oleh sumber historis. Periode memakai pasangan
  `(employeeId, period)`. Pemeriksaan sebelum operasi baru perlu menggunakan
  status aktif, tanggal mulai dan hubungan terkini yang memenuhi syarat.
  Hubungan lama tidak mengatribusikan histori transaksi pengguna ke profil
  baru. Riwayat pegawai tidak menyimpan kredensial.
- Riwayat kompensasi mendatang dapat mengacu pada identitas dan periode
  yang stabil; snapshot penggajian dapat menyimpan revisi historis.
  Ketika modul turunan dibangun, aktivasi dapat memeriksa dependensi di
  transaksi preset yang sama. Jadwal, absensi, penggajian dan pencatatan
  nominal belum dimulai.

## Pemeriksaan penerimaan

Matriks bukti sedang dilengkapi. DV8910, Realme C11 dan Poco F6 merupakan
gerbang terpisah. Pemasangan final Poco F6 mengikuti penutupan resmi.
