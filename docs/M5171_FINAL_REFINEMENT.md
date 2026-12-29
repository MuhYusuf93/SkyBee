# Penyempurnaan dan verifikasi M5.17.1

**Status OPEN.** Baseline `4a0a979`, `0.5.17+82 / V86`, dengan
implementasi aplikasi `ae871c1`. Kandidat `0.5.17+83 / V87` melanjutkan
M5.17.1. [Penerimaan baseline](M5171_ACCEPTANCE.md).

## Kontrak kandidat

- V87 menyimpan kebijakan kalender dengan zona dan tanggal efektif.
  Kebijakan eksplisit pertama berlaku pada tanggal toko saat dicatat.
  Perubahan berikutnya berlaku pada tanggal kerja berikutnya. Aktivasi
  akses dan keamanan tetap mengikuti konfigurasi saat eksekusi. Sesi
  terbuka memakai jam, zona dan aturan yang sudah dibekukan.
- V86 tidak menyimpan rangkaian kebijakan. Tanggal sebelum bukti pertama
  tidak diberi alfa definitif. Periode assignment lama hanya diisi saat
  sesi historis menunjuk periode yang sama. Assignment yang belum
  mempunyai bukti tetap tersedia sebagai rujukan dan ditandai untuk
  tinjauan. Pola baru tidak diwarisi oleh periode kerja kembali.
- Salin seminggu penuh menampilkan jadwal tujuan dan penggantinya.
  Hari kosong menjadi pengosongan jadwal, terpisah dari hari libur.
  Preview diperiksa ulang dan seluruh penyalinan berada di satu transaksi.
- Persetujuan cuti setengah hari membagi durasi interval shift terjadwal
  menjadi dua bagian berurutan. Jeda antarsplit tidak dihitung. Istirahat
  tetap berupa pengurang durasi bila jamnya tidak dijadwalkan. Basis
  interval persetujuan disimpan sebagai instant UTC sesuai zona jadwal.
  Cuti lama tanpa basis yang dapat direkonstruksi dan cuti tanpa jadwal
  tetap dicatat sebagai keputusan administratif.
- Permintaan lembur manual berdurasi saja tidak dapat membuktikan sumber
  kedua. Persetujuan yang bertabrakan ditolak. Interval kegiatan terpisah
  dapat direkam secara eksplisit. Keputusan lama yang ambigu atau
  merujuk revisi sesi usang tetap terbaca sebagai fakta untuk tinjauan.
- Validator staging memutar ulang kandidat lembur dari event pada revisi
  sesi sumber. Referensi sumber, event, proyeksi, persetujuan dan perubahan
  riwayat diperiksa sebelum database dipromosikan. Amplop arsip, kunci
  dan mekanisme promosi mengikuti kontrak yang sudah ada.
- Rekap dan ekspor menambahkan pembacaan hari terjadwal tanpa membuat
  sesi fiktif. Durasi XLSX berupa sel angka dengan format `[h]:mm:ss`.
  Rentang cuti dipotong pada pilihan laporan. Kandidat sesi dan
  persetujuan administratif terlihat terpisah untuk menghindari hitung
  ganda. Tidak ada perhitungan upah atau posting keuangan karyawan.
- Absensi cepat memakai verifikasi PIN/kartu atau hubungan akun Pemilik.
  Konteks dan tindakan yang sah baru tampil sesudah verifikasi. Izin
  sementara berlaku untuk satu tindakan sampai 30 detik. Commit
  memeriksa kembali status, kredensial, sesi dan generasi database. Sesudah
  commit, formulir menampilkan **Absensi berhasil dicatat** bersama status
  baru dalam konfirmasi yang terbaca pembaca layar.

## Temuan audit

| Temuan | Reproduksi dan perubahan | Bukti atau pekerjaan tersisa |
| --- | --- | --- |
| 9.1 Kebijakan historis | V86 menghapus alfa lama setelah mode diubah ke Bebas. V87 memakai kebijakan efektif per tanggal. | `R01` otomatis. Variasi lintas zona, restart dan arsip ditinjau di matriks. |
| 9.2 Periode kerja | V86 membawa pola tanpa akhir ke periode kerja kembali. V87 mengikat pola ke periode sumber, mempertahankan pola lama dan memeriksa preview salin. | `R04`, suite jadwal dan split shift. Migrasi assignment tanpa bukti perlu tinjauan. |
| 9.3 Cuti setengah hari | V86 mengecualikan alfa sepanjang hari dan menandai aktual di hari cuti sebagai konflik. V87 memakai interval tetap dari persetujuan. | `R07` memeriksa alfa sebagian, hadir di bagian sah dan rekap. |
| 9.4 Lembur ganda | V86 menerima persetujuan 120 menit manual setelah 120 menit dari sesi yang sama. Kandidat mewajibkan dasar terpisah untuk persetujuan kedua. | `R10` menguji penolakan dan persetujuan interval lain. |
| 9.5 Replay lembur | V86 menerima arsip dengan 600 menit padahal sumber menghasilkan 120 menit. Kandidat memvalidasi replay setiap revisi sumber. | `R13` host dan fixture arsip autentik native/Web. |
| 9.6 Rekap dan ekspor | V86 membaca sesi saja dan mengekspor angka milidetik mentah. Kandidat menyertakan hari terjadwal, durasi numerik dan dasar sumber. | Uji rekap, ekspor XLSX, dan dataset kinerja. |
| 9.7 Pagination | UI lama berhenti pada batas halaman pertama. Kandidat menyediakan navigasi paginasi, filter dan pencarian. | `R19` menguji 53 template dan 102 pengajuan. |
| 9.8 Absensi cepat dan jadwal | UI lama menampilkan aksi sebelum verifikasi. Kandidat memakai konteks berizin dan preview salin minggu. | `R21`, widget dan fixture fisik. Audit rotasi masih perlu cakupan tambahan. |
| 9.9 Kinerja | Restore lama mengambil event, reversal dan snapshot shift per sesi. Kandidat membacanya per kelompok 64 sesi. Rekap sesi per 150 dan tampilan tanggal batch memakai sampai 125 lookup efektif. | Perbandingan memakai mode dan dataset yang sama. Ukuran sampel kecil memberi p95 berupa nilai hangat tertinggi. |
| 9.10 Penutupan | Bukti dari baseline, putaran baru, donor asli dan daftar gerbang dicatat terpisah. | `.skybee` menunggu penutupan seluruh gerbang. |

## Matriks verifikasi penyempurnaan

Status **PARTIAL** berarti sebagian skenario mempunyai bukti. Status
**BLOCKED** berarti suatu prasyarat verifikasi belum tersedia.
Baseline dicatat pada [bukti kandidat V86](evidence/m5171/platforms.json).

| ID | Status | Cakupan uji kandidat |
| --- | --- | --- |
| R01 | PASS | Fixture `m5171_refinement` membuktikan alfa tetap setelah perubahan mode. |
| R02 | PARTIAL | Uji host meliputi Bebas → Jadwal Tetap, toggle flag, Jakarta → Makassar saat sesi aktif, penutupan lintas tengah malam, serta validasi staging. Pemulihan arsip dengan urutan perubahan yang sama belum diuji. |
| R03 | PASS | Migrasi file V86 menguji dua assignment, dengan dan tanpa referensi dari sesi. Snapshot asli bertahan dan jadwal tanpa bukti diberi tanda tinjauan. |
| R04 | PASS | Pola lama tetap dapat dilihat dan tidak aktif pada rehire. |
| R05 | PARTIAL | Koreksi akhir dan lintas tengah malam pada domain. Skenario gabungan dengan nonaktif, aktif kembali dan legacy masih perlu. |
| R06 | PARTIAL | Suite jadwal menguji hari kosong yang menimpa pola, split, libur serta penolakan preview usang. Cakupan dialog pada perangkat masih terpisah. |
| R07 | PASS | Cuti pagi, alfa sebagian, masuk tepat batas bagian sore serta ekspor unit hari diuji melalui sumber yang sama. |
| R08 | PARTIAL | Uji domain memeriksa split, shift malam, batas tengah malam, dan istirahat tetap tanpa waktu terjadwal. Skenario kalendar perangkat terpisah. |
| R09 | PARTIAL | Pending, approve, pembatalan, kuota dan retry sudah memiliki cakupan domain. Dinas luar dan lintas tahun perlu skenario tambahan. |
| R10 | PASS | Persetujuan kedua dengan durasi saja ditolak. |
| R11 | PARTIAL | Interval terpisah yang sah disetujui dan valid saat replay staging. Varian batal dan terbit ulang masih perlu. |
| R12 | PARTIAL | Revisi usang ditandai. Seluruh variasi reversal dan koreksi kelayakan masih perlu digabung. |
| R13 | PASS | Fixture domain, Chromium dan Android menolak manipulasi kandidat lembur pada arsip autentik. Pemeriksaan staging mencapai validator bisnis dan penerima tetap utuh. |
| R14 | PARTIAL | Referensi, sumber berbeda dan cap durasi diuji. Staging juga menolak revisi kebijakan mundur walau SQLite dan foreign key lulus. Kombinasi approval duplikat dan referensi rusak di arsip autentik belum lengkap. |
| R15 | PARTIAL | Fixture native memeriksa replay approval pada revisi sebelum koreksi. Varian reversal/rehire masih perlu. |
| R16 | PARTIAL | Uji Windows membandingkan tujuh tanggal, status dashboard/rekap, satu reversal, tiga keputusan dan total numerik XLSX sebesar 20 jam. Render Chromium memeriksa contoh terpisah. Gabungan dengan seluruh variasi split/malam belum lengkap. |
| R17 | PARTIAL | Uji oracle memotong cuti tiga hari di batas tahun, menghitung setengah hari, dan mengecualikan pending serta pembatalan. Gabungan keputusan dengan total siap tinjau masih perlu diuji. |
| R18 | PARTIAL | XLSX diuji sebagai sel durasi numerik dan formula injection. Fixture juga memeriksa total 32 jam dan perbedaan sel kosong dengan nol. |
| R19 | PARTIAL | 53 template, 102 permintaan, filter pending dan pengambilan lintas halaman di service. Perlu bukti interaksi UI halaman akhir. |
| R20 | PARTIAL | Scope Pemilik, cursor stabil dan refresh sesudah keputusan. Skenario data berubah saat halaman terbuka masih perlu. |
| R21 | PARTIAL | Verifikasi, satu tindakan, revocation dan pemisahan role diuji. Uji widget memeriksa satu event kartu dan konfirmasi hanya sesudah tersimpan. Bukti hardware dan keputusan Pemilik dicatat terpisah. |
| R22 | PARTIAL | Uji swap memeriksa kedua override, alasan tersimpan, waktu audit dan peran Pemilik. Kebijakan sesi Kasir diuji terarah. Provenance pengaju dan variasi operator bersama masih terbuka. |
| R23 | PARTIAL | Fixture sebelum/sesudah dengan 100 karyawan dan 178.182 event. Dataset administrasi padat belum memenuhi cakupan final. |
| R24 | BLOCKED | Arsip biasa lulus staging dan promosi. Fixture besar Realme mencapai batas 26 menit ketika membuat backup, sehingga inspeksi, promosi, dan pengukuran resource akhir belum tercapai. |
| R25 | PARTIAL | Repo dan sumber donor asli diidentifikasi. Matriks perangkat V87 dan bukti A01–A49 di bawah. |
| R26 | BLOCKED | Pembaruan mandiri menunggu seluruh gerbang penutupan. |

## Matriks skenario awal

| ID | Status | Bukti atau sisa penerimaan |
| --- | --- | --- |
| A01 | PASS | `m5171_migration_test` mempertahankan nilai OFF dan revisi. |
| A02 | PARTIAL | Aktivasi Custom diuji; exit onboarding dan akses awal Kasir pada kandidat perlu diverifikasi bersama. |
| A03 | PARTIAL | Domain menolak mematikan fitur saat sesi aktif. Kombinasi reset preset masih perlu. |
| A04 | PASS | Fixture core membuktikan profil tanpa akun dapat absen dengan PIN/kartu. |
| A05 | PARTIAL | Grant PIN terpisah dan kebijakan Pemilik tertaut diuji. Operator bersama perlu uji lengkap. |
| A06 | PASS | `m5171_policy_test` memeriksa percobaan, cooldown persisten dan reset. |
| A07 | PARTIAL | QR/Code 128 lulus dekode digital. Kamera fisik Poco lulus hingga satu event kartu tersimpan. Pemilik melaporkan 44 karakter lengkap dari Code 128 berdensitas lebih rendah. |
| A08 | PARTIAL | Widget HID, kontroler barcode dan SQL Kasir lulus pada cakupan yang tercatat. Hasil fisik Code 128 terbaru belum menunjukkan urutan input dan satu commit pada formulir absensi. |
| A09 | PASS | `m5171_suite` memeriksa mode Bebas tanpa jadwal. |
| A10 | PARTIAL | Pola, batch, salin minggu dan libur pada suite jadwal. Lihat R06. |
| A11 | PARTIAL | Lintas malam dan tanggal asal diuji. Kombinasi seluruh varian lintas tanggal masih perlu. |
| A12 | PASS | Split shift, batas menyentuh dan overlap pada suite jadwal. |
| A13 | PARTIAL | Assignment dan swap append-only. Audit pengaju dan rotasi perlu bukti tambahan. |
| A14 | PARTIAL | Replay fixed/actual dan istirahat tidak sah. Variasi penuh multiple break masih perlu. |
| A15 | PASS | Core memeriksa 9 jam hadir, 1 jam istirahat, 8 jam bersih. |
| A16 | PASS | `m5171_policy_test` menguji toleransi di bawah, tepat dan di atas ambang. |
| A17 | PASS | Policy fixture memeriksa terlambat dan pulang awal pada sesi yang sama. |
| A18 | PARTIAL | Retry, operasi ganda, PIN cooldown dan replay grant. Race antarproses masih perlu. |
| A19 | PARTIAL | Incomplete, interval manual dan larangan pulang saat istirahat. Layar kasus panjang masih perlu uji. |
| A20 | PARTIAL | Bukti V86 tersedia. Hasil restart V87 tercatat per perangkat. |
| A21 | PASS | Absensi dan rekap memakai SQL lokal. Ekspor browser tersedia di fixture offline. |
| A22 | PARTIAL | DST dan clock rollback di policy fixture. Kombinasi reboot dan anomali perlu bukti tambahan. |
| A23 | PARTIAL | Jadwal, libur, half-day, alfa dan kategori administratif. Perlu oracle seluruh kategori bersama. |
| A24 | PARTIAL | Kuota, half-day, retry dan pembatalan di core. Cakupan lintas tahun masih perlu. |
| A25 | PASS | Core menjaga kehadiran saat cuti dan R07 memeriksa overlap yang sah. |
| A26 | PASS | R10 menyiapkan kandidat 120 menit dan memeriksa persetujuan, serta menolak duplikasi. |
| A27 | PASS | Policy dan R11 memeriksa lembur manual dan interval independen. |
| A28 | PASS | Koreksi, versi asli dan alasan diperiksa di core. |
| A29 | PARTIAL | Core menguji grant ditolak. Seluruh kombinasi arsip/overlap memerlukan bukti tambahan. |
| A30 | PARTIAL | Warning/gate/pintasan, akun Pemilik dan override pada policy fixture. Penerimaan alur UI aktual masih terbuka. |
| A31 | PASS | Policy dan regresi laci menguji bahwa absensi tidak menutup atau membuat transaksi laci. |
| A32 | PARTIAL | Sumber rekap terpusat, XLSX/PDF dan hari tanpa sesi. Lihat R16–R18. |
| A33 | PARTIAL | Gate Pemilik dan proteksi generasi pada export. Perlu interaksi perangkat lintas role. |
| A34 | PARTIAL | Fresh/upgrade diuji di host. Restore V87 dicatat per perangkat dan platform. |
| A35 | PARTIAL | Fixture 100 karyawan/3 tahun. Dataset administrasi realistis masih harus diperluas. |
| A36 | PARTIAL | Scanner/lock/drawer dan Kasir campuran pada benchmark. Hasil perangkat per tahap. |
| A37 | PARTIAL | Kebijakan efektif dan snapshot lintas malam. Kombinasi zona dan mode lama perlu validasi. |
| A38 | PARTIAL | Jalur Settings Search yang sama dan widget kalender. Navigasi adaptif V87 perlu penerimaan fisik. |
| A39 | PARTIAL | Koreksi event, replay dan staging. Cakupan seluruh corrupt source belum lengkap. |
| A40 | PASS | Data sumber saja, tanpa perhitungan upah, posting atau jurnal otomatis. |
| A41 | PARTIAL | Koreksi start/end dan periode kerja kembali diuji terpisah; kombinasi batas dan approval diperlukan. |
| A42 | PARTIAL | Shared-role dibatasi di service. Penerimaan lintas role aktual masih terbuka. |
| A43 | PARTIAL | Sesi asli dilindungi dan restart diuji pada fixture. Varian semua revocation belum lengkap. |
| A44 | PARTIAL | Shift malam dan batas akhir kerja diuji. Varian split bersama crossing masih terbuka. |
| A45 | PARTIAL | Revisi sumber dan approval usang. Seluruh variasi perubahan atribut dan template belum digabung. |
| A46 | PARTIAL | Widget kalender, tanggal kabisat dan pembatalan. Rencana mendatang lintas tahun pada core. |
| A47 | PASS | Poco F6 berhasil memulihkan keempat arsip asli: +80 Aman/Sederhana dan +81 Aman/Sederhana. |
| A48 | PARTIAL | Kandidat palsu dan proyeksi rusak diuji. R13 membuktikan penolakan kandidat manipulasi dan keutuhan database penerima. Varian histori dan duplikasi struktural masih perlu. |
| A49 | PARTIAL | Benchmark batch tiga tahun, histori, dan rekap. Data padat serta arsip besar masih perlu. |

## Asal arsip, isolasi, dan bukti terukur

- Donor +80 menggunakan source rilis `9e5bfb7`, donor +81 menggunakan
  `c8bde85`. Setiap build menggunakan worktree pada commit rilis dan
  menambahkan harness `m5171_historical_donor.dart` saja. Service
  produksi membuat file Aman dan Sederhana dari toko sintetis. Salinan
  lokal diperiksa terhadap SHA-256 perangkat.
- Penerima V87 mempromosikan keempat arsip pada Poco F6. Fixture
  memeriksa revisi jabatan sebelum dan sesudah koreksi, kelayakan tanggal,
  hubungan akun Pemilik, flag default, `foreign_key_check`, dan
  `quick_check`. Data penerima memakai database sintetis SQLCipher.
- Chromium menerima arsip V87, mengembalikan riwayat sesi serta dua
  keputusan administratif, dan menghasilkan XLSX serta PDF. Render
  PDF bahasa Indonesia diperiksa pada satu halaman melalui Poppler.
  Rekap menampilkan 8 jam, kandidat lembur 1 jam, persetujuan 45 menit
  dan cuti 0,5 hari. Arsip autentik yang
  mengubah kandidat lembur ditolak sebelum promosi. Unduhan PDF preset
  offline cocok dengan sumber bundel.
- Penolakan arsip palsu menggunakan pemeriksaan bisnis setelah pengujian
  integritas SQLite. Percobaan Web pertama tertahan pada pemeriksaan
  schema ketika harness membuat ulang trigger dengan teks berbeda.
  Pengulangan mempertahankan DDL sumber dan mencapai validator lembur.
- APK kandidat fisik pertama tertahan oleh guard nama berkas fixture.
  Percobaan donor +80 pertama tertahan oleh input kode karyawan yang
  kosong pada setter. Kedua percobaan memulihkan APK dan sidik jari awal
  sebelum harness diperbaiki.
- Setelah fixture fisik berhasil tampil, binding uji perlu meneruskan
  sentuhan dari perangkat. Dua percobaan dihentikan untuk memperbaiki
  binding frame dan input. Saat dua runner Poco sempat tumpang tindih,
  APK asli dipulihkan kembali secara in-place. UID yang sama, 3.238
  hash berkas, dan paket operasional lulus verifikasi saat pemulihan.
- Pada Poco F6, Code 128 berdensitas rendah terbaca oleh scanner fisik.
  Pemeriksaan field fixture mengonfirmasi hanya 43 dari 44 karakter tiba,
  dengan karakter terakhir terlewat. Formulir menolak kredensial tersebut
  dan mengosongkan PIN. Pemindaian QR berikutnya mengisi kode lengkap,
  memverifikasi PIN, dan menampilkan nama sintetis serta aksi **Absen masuk**
  pada formulir yang sama.
- Pemilik melaporkan tindakan absensi sebelumnya berhasil dan indikatornya
  kurang jelas. Pemilik mengecualikan pengulangan fisik khusus untuk pesan
  **Absensi berhasil dicatat**. Uji widget memeriksa pesan hanya muncul
  sesudah satu baris `arrive` dengan metode `card` tersimpan. Hasil ini
  melengkapi bukti widget dan tidak mengganti status pengiriman Code 128
  standar yang terpotong pada scanner peserta. Pemilik kemudian meminta
  pengujian fisik kamera secara terpisah. Fixture kamera Poco F6 lulus
  pada 03.15 WIB, 29 Desember 2026. Kamera fisik membaca QR, layar
  menerima kode, PIN terverifikasi, dan satu event `arrive`/`card`
  tersimpan tanpa membuka akses Kasir. Runner memulihkan APK lama dan
  memverifikasi UID, sidik jari berkas, serta kedua paket terlindungi.
- Regresi Windows lulus 76 uji setelah pengulangan berurutan. Empat uji
  tambahan mencakup migrasi, salin minggu serta XLSX, dan dua uji tambahan
  memeriksa interval split/malam dan potongan hari cuti pada rekap. Percobaan
  paralel awal melewati batas waktu 30 detik pada satu uji laci. Fixture
  Android pertama juga mencapai batas 30 detik pada subuji baru di
  DV8910 dan Realme. Pengulangan memakai batas waktu yang mencakup
  penyiapan SQLCipher dan derivasi PIN.
- Pengukuran pertama V87 mempercepat rekap bulanan, tetapi menemukan
  regresi dashboard hari dengan data. SQLite memilih indeks karyawan saat
  filter tanggal berbentuk rentang, sehingga kueri membaca histori karyawan
  yang lebih luas. Pengulangan `EXPLAIN QUERY PLAN` menggunakan 78.400 sesi
  dan 25 karyawan tiap batch. Predikat daftar satu sampai lima tanggal
  menggunakan `attendance_report_period` dengan pasangan tanggal–karyawan
  dan menghasilkan baris yang sama. Pengukuran SQL host terpisah dari
  durasi dashboard penuh pada perangkat Android.
- Detail per perangkat, fase, digest APK, bukti lingkungan, benchmark dan
  riwayat pengulangan tersedia pada [hasil V87](evidence/m5171-refinement/results.json).

## Perangkat dan pengukuran

| Perangkat | Arsip terenkripsi dan UI | Bukti khusus |
| --- | --- | --- |
| DV8910 (hardware) / AX810 (reported model) / DV8947-KIX (reported device), Android 11 | Aman/Sederhana V85 dan V87, penolakan arsip kandidat lembur palsu, kalender, input sintetis dan restart lulus. | CCTV dikembalikan ke foreground tanpa force-stop. Runner membandingkan nilai stay-awake awal dan akhir. |
| Realme C11 (RMX3231), Android 11 | Aman/Sederhana V85 dan V87, penolakan arsip kandidat lembur palsu, kalender, input sintetis dan restart lulus. | Arsip besar mencapai batas waktu pada pembuatan backup. APK awal, UID dan sidik jari fixture terverifikasi sesudahnya. |
| Poco F6 | Domain, Aman/Sederhana V85 dan V87, penolakan arsip kandidat lembur palsu, kalender, input sintetis, restart, donor +80/+81 dan kamera fisik lulus. | Kamera memakai satu event yang disimpan. Insiden ANR dekat pelepasan USB ada pada baseline. Fase kamera, restart dan domain V87 mencatat nol ANR sebelum cleanup. |

Putaran restart awal DV8910 dan Realme berhenti pada guard token fixture.
Pengulangan memakai token timestamp 13 digit dan mekanisme restart yang
memeriksa perubahan PID. Pada putaran domain DV8910 dan Realme, sembilan
uji per perangkat selesai sebelum marker akhir ikut menjalankan setup
SQLCipher dan PIN lalu mencapai batas 30 detik. Marker sekarang terpisah
dari setup skenario. Pengulangan pada Poco F6 lulus dengan marker akhir,
dan APK lama terverifikasi sesudah pemulihan.

Benchmark profile memakai 100 karyawan, 78.400 sesi, 178.182 revisi
event dan 11 keputusan administratif pada fixture pembanding. Setiap
ukuran terdiri dari satu panggilan pertama dan enam panggilan hangat.
p95 adalah perkiraan dari enam sampel hangat. Output ukuran dan seluruh
seri waktu tersedia pada bukti JSON. Dataset ini menguji rekap bulanan,
dashboard, XLSX, scanner Kasir, pencarian cepat dan checkout. Cakupan
keputusan padat dan promosi arsip ditinjau terpisah.

| Perangkat | Rekap bulanan p95 V86 → V87 awal → koreksi | Dashboard p95 V86 → V87 awal → koreksi |
| --- | ---: | ---: |
| DV8910 | 6,74 → 4,52 → 4,50 dtk | 0,40 → 6,56 → 0,42 dtk |
| Realme C11 | 6,68 → 4,63 → 4,65 dtk | 0,33 → 7,96 → 0,35 dtk |
| Poco F6 | 7,00 → 4,24 → 3,90 dtk | 0,38 → 1,85 → 0,38 dtk |

V87 awal pada tabel adalah hasil sebelum predikat tanggal dashboard
diperbaiki. Versi pembanding mengukur jalur Kasir dengan fixture yang sama.
Pada putaran akhir, p95 checkout dalam detik adalah 1,020 → 1,019
untuk DV8910, 0,851 → 0,866 untuk Realme, dan 0,933 → 0,915 untuk Poco.
p95 scanner Kasir bergeser paling banyak 0,003 detik, sedangkan p95
pencarian cepat tetap sekitar 0,28 detik untuk DV8910 dan 0,23 detik
untuk kedua telepon. Ketiga runner memverifikasi pemulihan APK fixture
dan sidik jari berkas sesudah pengukuran akhir.

Uji A49/R24 pada Realme menyiapkan 100 karyawan, 78.400 sesi, 156.800
event dan 300 keputusan cuti. Penyiapan serta pembacaan rekap selesai
pada 923,1 detik. Berkas sumber terukur 95.367.168 byte dan salinan
database 90.030.080 byte sempat terlihat selama pembuatan backup. Fixture
berhenti pada 1.560 detik tanpa marker ekspor selesai, inspeksi atau
promosi. APK sebelumnya dan 1.429 berkas awal terverifikasi. Pada
diagnostik SQLite host yang terpisah, pemindaian seluruh baris memakai
OFFSET dan predikat keyset dengan kolasi eksplisit. Keyset dengan kolasi
bawaan primary key memakai pencarian indeks serta memberi urutan yang
sama. Profiling tahap backup di SQLCipher masih diperlukan untuk
menetapkan penyebab waktu habis pada perangkat.

## Pengulangan pembacaan Cashcow HC-4208DB

Pemilik mencoba layar PC pada kecerahan maksimum, dengan variasi jarak
dan zoom. ZXing-C++ membaca kedelapan PNG secara independen. Nilai
sintetis, dimensi, dan hash berkas dicatat dalam [bukti pengulangan
scanner](evidence/m5171-refinement/scanner-owner-retest.json).

| Berkas | Perbandingan |
| --- | --- |
| `scanner-code128-low-density.png` | Pemilik melaporkan 44 karakter, sama persis dengan hasil digital. Bukti lama 43 karakter tetap berlaku untuk percobaan sebelumnya. |
| `scanner-code128-trailing-space-diagnostic.png` | Pemilik melaporkan 44 karakter yang sama. Hasil digital memuat 45 karakter termasuk spasi terakhir, yang tidak muncul pada hasil yang disampaikan. |
| `scanner-code128-diagnostic.png` | Pemilik melaporkan 10 digit, sama persis dengan hasil digital. |
| `scanner-code128-diagnostic-alt.png` | Hasil digital hanya `1234567897`. Hasil yang disampaikan sama dengan hasil uji pendek pertama diikuti hasil uji alternatif. Ini konsisten dengan isi field yang bertambah, tetapi field dan event HID tidak teramati. |
| `camera-qr.png` | Berkas lokal berisi token fixture kamera dengan akhiran `b2` berulang. Nilai yang disampaikan memakai rangkaian digit kartu scanner dan prefiks huruf kecil. Bukti QR fisik yang telah lulus dicatat pada fixture terpisah. |
| `scanner-code128.png`, `scanner-code128-large.png`, `scanner-code128-print.png` | Scanner Pemilik tidak membaca ketiganya. Ketiganya lulus dekode digital dan memiliki 284 transisi bar horizontal dari pola yang sama. Varian berdensitas lebih rendah memiliki 170 transisi. |

Pengulangan membuktikan pembaca fisik dapat menghasilkan kode lengkap
dengan varian tertentu. Kondisi pemindaian berbeda antargambar, termasuk
pengodean, dimensi, dan kepadatan bar. Penyebab karakter hilang pada
percobaan sebelumnya belum terisolasi. Pembuktian berikutnya memakai
kartu standar berdensitas rendah yang sama pada field teks netral yang
kosong dan pada formulir fixture absensi, dengan pemeriksaan jumlah
karakter, terminator, dan satu event setelah verifikasi.

## Gerbang penutupan yang masih terbuka

- Verifikasi transmisi Code 128 hingga satu event pada fixture absensi.
  Pembacaan fisik terbaru menghasilkan 44 karakter pada varian standar
  berdensitas rendah. Uji kamera QR sudah berdiri sendiri dan lulus.
- Lengkapi skenario interaksi lintas peran, pengajuan di halaman terakhir,
  dan asal permintaan tukar shift. Audit tindakan Pemilik dan dua perubahan
  jadwal sudah tercatat. Identitas pengaju yang direkam Pemilik masih
  memerlukan representasi yang dapat dilacak.
- Lengkapi variasi yang ditandai `PARTIAL`, terutama replay arsip dengan
  sumber ganda atau periode yang berubah, kombinasi laporan PDF lintas
  minggu, serta benchmark dengan keputusan administratif padat.
- Pembaruan mandiri `.skybee` menunggu status CLOSED. Pembuatan dan
  verifikasi paket lokal `0.5.17+83` telah dilakukan.
