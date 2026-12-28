# M5.17 · Manajemen Karyawan

**Status CLOSED.** Rilis `0.5.17+80 / V85` berangkat dari
`c72d57f`, dengan produk dasar `0.5.16+79 / V84`. M5.16.4 telah
ditutup sesuai [penerimaan M5.16.4](M5164_ACCEPTANCE.md).
Logika kandidat Android ada pada `13cef1b`. Artefak final
`a952e5f` memuat footer PDF preset +80 yang terverifikasi.

Hasil pada halaman ini mencatat penerimaan +80.
[Penyempurnaan akhir +81 dan kontrak tanggal terkoreksi](M517_FINAL_REFINEMENT.md).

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

Analisis Flutter lulus tanpa temuan. Putaran akhir Windows lulus
13 uji pada suite M5.17, Settings dan oracle transaksi. Suite terkait
lain yang lulus mencakup indeks Pencarian Cepat, PDF preset, DDL V84/V85,
setup, kebijakan profil serta batas akses Kasir dan Gudang. Pengujian
Chromium lulus pemulihan arsip V85 dengan dua revisi karyawan dan
pengunduhan PDF preset offline yang cocok dengan berkas bundled.
[Bukti Chromium](evidence/m517/web.json).

Build Android operasional `com.example.kasir_app` lulus verifikasi
versi +80, tiga ABI, pustaka native dan alignment 16 KiB. Build operasional
dipakai untuk verifikasi artefak. Uji bisnis perangkat memakai
`com.example.kasir_app.integration`. [Bukti build](evidence/m517/builds.json).

| Perangkat · kandidat `0.5.17+80 / V85` | Hasil |
| --- | --- |
| DV8910 (hardware) / AX810 (reported model) / DV8947-KIX (reported device) · Android 11 · `192.168.0.102:5555` | **Lulus.** Upgrade, Kasir, direktori, restart proses, V84 Aman, V85 Aman dan V85 Sederhana. [Bukti](evidence/m517/dv.json). |
| Realme C11 | **Lulus.** Upgrade, Kasir, direktori, restart proses, V84 Aman, V85 Aman dan V85 Sederhana. [Bukti](evidence/m517/realme.json). |
| Poco F6 | **Lulus.** Upgrade, Kasir, direktori, restart proses, V84 Aman, V85 Aman dan V85 Sederhana. Sidik jari enam berkas paket operasional dan 162 berkas paket mandiri cocok selama uji. [Bukti](evidence/m517/poco.json). |

| ID | Pemeriksaan |
| --- | --- |
| E01–E04, E31 | Fixture penyiapan dan checkout V84/V85 tanpa profil. Custom lama OFF sesudah migrasi. Custom baru dan reset eksplisit ON. Uji OFF → ON, pencarian dua bahasa dan penggunaan rute Pengaturan hingga daftar. |
| E05–E10, E25 | Profil nama saja, validasi, kode historis, percobaan ganda, rollback sesudah penulisan proyeksi, tipe, dua nama/kontak sama, pencarian dan keyset. |
| E11–E14, E26 | Tanggal efektif, versi asli dan versi koreksi, penolakan overlap, arsip dan kerja kembali dengan identitas sama. Verifikasi revisi setelah koneksi database dibuka kembali. |
| E15–E24 | Profil tanpa akun, akun tanpa profil, relasi tunggal, konflik, lepas/pasang, penolakan Gudang/akses kedaluwarsa, histori link, dan sesi laci terbuka yang tetap utuh. Satu database toko menjadi batas scope identitas. |
| E27–E28 | Instalasi dan migrasi V84 → V85, kesetaraan objek skema, penolakan proyeksi korup, arsip Android V84/Aman dan V85/Aman serta V85/Sederhana, dan arsip browser. |
| E29–E30 | Direktori 102 profil pada fixture sintetis, indeks halaman terpilih, 21 operasi scan/search/checkout di tiap skema, dan oracle penjualan serta keuangan. |
| E32–E34 | Profil dan versi historis melalui layanan lokal, pengaturan izin yang sama, audit operasional hanya mencatat aksi dan ID, serta pemeriksaan berkas dan SQLite terenkripsi pada fixture Android. |

Fixture Windows memeriksa penggunaan normal layar, data dan mutasi dengan
SQLite. Profil benchmark memakai 100 profil tambahan, 21 pembacaan layar
tiap kondisi dan 100 pembuatan. Setiap baris mencatat operasi pertama
yang diukur, p50 dan p95 dari sampel sesudahnya. Pengukuran pertama
bukan startup proses. Baseline Kasir adalah skema V84 pada harness dan
beban yang sama. Kandidat V85 dijalankan kedua. Angka debug tidak
dibandingkan dengan ambang profil rilis.

| Windows | p50 | p95 |
| --- | ---: | ---: |
| Buat profil | 15,35 ms | 19,00 ms |
| Ubah profil | 14,71 ms | 19,51 ms |
| Daftar profil | 6,70 ms | 7,96 ms |
| Cari dan filter | 6,20 ms | 8,45 ms |
| Detail beserta histori | 12,95 ms | 15,50 ms |
| Scan V84 → V85 | 6,19 → 5,07 ms | 8,59 → 6,99 ms |
| Quick V84 → V85 | 13,95 → 10,56 ms | 23,88 → 16,10 ms |
| Checkout V84 → V85 | 48,76 → 34,13 ms | 66,47 → 43,32 ms |

### Profil pada perangkat fisik

Nilai di bawah dalam milidetik dari fixture debug. Direktori memakai 102
profil dan membandingkan beban Kasir pada V84 dan V85 di perangkat yang
sama. Bukti JSON memuat nilai operasi pertama, p50 dan p95 untuk seluruh
operasi yang diukur.

| Perangkat | Daftar p50/p95 | Cari p50/p95 | Detail + histori p50/p95 | Buat p50/p95 | Checkout p95 V84 → V85 |
| --- | ---: | ---: | ---: | ---: | ---: |
| DV8910 / AX810 / DV8947-KIX · Android 11 | 19,04 / 22,32 | 18,21 / 22,97 | 36,46 / 39,64 | 60,34 / 68,57 | 300,42 → 242,88 |
| Realme C11 | 166,56 / 166,76 | 166,53 / 167,05 | 333,10 / 333,46 | 416,40 / 417,21 | 900,09 → 900,17 |
| Poco F6 | 166,36 / 167,75 | 166,43 / 168,32 | 332,73 / 334,26 | 431,53 / 448,47 | 994,90 → 982,26 |

Putaran awal DV8910 dan Realme C11 menuntaskan tiga pengujian sebelum
tenggat keseluruhan tercapai saat pemulihan. Pemulihan dijalankan ulang
dengan fixture khusus arsip. Pada putaran lima menit, pemeriksaan V84
Aman lulus di kedua perangkat sebelum tenggat pada tahap berikutnya.
DV8910 kemudian lulus kedua pemulihan V85 pada build integrasi profile.
DV8910 sempat masuk
`Dreaming` pada putaran awal. Proses fixture yang sama dibawa kembali
ke depan dan melanjutkan uji UI. Nilai sementara stay-awake `7`
dikembalikan ke `0` dan diverifikasi. Proses CCTV tidak terlihat dan
tidak dihentikan.

Realme C11 sudah lulus upgrade, checkout, profil, UI, arsip V84 Aman,
dan pembukaan kembali dari proses Android baru. Pemilik meminta perangkat
untuk pemakaian pribadi. Proses fixture V85 dihentikan dan APK fixture
awal dipasang kembali. APK, berkas awal dan UID lulus verifikasi.
Setelah perangkat tersambung kembali, fixture profile lulus pemulihan
V85 Aman dan Sederhana. Ketiga revisi karyawan, status aktivasi fitur
dan integritas foreign key terverifikasi. APK fixture sebelumnya
dipasang kembali dan sidik jari berkas awal serta UID cocok.
Poco F6 menerima satu pembaruan in-place paket
`com.example.kasir_app.skybee` dari +79/V84 ke +80/V85 setelah
commit penutupan `c96628b`. Checkpoint terenkripsi, sertifikat, UID
dan 169 berkas sebelum startup lulus verifikasi. Migrasi mempertahankan
fakta pada 222 tabel awal. Startup Kasir, pemeriksaan 225 tabel, foreign
key dan `quick_check` lulus. Sebelas berkas paket operasional cocok.
[Bukti pemasangan](evidence/m517/rollout-poco-80.json).

Temuan selama verifikasi mencakup constraint hubungan akun yang menolak
pengakhiran profil bertaut pada prototipe. Constraint diperbaiki dan uji
pengakhiran, pemulihan serta profil tanpa hubungan lulus. Tenggat
runner dan tenggat lima menit pada fixture pemulihan menyebabkan dua
putaran berhenti sebelum seluruh arsip diuji. Uji terpisah menyelesaikan
penerimaan DV8910 dan Realme C11.
Regresi perangkat keras printer dan soak historis tetap memakai
keputusan Pemilik pada [penerimaan M5.16.4](M5164_ACCEPTANCE.md).
