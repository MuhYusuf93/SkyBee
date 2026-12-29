# Penyempurnaan dan verifikasi M5.17.1

**Status CLOSED.** Baseline `4a0a979`, `0.5.17+82 / V86`, dengan
implementasi aplikasi `ae871c1`. Kandidat `0.5.17+83 / V87` melanjutkan
M5.17.1. Tindak lanjut `0.5.17+84 / V88` dimulai dari `8fd1e62`
pada `main`. Perubahan utama ada pada `6918c64` dan penyegaran
formulir laci saat kembali dari Absensi pada `119d2bc`.
Matriks berikut menyertakan bukti baru dan masih
mempertahankan hasil historis V87. [Penerimaan baseline](M5171_ACCEPTANCE.md).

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
| 9.8 Absensi cepat dan jadwal | UI lama menampilkan aksi sebelum verifikasi. Kandidat memakai konteks berizin dan preview salin minggu. | `R21`, widget dan fixture fisik, serta `R22` untuk rotasi dan audit tukar shift. |
| 9.9 Kinerja | Restore lama mengambil event, reversal dan snapshot shift per sesi. Kandidat membacanya per kelompok 64 sesi. Rekap sesi per 150 dan tampilan tanggal batch memakai sampai 125 lookup efektif. | Perbandingan memakai mode dan dataset yang sama. Ukuran sampel kecil memberi p95 berupa nilai hangat tertinggi. |
| 9.10 Penutupan | Bukti dari baseline, putaran baru, dan donor asli dicatat terpisah. | Penerimaan teknis lulus. Lihat hasil pemasangan pada R26. |

## Matriks verifikasi penyempurnaan

Status **PARTIAL** berarti sebagian skenario mempunyai bukti. Status
**BLOCKED** berarti suatu prasyarat verifikasi belum tersedia.
Baseline dicatat pada [bukti kandidat V86](evidence/m5171/platforms.json).

| ID | Status | Cakupan uji kandidat |
| --- | --- | --- |
| R01 | PASS | Fixture `m5171_refinement` membuktikan alfa tetap setelah perubahan mode. |
| R02 | PASS | Uji host meliputi perubahan mode, flag dan zona saat sesi aktif. Restore Aman/Sederhana pada DV8910 mempertahankan urutan kebijakan dan penutupan lintas tengah malam dengan zona dan mode awal. |
| R03 | PASS | Migrasi file V86 menguji dua assignment, dengan dan tanpa referensi dari sesi. Snapshot asli bertahan dan jadwal tanpa bukti diberi tanda tinjauan. |
| R04 | PASS | Pola lama tetap dapat dilihat dan tidak aktif pada rehire. |
| R05 | PASS | Uji host meneruskan dataset V86 yang bermigrasi ke V88 melalui nonaktif, aktif kembali pada periode yang sama, koreksi tanggal akhir, dan kerja kembali pada periode baru. Jadwal legacy berjalan hanya dengan bukti periode yang cocok, dan histori event awal tetap sama. |
| R06 | PASS | Suite jadwal memeriksa preview dan commit satu minggu berisi split, libur dan hari kosong yang menimpa pola target aktif. Preview usang dan batch overlap ditolak. |
| R07 | PASS | Cuti pagi, alfa sebagian, masuk tepat batas bagian sore serta ekspor unit hari diuji melalui sumber yang sama. |
| R08 | PASS | Uji host memeriksa setengah hari sore pada split dan shift malam, dengan batas tengah malam, istirahat tetap dan toleransi. Basis interval tersimpan, 3 jam 30 menit aktual dihitung, dan hadir hingga batas cuti tidak menimbulkan konflik. |
| R09 | PASS | Host memeriksa permintaan lintas tahun, kuota tahunan terpisah, kegagalan tanpa pemakaian kuota, approval idempotent, pengembalian kuota setelah batal, serta dinas luar tanpa alfa atau konflik kehadiran palsu. |
| R10 | PASS | Persetujuan kedua dengan durasi saja ditolak. |
| R11 | PASS | Uji host mencakup pembatalan, retry, pengajuan ulang berinterval dan riwayat tiga status. Restore Chromium mempertahankan sumber yang dibatalkan dan dua interval sah yang disetujui terpisah. |
| R12 | PASS | Restore Android mempertahankan persetujuan pada revisi sebelum koreksi dengan tanda tinjauan. Restore Chromium menggabungkan koreksi, reversal dan periode kerja kembali. Kandidat lama dan nilai persetujuan tetap dapat ditelusuri. |
| R13 | PASS | Fixture domain, Chromium dan Android menolak manipulasi kandidat lembur pada arsip autentik. Pemeriksaan staging mencapai validator bisnis dan penerima tetap utuh. |
| R14 | PASS | Chromium menolak arsip autentik berisi persetujuan duplikat, referensi revisi sesi yang tidak ada, dan durasi kandidat palsu. Pemeriksaan struktur arsip tersebut lulus dan penerima tetap pada generasi awal sebelum arsip sah dipromosikan. Native juga membuktikan penolakan kandidat palsu. |
| R15 | PASS | Restore Android memutar ulang persetujuan pada sumber sebelum koreksi. Restore Chromium mempertahankan sumber persetujuan revisi 2, histori sesudah reversal, tanda tinjauan, dan periode kerja baru tanpa mewarisi jadwal lama. |
| R16 | PASS | Uji Windows menggabungkan split dan malam, hadir, alfa, izin/cuti, sakit, libur, pending, incomplete, konflik dan reversal. Rekap serta XLSX cocok dengan oracle 28 jam. Render Chromium memeriksa variasi lintas minggu dan tahun. |
| R17 | PASS | Uji oracle memotong cuti tiga hari di batas tahun dan menghitung setengah hari. XLSX memisahkan 1 dan 0,5 hari dari status pending/batal serta memisahkan kandidat dua jam dan persetujuan 45 menit. |
| R18 | PASS | XLSX menguji sel durasi numerik, format `[h]:mm:ss`, total >24 jam, sel kosong dan nol, serta input berawalan formula sebagai teks. Empat halaman PDF Chromium mencantumkan 42 sesi dengan total 336 jam dan kandidat serta persetujuan lembur terpisah. |
| R19 | PASS | Service memuat 53 template dan 102 permintaan melalui cursor. Widget meninjau halaman terakhir, mempertahankan pilihan saat kembali, menyetujui 40 menit dari filter pending, serta menemukan perubahan arsip template setelah refresh. |
| R20 | PASS | Widget menyembunyikan daftar ketika grant Pemilik dikunci dan menangani arsip saat halaman terbuka. Uji akar aplikasi juga memastikan notifikasi penggantian database menutup rute absensi dan mencabut sesi. Promosi arsip diuji pada fixture native dan browser. |
| R21 | PASS | Kamera QR dan scanner Code 128 membuktikan masing-masing satu event pada fixture fisik Poco F6. Host memeriksa pencabutan kredensial, pergantian generasi dan kompetisi dua grant. Ketiga perangkat memverifikasi konteks berizin, HID, deadline monoton, satu tindakan dan peringatan bahwa sesi kas masih terbuka. |
| R22 | PASS | Uji swap memeriksa kedua override, pengaju, audit Pemilik, retry, fakta sesi awal dan penolakan akses dari Kasir/Gudang bersama. Uji role membuktikan batas verifikasi, warning, gate, pintasan dan retensi sesi laci. |
| R23 | PASS | Fixture 11 keputusan mempertahankan workload pembanding. Fixture 300 keputusan lulus di host dan tiga perangkat; perbandingan padat V87/V88 memakai dataset yang sama pada DV8910 dan Poco. P95 rekap Realme pada seri 11 keputusan meningkat, sementara p50, dashboard dan Kasir dicatat terpisah. |
| R24 | PASS | Kandidat V88 menyelesaikan backup autentik, staging, validasi bisnis, promosi dan verifikasi rekap pada Realme C11 dan Poco F6 dengan 100 karyawan, 78.400 sesi, 156.800 event dan 300 persetujuan cuti. Arsip invalid tercakup dalam fixture restore biasa. |
| R25 | PASS | Seluruh A01–A49 lulus dengan bukti kandidat dan bukti terdahulu yang masih relevan. Tiga perangkat, donor asli, migrasi dan pemulihan fixture tercatat di bawah. |
| R26 | PASS | Satu pembaruan mandiri in-place ke +84 lulus di Poco F6 sesudah commit penutupan. Checkpoint, UID, retensi 225 tabel V85, foreign key, `quick_check`, dan startup Kasir terverifikasi. |

## Matriks skenario awal

| ID | Status | Bukti atau sisa penerimaan |
| --- | --- | --- |
| A01 | PASS | `m5171_migration_test` mempertahankan nilai OFF dan revisi. |
| A02 | PASS | Setup Custom baru selesai dengan absensi aktif dan tanpa karyawan atau penugasan. Host membuka layanan Kasir dengan akses pengelolaan terkunci dan menyelesaikan satu checkout. Chromium juga menguji setup Custom dan pemulihan. |
| A03 | PASS | Host memeriksa perubahan Custom → Sederhana ditolak saat sesi terbuka, dapat diterapkan sesudah sesi ditutup, dan reset preset mematikan fitur kembali tanpa menghilangkan histori. |
| A04 | PASS | Fixture core membuktikan profil tanpa akun dapat absen dengan PIN/kartu. |
| A05 | PASS | Grant PIN terpisah dari role Pemilik. Gudang bersama dapat absen dengan identitas karyawan dan tetap berperan Gudang. Grant Pemilik serta pengaturan absensi ditolak untuk role Gudang. |
| A06 | PASS | `m5171_policy_test` memeriksa percobaan, cooldown persisten dan reset. |
| A07 | PASS | QR dan Code 128 lulus dekode digital serta masing-masing mencatat satu event melalui kamera dan scanner fisik pada fixture Poco F6. Lihat catatan pola cetak yang terbaca. |
| A08 | PASS | Cashcow memasukkan seluruh 44 karakter di teks netral dan formulir, dengan satu commit dan akses Pemilik tetap terkunci. Widget memeriksa Enter pada kode lengkap dan parsial. Regresi scanner Kasir tercatat terpisah. |
| A09 | PASS | `m5171_suite` memeriksa mode Bebas tanpa jadwal. |
| A10 | PASS | Pola, batch, libur, override, salin minggu dan preview usang diuji. Lihat R06. |
| A11 | PASS | Sesi aktual lintas malam mempertahankan hari asal. Fixture kebijakan memeriksa 23.00–07.00 berdurasi delapan jam dan laporan menguji lintas tanggal serta split. |
| A12 | PASS | Split shift, batas menyentuh dan overlap pada suite jadwal. |
| A13 | PASS | Swap dan override append-only. Uji V88 memeriksa sumber kedua assignment, tindakan Pemilik, peran bersama yang ditolak, dan sesi yang sudah tercatat tetap sama sesudah swap. |
| A14 | PASS | Replay memeriksa tanpa istirahat, istirahat tetap, dua istirahat aktual, transisi overlap dan waktu negatif yang ditolak. |
| A15 | PASS | Core memeriksa 9 jam hadir, 1 jam istirahat, 8 jam bersih. |
| A16 | PASS | `m5171_policy_test` menguji toleransi di bawah, tepat dan di atas ambang. |
| A17 | PASS | Policy fixture memeriksa terlambat dan pulang awal pada sesi yang sama. |
| A18 | PASS | Replay operation key mengembalikan sesi yang sama. Percobaan ganda dan dua grant yang bersaing hanya menghasilkan satu perubahan. Fixture juga memeriksa Enter berulang dan cooldown PIN. |
| A19 | PASS | Pulang tanpa sesi atau saat masih istirahat ditolak. Sesi terbuka tidak memiliki durasi bersih. Sesi 24 jam lebih satu menit ditandai anomali dengan durasi aktual tetap utuh, dan rekap membedakan sesi belum lengkap dari durasi nol. |
| A20 | PASS | Ketiga perangkat melanjutkan sesi istirahat melalui restart dan upgrade SQLCipher V87 → V88. Empat event dan total bersih delapan jam terverifikasi. |
| A21 | PASS | Absensi dan rekap memakai SQL lokal. Ekspor browser tersedia di fixture offline. |
| A22 | PASS | Uji DST di host. Emulator Android khusus menjalani reboot nyata di antara dua fase fixture. Clock aplikasi sintetis memicu anomali sebelum reboot dan rollback sesudahnya. Event di luar urutan ditolak tanpa mengubah histori, zona awal dipertahankan, dan sesi selesai dengan empat event dan delapan jam bersih. |
| A23 | PASS | Oracle laporan campuran dan uji kuota menguji libur, izin, sakit, cuti, dinas luar, belum hadir/alfa dan mode Bebas. |
| A24 | PASS | Core mencakup kuota, half-day, retry dan pembatalan. Host memeriksa pembagian dan pembatalan penggunaan kuota lintas tahun. |
| A25 | PASS | Core menjaga kehadiran saat cuti dan R07 memeriksa overlap yang sah. |
| A26 | PASS | R10 menyiapkan kandidat 120 menit dan memeriksa persetujuan, serta menolak duplikasi. |
| A27 | PASS | Policy dan R11 memeriksa lembur manual dan interval independen. |
| A28 | PASS | Koreksi, versi asli dan alasan diperiksa di core. |
| A29 | PASS | Koreksi tanpa hak dan koreksi yang bertabrakan dengan sesi lain ditolak tanpa mengubah audit. Perubahan jabatan dan arsip tidak menulis ulang snapshot awal. Pemilik dapat mencatat waktu pulang yang terbukti dengan alasan. |
| A30 | PASS | Policy fixture memeriksa konfigurasi OFF, gate saat ON dan override beralasan. UI asli pada tiga perangkat menguji peringatan Pemilik tertaut, pesan role bersama, pintasan dan kembali ke formulir laci. |
| A31 | PASS | Policy dan regresi laci menguji bahwa absensi tidak menutup atau membuat transaksi laci. |
| A32 | PASS | Dashboard, rekap, XLSX numerik dan PDF lintas halaman memiliki bukti total, pembatalan, konflik, hari tanpa sesi dan keputusan administratif. Lihat R16–R18. |
| A33 | PASS | Gudang mendapat halaman terkunci tanpa aksi PDF/XLSX pada tiga perangkat. Service membatasi akses dan memeriksa generasi. Ekspor berizin diuji dengan data sintetis di host dan Chromium. |
| A34 | PASS | Fresh dan upgrade V85/V86/V87 → V88 diuji di host. Ketiga perangkat lulus upgrade SQLCipher V87 → V88, restart, serta restore Aman dan Sederhana dari V85 dan V88. |
| A35 | PASS | Fixture 100 karyawan, 78.400 sesi dan 178.182 event sepanjang tiga tahun, dengan 300 keputusan administratif, lulus rekap, dashboard dan ekspor di host dan tiga perangkat. |
| A36 | PASS | Regresi scanner/HID, pencarian, checkout, akses dan laci lulus pada cakupan yang terdampak. Suite Windows mencakup transaksi keuangan dan scheduler, dan benchmark Kasir campuran lulus pada tiga perangkat. |
| A37 | PASS | Uji host dan restorenya memeriksa tanggal efektif, perubahan zona/mode saat sesi terbuka, serta snapshot jam, shift dan kalender sebelum perubahan. |
| A38 | PASS | Widget akar aplikasi memakai istilah `jadwal kerja` di Settings Search, membuka pengaturan absensi dan membuktikan data rute lama dibersihkan ketika database diganti. Navigasi/kalendar juga diuji pada bentuk layar berbeda. |
| A39 | PASS | Android dan Chromium memulihkan koreksi event, histori sumber dan tanda tinjauan. Validasi menolak sumber palsu dan arsip dengan referensi rusak. |
| A40 | PASS | Data sumber saja, tanpa perhitungan upah, posting atau jurnal otomatis. |
| A41 | PASS | Fixture V85 → V88 menambah jadwal, sesi dan lembur disetujui, lalu mengoreksi mulai 1 Des → 25 Nov dan akhir 20 Des → 15 Des → 20 Des. Konflik tampil dan hilang sesuai batas, sesi baru yang tidak sah ditolak, histori serta persetujuan awal tetap, dan kerja kembali tidak mewarisi jadwal lama. |
| A42 | PASS | Host menguji dua karyawan berbeda pada role Gudang bersama, Kasir tanpa identitas, dan Pemilik tertaut. Sesi karyawan tetap terpisah, role dan sesi laci sama, dan kehadiran orang lain tidak memenuhi gate Pemilik. UI asli tiga perangkat menguji batas dan pintasan lintas role. |
| A43 | PASS | Core menguji akhir kerja dalam sesi terbuka. Host menguji nonaktif, arsip dan pencabutan PIN ketika sesi masih terbuka, penolakan grant lama, preservasi event asli sesudah reopen, dan penyelesaian manual beralasan oleh Pemilik. Ketiga perangkat menguji restart dalam keadaan istirahat. |
| A44 | PASS | Core membuktikan penutupan shift malam melewati batas Berakhir Kerja. Uji host menggabungkan shift sore dua jam dan shift malam delapan jam pada hari asal yang sama. Konflik masa kerja hanya menandai shift malam, tanpa persetujuan otomatis. |
| A45 | PASS | Host merekam perubahan jabatan dan template sesudah masuk. Snapshot jabatan dan jadwal awal tetap, penyelesaian tercatat terpisah. Restore Android/Chromium mereproduksi versi sumber persetujuan sebelum koreksi, reversal dan kerja kembali. |
| A46 | PASS | Kalender, input tanggal kabisat mendatang dan pembatalan dialog diuji pada tiga perangkat. Core mencakup penugasan lintas tahun. |
| A47 | PASS | Poco F6 berhasil memulihkan keempat arsip asli: +80 Aman/Sederhana dan +81 Aman/Sederhana. |
| A48 | PASS | Native dan Chromium menolak kandidat palsu. Chromium menolak persetujuan duplikat dan referensi revisi rusak meski SQLite lulus. Host juga memeriksa proyeksi overlap serta hubungan swap palsu. |
| A49 | PASS | Benchmark batch tiga tahun mencakup revisi event, koreksi periode, rekap/dashboard/ekspor, ukuran halaman dan regresi Kasir. Backup dan promosi 300 keputusan pada Realme dan Poco mempertahankan data serta hasil rekap. |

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

## Tindak lanjut 9.1–9.10 · V88

| Temuan | Perubahan dan bukti | Status |
| --- | --- | --- |
| 9.1 Scanner | Cashcow membaca kartu Code 128 berdensitas rendah pada dua field. Kode lengkap menghasilkan satu event kartu dan tidak membuka akses Pemilik. Formulir menahan fokus untuk input kartu parsial dan mengabaikan Enter saat PIN kosong. | PASS untuk kartu dan konfigurasi yang diuji. Penyebab hilangnya satu karakter pada percobaan lama belum terisolasi. |
| 9.2 Backup besar | `backup_service.dart` memisahkan ekspor, pemindaian, validasi dan promosi. `database_validation.dart` memakai primary key BINARY yang cocok dengan definisi tabel, dan validasi overlap memakai rentang indeks waktu mulai. Uji host mencocokkan digest dengan urutan asli, termasuk batas halaman dan kunci sesi NULL. | PASS. Realme dan Poco mencapai promosi, laporan cocok, dan paket fixture sebelumnya terverifikasi. |
| 9.3 Domain perangkat | APK profile V87 dengan marker terpisah menyelesaikan suite pada DV8910 dan Realme C11, melengkapi bukti Poco F6. Runner memverifikasi APK awal, UID, 3.134 berkas DV8910 dan 1.435 berkas Realme. | PASS untuk pengulangan domain. |
| 9.4 Matriks | Uji migrasi menambah V87 → V88, dengan histori pertukaran lama. Bukti donor +80/+81, kamera, benchmark dan restart terdahulu dipertahankan untuk jalur yang relevan. | PASS untuk A01–A49 dan R01–R25. Pemasangan dicatat pada R26. |
| 9.5 Pengaju pertukaran | `attendance_plans.dart` dan `work_shift_swaps` menyimpan asal permintaan, dua revisi asal/pengganti, waktu dan alasan persetujuan Pemilik. Uji host memeriksa migrasi, retry, pengajuan karyawan/Pemilik/tidak diketahui, penolakan kaitan sumber palsu, dan akses Kasir/Gudang bersama. Restore tiga perangkat dan Chromium mempertahankan bukti baru. | PASS. |
| 9.6 Interaksi halaman | Widget layar produksi menguji 53 template, 102 pengajuan, halaman terakhir, navigasi kembali, filter pending, persetujuan dan perubahan arsip. Kunci Pemilik menyembunyikan data. Notifikasi penggantian database menutup rute pada akar aplikasi. | PASS pada host dan fixture ARM32 Realme C11. |
| 9.7 Verifikasi identitas | Layar produksi menampilkan **Verifikasi berhasil** dan nama dari grant. Widget memakai nama sintetis, menolak kode tidak lengkap, dan memastikan identitas hilang saat grant berakhir. | PASS pada host dan ketiga perangkat. |
| 9.8 Hitung mundur | Layar membaca sisa waktu monoton dari grant service. Widget memeriksa 30 detik awal, 1 detik terakhir, dan kedaluwarsa tepat pada 30.000 ms tanpa menampilkan aksi lama. | PASS pada host dan ketiga perangkat. |
| 9.9 Konfirmasi aksi | Widget memastikan pesan hanya muncul setelah commit, lalu hilang setelah lima detik. Pesan sesi kas terbuka saat pulang tetap terlihat, dengan pencatatan dan laci mengikuti kontrak lama. | PASS pada host dan ketiga perangkat. Pemilik mengecualikan pengulangan fisik khusus untuk konfirmasi. |
| 9.10 Bukti dan rollout | Kandidat V88 memakai versi `0.5.17+84`. Pengujian Realme yang sempat tertunda telah lulus, termasuk promosi arsip besar. | PASS. Poco F6 menerima satu pembaruan `.skybee` setelah penutupan. |

Cashcow mengirim 44 karakter ke field netral dan 44 karakter ke formulir
absensi. Enter tercatat sekitar 5 ms sesudah karakter terakhir pada field
netral. Fixture Poco F6 menyimpan satu `arrive/card`, dengan nol ANR sebelum
cleanup. APK awal, UID, 3.276 berkas fixture serta 171 berkas kedua paket
yang dilindungi cocok sesudah pemulihan. Uji ini menggunakan kandidat
profile V87 dengan perubahan antarmuka sebelum mitigasi fokus V88.
Mekanisme input baru diverifikasi terpisah oleh fixture otomatis.

Profiling awal Poco F6 memakai 100 karyawan, 78.400 sesi, 156.800 event
dan 300 keputusan. Persiapan membutuhkan 404,4 detik dan rekap 13,1
detik. Basis data sumber berukuran 95.424.512 byte. Dalam fase backup,
cek awal membutuhkan 6,5 detik, ekspor 9,1 detik, dan pemindaian
fingerprint sumber 284,8 detik. Pada snapshot yang tidak dapat
berubah selama operasi, urutan BINARY dan seluruh kolom tetap dipakai.
Jika definisi tabel tidak cocok, atau primary key sesi mengandung
NULL, pembacaan memakai jalur OFFSET yang sama dengan baseline.

Fingerprint salinan membutuhkan 253,8 detik. Total fase pembuatan
arsip 577,7 detik dan arsip yang lolos pemeriksaan autentik berukuran
90.076.128 byte. Inspeksi mencapai validasi bisnis. Setelah 957,9 detik
pada tahap tersebut, Codex menghentikan fixture pembanding secara
terarah untuk menjalankan kandidat optimasi. Promosi tidak tercapai
pada pembanding. Exit reason Android 10 sesuai penghentian terencana,
dengan nol ANR dan APK awal, UID, serta sidik jari fixture dan kedua
paket yang dilindungi berhasil diverifikasi.

Diagnostik SQLite host pada 78.400 interval mengukur query overlap
lama 15,632 detik dan predikat rentang baru 0,064 detik. Hasil cocok
pada 576 pasangan state dan batas interval. Uji staging host juga
menguji batas bersentuhan, overlap dengan proyeksi dan foreign key
yang valid, serta sesi yang kemudian direversal. Durasi diagnostik
ini berdiri terpisah dari profil SQLCipher pada perangkat Android.

### Perbandingan arsip skala besar pada Poco F6

| Tahap | Baseline V87 | Kandidat V88 |
| --- | ---: | ---: |
| Persiapan dataset | 404,4 dtk | 414,4 dtk |
| Pembuatan dan pemeriksaan arsip | 577,7 dtk | 280,0 dtk |
| Fingerprint sumber | 284,8 dtk | 114,3 dtk |
| Fingerprint salinan | 253,8 dtk | 130,2 dtk |
| Inspeksi arsip | Berhenti pada validasi bisnis | 350,0 dtk |
| Promosi dan verifikasi pada penerima | Belum tercapai | Lulus pada 1.170,0 dtk total |
| Ukuran sumber dan arsip | 95.424.512 / 90.076.128 byte | 95.182.848 / 90.092.520 byte |

Kandidat mencatat waktu cek overlap dan revisi terpisah dari pemutaran
ulang event. Pada Poco F6, tahap revisi memerlukan 14,7 detik sebelum
replay 197,1 detik. Kandidat mencapai promosi committed, membuka ulang
basis data, dan membandingkan jumlah serta hasil rekap sebelum dan
sesudah. RSS maksimum pada titik ukur 309.362.688 byte. Perbandingan
menggunakan jumlah data yang sama dari pembuatan fixture terpisah.

Realme C11 kembali tersedia dengan preflight ruang lulus. Dataset
V88 mempunyai 100 karyawan, 78.400 sesi, 156.800 event, dan 300
keputusan cuti. Persiapan memerlukan 697,9 detik, rekap 15,9 detik,
dan fase pembuatan arsip 492,5 detik. Arsip 90.092.517 byte lolos
pemeriksaan autentik. Inspeksi memerlukan 377,5 detik, termasuk cek
struktur, validasi logika bisnis dan replay 156.800 event. Promosi
`committed` tercatat pada 1.817,2 detik sejak awal fixture. Pemeriksaan
penerima dan kesetaraan jumlah serta rekap selesai pada 1.903,9 detik.
RSS maksimum pada titik ukur 191.295.488 byte. Nol ANR, UID sama,
APK awal dipulihkan, dan 1.444 berkas awal cocok.

### Artefak kandidat dan hasil tambahan

- Suite Windows lulus 75 uji regresi. Pengulangan terarah akhir
  lulus 10 uji, termasuk onboarding Custom dan checkout pertama,
  koreksi periode dari V85, dan dua karyawan pada role bersama.
  Uji split shift pada batas kerja juga lulus.
- APK release biasa dan APK debug `.skybee` `0.5.17+84` lolos
  verifikasi identitas, ABI dan alignment 16 KiB. Build Web produksi
  dan Chromium terisolasi lulus. Restore browser mempertahankan
  pengaju swap, riwayat absensi dan keputusan serta menolak arsip
  dengan kandidat lembur palsu, persetujuan ganda, atau referensi
  revisi sesi yang hilang.
- Setelah reboot pada emulator Android 16 terisolasi, uptime
  turun dari 220,16 ke 25,37 detik. Fixture menyimpan flag anomali
  clock sebelum reboot, menolak event yang mundur setelah reboot,
  dan mempertahankan zona sesi Asia/Jakarta ketika zona toko
  berubah ke Asia/Makassar. Ketiga perangkat fisik menjalankan
  restart proses SQLCipher. Reboot sistem memakai emulator khusus.
- PDF kartu QR dan Code 128 produksi diraster lalu didekode dengan
  ZXing-C++. Kedua token sintetis menghasilkan 44 karakter yang sama
  persis dengan sumber. Pemeriksaan fisik Cashcow hanya mencakup
  varian berdensitas rendah yang dicatat di atas.
- Empat halaman PDF Chromium dari 42 sesi melintasi batas tahun.
  Pemeriksaan visual mencakup judul lanjutan, baris di batas halaman,
  total 336 jam dan nilai lembur kandidat 1 jam serta approved 45 menit
  pada contoh administratif.
- Hash APK, hasil pengukuran dan bukti pemulihan paket integrasi
  tersedia dalam [bukti tindak lanjut V88](evidence/m5171-closure/results.json).

### Hasil per perangkat pada kandidat V88

| Perangkat | Uji perangkat baru | Pemulihan fixture |
| --- | --- | --- |
| DV8910 (hardware) / AX810 (reported model) / DV8947-KIX (reported device), Android 11 | Domain V87 dengan marker perbaikan, UI V88 dan rute laci lintas role, restore Aman/Sederhana dari V85 dan V88, penolakan kandidat lembur palsu, upgrade SQLCipher V87 → V88 saat restart, serta benchmark 11 dan 300 keputusan. | APK, UID, berkas awal dan nilai stay-awake terverifikasi. CCTV tidak di-force-stop. |
| Realme C11 (RMX3231), Android 11 | Domain V87 dengan marker perbaikan, UI V88 dan rute laci lintas role, pagination ARM32, restore Aman/Sederhana dari V85 dan V88, penolakan kandidat lembur palsu, upgrade SQLCipher V87 → V88 saat restart, benchmark 11 dan 300 keputusan, serta promosi arsip besar. | APK, UID dan berkas fixture awal terverifikasi. |
| Poco F6 | Scanner Cashcow fisik, UI V88 dan rute laci lintas role, restore Aman/Sederhana dari V85 dan V88, penolakan kandidat lembur palsu, upgrade SQLCipher V87 → V88 saat restart, benchmark 11 dan 300 keputusan, serta promosi arsip besar. | APK, UID, fixture dan kedua paket yang dilindungi cocok sesudah setiap fase. |

Semua fase yang lulus mencatat nol ANR sebelum cleanup pada bukti
runner. Fase terencana yang dihentikan pada baseline profil Poco
tercatat terpisah. Bukti kamera fisik dan empat arsip donor asli
dipakai kembali karena kontrak jalurnya sama. Perbedaan stage dan
jenis APK ditandai dengan SHA-256 di bukti JSON.

Benchmark padat memakai 100 karyawan, 78.400 sesi, 178.182 event,
299 persetujuan cuti dan satu persetujuan lembur. Angka berikut dalam
detik. p95 memakai nilai tertinggi dari enam sampel hangat, dengan
satu panggilan pertama dan p50 tersedia di bukti JSON. Tabel ini
dibandingkan dengan fixture padat V87 melalui APK profile terpisah.

| Perangkat | Rekap bulanan p95 V87 → V88 | Dashboard p95 V87 → V88 | Scanner Kasir p95 V87 → V88 | Pencarian p95 V87 → V88 | Checkout p95 V87 → V88 |
| --- | ---: | ---: | ---: | ---: | ---: |
| DV8910 | 4,799 → 4,699 | 0,421 → 0,420 | 0,161 → 0,161 | 0,280 → 0,261 | 1,020 → 1,040 |
| Poco F6 | 4,260 → 4,073 | 0,382 → 0,384 | 0,135 → 0,148 | 0,234 → 0,233 | 0,932 → 0,914 |
| Realme C11 | 4,998 pada V88 | 0,350 pada V88 | 0,134 pada V88 | 0,234 pada V88 | 0,866 pada V88 |

Perbandingan padat Poco mencatat kenaikan 13 ms pada scanner Kasir.
Pada fixture 11 keputusan, p95 kandidat Poco adalah 136 ms, dan p95
rekap serta checkout 4,009 detik serta 918 ms. App tidak mengubah
jalur lookup barang. Pengukuran di atas mencakup pencarian saran
Kasir. Uji dengan jumlah keputusan 11 dan 300 adalah seri terpisah.
Pada seri 11 keputusan Realme, p95 rekap V87 4,65 detik dan V88
5,481 detik, dengan p50 V88 4,631 detik serta enam sampel hangat.
Dashboard p95 V88 0,350 detik dan checkout 0,867 detik. Seri padat
Realme mencatat rekap p95 4,998 detik.

Pengujian rute laci menemukan callback Flutter mengembalikan
`Future` dari `setState` saat kembali dari pintasan Absensi.
Perbaikan membuat pembacaan status sebagai operasi terpisah lalu
memasang future pada state secara sinkron. Widget memeriksa mode
Pemilik tertaut, pesan untuk role Gudang bersama, dan bahwa rute
ekspor tetap terkunci untuk Gudang. Pengulangan pada ketiga perangkat
lulus setelah asersi dalam harness dipindahkan keluar dari pompaan
widget asinkron. Percobaan awal dan pengulangan sama-sama membuktikan
pemulihan paket dan berkas.

## Penutupan dan pemasangan

Poco F6 menerima satu pembaruan `.skybee` dari +81/V85 ke +84/V88
setelah commit penutupan `4c51312` pada `main`. Paket, sertifikat,
hash APK dan UID cocok. Checkpoint SQLCipher diverifikasi sebelum
instalasi. Kunci checkpoint diproteksi untuk akun Windows dengan
DPAPI dan disimpan lokal. Setelah instalasi, 172 berkas awal cocok
sebelum startup.

Audit migrasi V88 membuktikan seluruh fakta lama pada 225 tabel
bertahan. Foreign key dan `quick_check` lulus. Pemeriksaan
awal menunggu marker startup terpisah yang tidak muncul. Startup
akhir diverifikasi melalui audit migrasi V88 dan layar Kasir
aplikasi terpasang. [Bukti pemasangan](evidence/m5171-closure/rollout-poco-84.json).
