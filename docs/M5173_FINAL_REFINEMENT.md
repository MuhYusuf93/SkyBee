# Penyempurnaan penutup M5.17.3

**CLOSED untuk `0.5.17+89 / V92`.** Baseline mandiri `0.5.17+87 / V91` telah dipasang dan diverifikasi
di Poco F6. `origin/main` pada awal pekerjaan menunjuk `0d07b1f`.
Penerimaan awal tetap CLOSED. Source fitur V92 berasal dari
`45c887424776e585876e9dcd6a14d331b01a35c6`. Pembaruan pertama `+88`
mengungkap ketidaksesuaian versi runtime. Pemilik mengizinkan satu
pembaruan korektif `0.5.17+89 / V92` setelah verifikasi ulang. Pemasangan,
startup Kasir dan preservasi data terverifikasi pada Poco F6.
[Laporan penerimaan awal](M5173_ACCEPTANCE.md).

## Temuan dan kontrak

| Temuan | Hasil audit dan perubahan |
| --- | --- |
| 9.1 | Oracle hold query pada rute produksi mereproduksi Rp3.300.000 dari periode lama saat filter mulai tanggal 6 Desember menunggu. Hasil, filter, zona, mata uang dan grant terikat pada request. Rasio dilayani pada lease yang sama. Ekspor menangkap pilihan, label, format dan nama sebelum operasi asinkron. |
| 9.2 | V91 melewati kalender bila periode sudah lewat. Klasifikasi sekarang membaca revisi kebijakan, jadwal, masa kerja, izin dan sesi yang sudah diketahui pada cutoff. Keputusan sesudah cutoff tidak mengganti pembacaan as-of. Oracle split shift mengukur empat jam kerja setelah cuti setengah hari, termasuk pengulangan setelah keputusan pembatalan berikutnya. |
| 9.3 | UI sebelumnya terbatas 40 calon dan constraint V91 berlaku sepanjang histori. Halaman 40 calon memakai satu baris lookahead dan cursor waktu/nomor urut. Pencarian memeriksa catatan, kategori atau ID. Filter tanggal mengikuti zona yang disimpan pada sumber. Pelepasan dan penautan ulang menambah fakta dengan alasan dan audit. Guard reversal memeriksa tautan aktif. |
| 9.4 | Rata-rata bruto memakai jumlah karyawan unik dari slip yang disahkan pada periode kerja. Rata-rata biaya memakai jumlah karyawan unik dengan kaki expense pada tanggal pengakuan. Biaya per jam membutuhkan bukti sesi yang terikat pada slip dan periode kelompok karyawan yang sama. Input payroll manual, basis yang bergeser, revisi yang tidak cocok atau cakupan parsial membuat angka tidak tersedia. |
| 9.5 | Tiga rentang jumlah hari sama menunjukkan tren pengakuan dengan cakupan. Rincian akses Pemilik meliputi slip, posting per karyawan dan jabatan historis, hari/shift, pembayaran, pencairan/alokasi kasbon, koreksi dan tautan. Pilihan PDF/XLSX memuat ringkasan, rekap payroll, kehadiran, atau rekonsiliasi. Laporan terperinci meminta rentang lebih sempit jika melewati batas. |
| 9.6 | Pengeluaran pra-cutover yang telah dibayar dapat dihubungkan sebagai bukti dengan konfirmasi Pemilik. Tautan tidak mendebit beban atau dana. Penggantian baru dan pelunasan kewajiban usaha yang sudah diakui tetap Perlu ditinjau. Sumber pengeluaran manual menggambarkan arus dana yang sudah terjadi. Sumber itu belum membuktikan klaim penggantian, saldo kewajiban usaha atas nama karyawan, atau konsumsi kewajiban tersebut oleh payroll. Jalur payroll tidak membuat posting untuk klasifikasi Perlu ditinjau. |

Kalender menggunakan akhir tanggal laporan di zona toko untuk periode
lampau dan waktu baca untuk periode berjalan. Shift lintas tengah malam
tetap pada hari kerja awal. Kalender menjumlahkan durasi rentang jadwal
yang dapat dinilai setelah mengecualikan bagian cuti yang diketahui.
Durasi aktual mengikuti replay sesi bersih dari istirahat. Libur, cuti
penuh, jam belum selesai, mode bebas tanpa jadwal, atau histori ambigu
dapat mengurangi cakupan. Jadwal tumpang tindih dan sesi konflik tidak
digunakan untuk menyimpulkan jam kerja. Angsuran slip mengurangi piutang
kasbon. Pembayaran kas berdasarkan kejadian sumber. Pengembalian kasbon
langsung di luar payroll dan jatuh tempo yang tidak tercatat tidak
ditampilkan sebagai kejadian.

## Matriks RF01–RF12

| ID | Bukti dan cakupan | Status |
| --- | --- | --- |
| RF01 | Baseline hold query gagal pada oracle Rp3.300.000. Uji Windows lulus untuk urutan A → B → C, hasil lama yang selesai belakangan, dan percobaan ulang. | PASS |
| RF02 | Oracle Windows mencocokkan raster periode dan pembayaran pada PDF, nilai dan ruang lingkup pada XLSX, serta penolakan simpan setelah sesi dikunci. Chromium mengunduh XLSX dari rute produksi dan cocok pada tanggal, zona, beban, pembayaran, dan cakupan. | PASS |
| RF03 | Oracle split shift, cuti parsial, dan hasil periode lampau tetap sama sesudah pembatalan. Suite payroll memeriksa shift malam dan riwayat masa kerja. Realme menilai 200 hari-karyawan terjadwal. | PASS |
| RF04 | Windows memeriksa 44 sumber sintetis bertimestamp sama, pagination tanpa duplikasi, pencarian ID dan filter tanggal. | PASS |
| RF05 | Windows menguji data V91 isi, release/relink, race, retry, reversal, integritas dan invariansi jurnal, dana, opening, payroll, kasbon, dan data Investor. Chromium dan perangkat membuktikan restore serta reopen rantai tautan. | PASS |
| RF06 | Dua slip pekerja yang sama menghasilkan Rp1.200.000 ÷ 120 jam = Rp10.000/jam. Jam pekerja lain tidak ikut pembagian. Rata-rata bruto dan biaya memakai penyebut unik. Rentang kerja yang bergeser membuat biaya per jam tidak tersedia. | PASS |
| RF07 | Tren, detail, mutasi dan laporan dibaca dari sumber program. Windows, Chromium, DV8910 dan Poco F6 memeriksa nominal detail sesuai cakupan. Realme mengukur filter dan rincian historis. | PASS |
| RF08 | Windows lulus pada lebar 320/360 piksel, teks 150%, lanskap, rekap slip, dan pembatasan sesi. Chromium lulus dialog rekonsiliasi dan ekspor XLSX rute produksi. | PASS |
| RF09 | Bukti pengeluaran historis tanpa arus uang baru diuji bersama RF05. Pengakuan dan penyelesaian kewajiban reimbursement baru tetap Perlu ditinjau dalam kontrak sumber saat ini. | PASS dalam cakupan bukti historis |
| RF10 | Migrasi V91 isi dan fresh V92, koreksi kasbon, laci, Investor, dan nol beban tambahan saat pembayaran Januari lulus pada host. Chromium, DV8910 dan Poco F6 menerima arsip Aman dengan riwayat relink dan menahan promosi untuk kronologi atau kaki jurnal yang salah. | PASS |
| RF11 | Windows dan Chromium lulus. Realme C11 lulus benchmark dan Kasir. DV8910 dan Poco F6 lulus Restore Aman dan uji ulang rute produksi. Paket Android dan build Web terverifikasi. | PASS |
| RF12 | APK `+88` memigrasikan seluruh data lama, lalu tertahan pada startup. Build koreksi `+89` lulus 18 uji metadata, backup, dan startup. Setelah penutupan remote dan checkpoint baru, pembaruan korektif yang disetujui Pemilik lulus instalasi, startup dan preservasi di Poco F6. | PASS untuk +89 |

[Uji filter/ekspor](../test/m5173_analytics_snapshot_test.dart) ·
[Uji kalender](../test/m5172_payroll_sources_test.dart) ·
[Uji pencarian, migrasi dan relink](../test/m5173_historical_reconciliation_test.dart) ·
[Uji cohort biaya](../test/m5173_labor_cohort_test.dart).
[Bukti Windows](evidence/m5173-final/windows-host.json) ·
[Bukti Chromium](evidence/m5173-final/chromium-safe.json).

## Lingkungan dan pembaruan mandiri

Flutter l10n memverifikasi 3.959 pesan dua bahasa. Pemeriksaan Windows
dan Chromium lulus. ADB Realme C11 sempat terputus sebelum instalasi
fixture. Pemilik menyambungkan ulang dan benchmark berhasil.
Pengujian arsip hanya mencakup Backup Aman dan Restore Aman karena
kontrak sumber persisten V92 berubah. Bukti sebelumnya tetap berlaku
untuk pemasangan `+87`, jalur perangkat keras pindai/cetak, serta mode
Sederhana yang tidak disentuh.

### Benchmark Realme C11

APK profile SQLCipher ARM32 memuat 20 karyawan, 10 hari kerja, 200 sesi
dan jadwal yang benar-benar tersimpan. Setup 184,825 dtk. Satu pengukuran
pertama diikuti enam sampel hangat. p95 memakai peringkat terdekat ke atas.

| Operasi | Pertama (ms) | p50 hangat (ms) | p95 hangat (ms) |
| --- | ---: | ---: | ---: |
| Ringkasan kalender historis | 3.564,1 | 3.581,1 | 4.064,3 |
| Rincian hari kerja | 2.131,8 | 2.164,6 | 2.380,7 |
| Ringkasan filter satu karyawan | 1.313,0 | 1.305,3 | 1.402,9 |
| Encoding XLSX dari detail yang sudah dibaca | 19,9 | 11,3 | 13,8 |

Lease pengukuran berjumlah 21 dengan total 50,018 dtk. RSS pada akhir
pengukuran 117.039.104 byte. Kasir masing-masing memerlukan 133,8 ms
untuk pindai sintetis, 399,6 ms untuk pencarian dan 1.166,4 ms untuk
checkout. Hasil Kasir adalah sampel tunggal. Ronde ini memakai kalender
padat sehingga p95 V91 1.900,2 ms dari fixture payroll manual 1.200 slip
tidak menjadi perbandingan langsung. APK fixture awal, UID dan 1.518
berkas lama cocok sesudah uji. Tidak ada ANR tercatat pada PID uji.
[Bukti Realme C11](evidence/m5173-final/realme-benchmark.json).

### DV8910 dan regresi Keuangan

DV8910 (hardware) / AX810 (reported model) / DV8947-KIX (reported
device) — Android 11 pada `192.168.0.102:5555` lulus Restore Aman V92,
reopen, rantai relink, penolakan kedua arsip invalid, grant basi dan
Kasir. Oracle arsip juga memuat laci dan Investor. Ronde awal menemukan
query rincian rekonsiliasi memakai kolom `id` yang tidak ada di tabel
koreksi alokasi. Query memakai `audit_id` yang tersimpan untuk urutan
baris. Bukti Restore Aman terpisah dari uji ulang UI tersebut. Runner
mengembalikan APK fixture dan mengonfirmasi preservasi 3.219 berkas serta
UID. CCTV kembali ke foreground. Nilai stay-awake tetap 0.
[Bukti Restore Aman dan temuan UI DV8910](evidence/m5173-final/dv-safe-and-initial-ui.json).

Poco F6 lulus fase Restore Aman, buka kembali, dan penolakan arsip invalid
dengan build yang sama. Dialog memperlihatkan kegagalan query yang sama.
Ronde awal mempertahankan 3.394 berkas fixture, enam berkas paket
operasional dan 172 berkas `.skybee`. APK fixture awal serta UID cocok.
Windows lulus uji ulang dialog setelah query memakai ID audit, dan
memeriksa pembayaran Rp3.300.000 pada detail produksi.
[Bukti Restore Aman dan temuan UI Poco F6](evidence/m5173-final/poco-safe-and-initial-ui.json).

Regresi Windows untuk transaksi manual dan laporan Keuangan lulus 10
kasus. Cakupan meliputi koreksi, laci, reversal, validasi arsip, tanggal
efektif, akses, nominal laporan dan transfer yang dicocokkan.

Ronde UI setelah perbaikan memakai satu APK integrasi untuk DV8910 dan
Poco F6. Dialog rekonsiliasi menampilkan pembayaran Rp3.300.000. Koreksi
Pemilik, penolakan Gudang, flag jendela aman, dan Kasir lulus pada kedua
perangkat. APK awal dan UID cocok. DV8910 mempertahankan 3.229 berkas
fixture dan Poco F6 mempertahankan 3.404 berkas fixture. Paket operasional
dan `.skybee` di Poco F6 tetap cocok dengan baseline. Tidak ada ANR yang
tercatat pada kedua PID uji.
[Bukti uji ulang DV8910](evidence/m5173-final/dv-ui-retest.json) ·
[Bukti uji ulang Poco F6](evidence/m5173-final/poco-ui-retest.json).

Paket operasional Android dan paket mandiri SkyBee terverifikasi untuk
kode versi 88, launcher, sertifikat, tiga ABI, serta alignment ELF/ZIP
16 KiB. Build Web rilis berhasil dari sumber yang sama. Flutter mencatat
peringatan kompatibilitas Kotlin untuk plugin `workmanager_android`
dan peringatan pencarian font pada Web. Kedua build menghasilkan artefak.
[Bukti build dan hash](evidence/m5173-final/candidate-builds.json).

### Percobaan pemasangan +88

Commit penutupan awal `9cbfc65` terverifikasi sebelum satu pemasangan
in-place. Checkpoint terenkripsi, UID dan 179 berkas sebelum startup
cocok. Bukti migrasi secara langsung menunjukkan 263 tabel lama cocok,
`quick_check` menghasilkan `ok`, dan pemeriksaan foreign key lulus.
Kasir tertahan pada layar pengamanan startup karena nilai `appVersion`
masih `0.5.17+87`. Aplikasi memilih nama bukti startup +87 yang memuat
V91. Pemeriksaan awal APK memverifikasi versionCode tetapi melewatkan
kontrak deklarasi versi runtime. Bukti +88 dipertahankan. Pemilik
menyetujui satu pembaruan korektif dengan checkpoint terenkripsi baru.
[Bukti pemasangan +88](evidence/m5173-final/rollout-poco-88.json).

### Verifikasi koreksi +89

Source `3d3445b3632a5ca304bc811a1aef7755faaf0e64` menyelaraskan
`appVersion` dengan `pubspec.yaml`. Skema V92 tidak berubah. Bukti
fungsi dari ketiga perangkat tetap berlaku pada jalur yang sama. Suite
metadata, backup, upgrade dan startup lulus 18 uji. Build Web dan dua APK
diverifikasi. Pemeriksaan berkas APK membuktikan versi runtime `+89`,
nama bukti startup `skybee-startup-0.5.17+89.json` pada paket mandiri,
sertifikat, tiga ABI, dan alignment 16 KiB.
[Bukti build koreksi +89](evidence/m5173-final/candidate-correction-89.json).

### Pemasangan korektif +89

Commit teknis `138ee91df1c8e0c3b03b8ffd805497a6bdfeb99d` terverifikasi
di `origin/main` sebelum pembaruan korektif. Pemasangan satu kali pada
paket `com.example.kasir_app.skybee` cocok dengan identitas, sertifikat,
kode versi dan SHA-256 yang ditinjau. Dua berkas checkpoint SQLCipher
terverifikasi dengan material kunci dilindungi Windows DPAPI CurrentUser.
UID tetap sama dan 180 berkas cocok sebelum startup.

Kandidat membuka Kasir menggunakan skema V92 yang telah dimigrasikan.
Bukti startup +89 yang baru mencocokkan isi 263 tabel. Pemeriksaan
foreign key lulus dan `quick_check` menghasilkan `ok`. Sebelas berkas
paket operasional pembanding tetap cocok.
[Bukti pemasangan +89](evidence/m5173-final/rollout-poco-89.json).
