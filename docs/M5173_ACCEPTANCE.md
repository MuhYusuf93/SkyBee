# M5.17.3 · Integrasi Keuangan dan Analitik Karyawan

**OPEN.** Baseline `origin/main` `87b3de7`, versi terpasang `0.5.17+86 / V90`.
Kandidat pengembangan `0.5.17+87 / V91`. Arsip pemeliharaan lokal berada di
luar cakupan milestone ini.

## Temuan awal

V90 menerima snapshot sintetis yang menghilangkan keputusan cuti setengah
hari berbayar. Total hari dan gaji tetap identik karena kalkulasi tanpa
keputusan cuti menghitung satu hari kerja penuh. `quick_check` dan foreign
key tetap valid. Pemeriksaan replay menuntut keputusan yang terbukti ada
sebelum slip dihitung dan membedakan keputusan baru yang lebih lambat.
Timestamp yang sama tetap memiliki batas pembuktian urutan pada legacy.
[Oracle sumber](../test/m5172_payroll_sources_test.dart).

Uji koreksi memakai layar Pemilik, verifikasi PIN, penyimpanan, dan pembukaan
revisi historis. Bruto Rp3.650.000 dan pembayaran Rp3.300.000 bertahan.
Angsuran berubah dari Rp250.000 ke Rp100.000. Neto menjadi Rp3.450.000,
piutang kasbon naik dari Rp750.000 menjadi Rp900.000, dan utang gaji
Rp150.000 kembali terbuka.
[Oracle UI](../test/m5173_payroll_correction_widget_test.dart).

## Sumber dan jurnal

| Kejadian | Bukti yang diikat | Dampak dan tanggal |
| --- | --- | --- |
| Cutover | Konfirmasi Pemilik, batas sumber dan posisi per slip/revisi atau kasbon | Utang, piutang atau lebih bayar dengan akun lawan saldo awal pada tanggal cutover. |
| Pengesahan | Slip final dan klasifikasi komponen yang berlaku saat posting | Beban, utang gaji, piutang kasbon dan/atau kewajiban lain. Tanggal akhir periode atau pengakuan hari ini yang dipilih Pemilik. |
| Pencairan | Pencairan kasbon, rekening dan bila perlu event laci | Piutang naik dan dana turun pada tanggal kejadian. |
| Pembayaran | Event pembayaran dan rekening yang dipilih, ditambah bukti fisik jika dari laci | Dana turun dan utang berkurang pada tanggal bayar. |
| Pembalikan pembayaran | Event dan rekening asal dengan bukti dana masuk | Kebalikan pembayaran pada tanggal pembalikan. |
| Koreksi angsuran | Revisi slip, event alokasi dan nilai sebelum/sesudah | Perpindahan saldo utang atau lebih bayar dan piutang pada tanggal koreksi. |
| Koreksi umum | Revisi slip, alasan dan klasifikasi yang dikonfirmasi | Delta posisi dan beban atau kewajiban lain pada tanggal koreksi. |
| Pembalikan slip | Revisi reversal dan posting awal beserta koreksinya | Membalik saldo akibat pengesahan dan koreksi. Slip dengan pembayaran efektif harus direkonsiliasi dahulu. |
| Rekonsiliasi pengeluaran lama | Tautan eksplisit ke fakta manual, nominal dan audit Pemilik | Observasi histori. Tidak menambah kaki jurnal. |

Untuk membukukan pembayaran bertanggal lampau, dana harus sudah diketahui
pada hari yang dipilih. Arus keluar perlu ditinjau jika akun memiliki
gerakan sesudah hari itu. Satu pembayaran tunai laci harus memakai sesi
aktif dan pecahan aktual. Pembayaran kolektif memakai akun selain laci.
Pengembalian langsung kasbon belum merupakan kejadian payroll tersendiri.

Analitik memiliki tampilan biaya tenaga kerja, kehadiran, dan pembayaran.
Jumlah karyawan aktif dihitung dari riwayat masa kerja pada tanggal akhir.
Analitik memakai akhir periode kerja untuk ringkasan slip, tanggal bayar
untuk arus pembayaran, dan tanggal pengakuan untuk beban Keuangan. Tren
beban memakai periode tepat sebelumnya dengan jumlah hari sama. Rasio
usaha hanya ditampilkan tanpa filter individual dan jika cakupan, omzet,
dan laba kotor memenuhi syarat laporan laba rugi. Kelompok beban **Biaya
tenaga kerja penggajian** juga tersedia pada laporan dan analitik Keuangan
dengan drilldown melalui jurnal yang sama. Cakupan absensi terbatas
pada bukti yang bisa dihitung ulang dan kebijakan jadwal yang bisa dinilai.
Kasbon tanpa informasi jabatan atau sumber tidak dialokasikan menurut
filter itu.

## Matriks penerimaan

| ID | Oracle dan bukti sementara | Status |
| --- | --- | --- |
| P01 | V90 menerima omission cuti yang lolos integritas SQLite. Replay baru menolak; suite sumber dan rute koreksi Pemilik lulus di Windows. | Sebagian |
| P02 | Oracle host menguji fitur OFF, payroll operasional dengan Keuangan OFF, dan posting wajib sesudah cutover ketika pilihan integrasi disembunyikan. Opsi lama dipertahankan selama migrasi. | Sebagian |
| P03 | Draf tidak menulis jurnal. Pengesahan serentak dengan kunci sama menghasilkan satu posting. | Sebagian |
| P04 | Oracle independen Rp3 juta lulus. Desember mengakui beban dan utang Rp3 juta dengan arus kas nol. Januari mencatat pembayaran Rp1 juta dan Rp2 juta, arus kas keluar Rp3 juta, utang akhir nol dan beban tambahan nol. | PASS |
| P05 | Potongan Rp100.000 masuk kewajiban lain. Cakupan pemetaan dan reimburse belum lengkap. | Sebagian |
| P06 | Pencairan Rp1 juta, angsuran Rp250.000, koreksi ke Rp100.000 serta empat saldo jurnal cocok di host. Rute UI koreksi lulus di Windows dan DV8910. | PASS |
| P07 | Oracle lebih bayar Rp50.000, pengembalian pembayaran, pelepasan angsuran dan reversal slip lulus di host. Percobaan pertama menemukan residu Rp50.000 pada dua akun. Rerun membuktikan kedua saldo kembali nol. | PASS |
| P08 | Oracle host memakai bank dan laci. Sesi salah ditolak. Pencatatan dan retry menyisakan satu event fisik, dengan saldo Keuangan yang cocok. Dompet belum diuji khusus. | Sebagian |
| P09 | Oracle host memaksa satu pembayaran gagal dan satu berhasil. Percobaan ulang memakai operasi yang sama dan tidak membayar ulang item sukses. Penutupan item tersisa ditambahkan. | Sebagian |
| P10 | Fixture native memakai donor V90 terisi. Host menguji preview basi, retry konfirmasi yang sama, kasbon/utang awal, dan tautan pengeluaran Rp25.000 tanpa penambahan jurnal atau perubahan dana. Saldo utang lama Rp50.000 tetap tercatat. | Sebagian |
| P11 | Validator menolak kaki salah yang tetap seimbang. Bukti rekonsiliasi UI dan sumber legacy masih terbuka. | Sebagian |
| P12 | Laba rugi dua periode dan posisi utang Rp150.000 lulus di host. Suite laporan M5.15.3 lulus ulang dengan timeout sesuai suite. | Sebagian |
| P13 | Oracle laba Rp20 juta dan bagian Investor Rp6 juta lulus. Pembayaran Januari mempertahankan laba Desember dan penetapan yang sudah disahkan. Regresi Investor lama mencakup settlement dan pembalikan. | PASS |
| P14 | Oracle Investor membuktikan rasio beban terhadap omzet 15% dan laba kotor 37,5%. Filter rinci dan tampilan periode sebelumnya perlu verifikasi tambahan. | Sebagian |
| P15 | Oracle split shift menghitung 4 jam kerja dan 0,5 hari cuti, mengabaikan absensi pada filter manual, serta mempertahankan hasil awal setelah keputusan dibatalkan kemudian. Replay payroll sesi malam lulus. | Sebagian |
| P16 | Saldo dan pembayaran as-of lulus pada oracle Desember/Januari. Rincian filter dan rekonsiliasi belum lengkap. | Sebagian |
| P17 | Rute Manajemen Karyawan → Analitik Karyawan diuji pada lebar 320 dan 360 piksel, teks 150%, dan lanskap. PDF dibuat melalui rute produksi; nilai Rp3.300.000 diverifikasi pada worksheet XLSX yang dihasilkan. | Sebagian |
| P18 | Penggantian peran menyembunyikan gaji pada widget host. Restore dan keamanan jendela termasuk cakupan fixture terisolasi. | Sebagian |
| P19 | Injeksi kegagalan SQL pada akrual, kaki pembayaran dan sesudah event laci menyebabkan rollback. Retry, pembayaran kolektif parsial serta race finalisasi lulus. | PASS |
| P20 | Fixture migrasi disiapkan dengan isi V90. Upgrade operasional baru mengikuti gerbang teknis. | Belum lengkap |
| P21 | Chromium, Poco F6 dan Realme C11 lulus Restore Aman V91 dan reopen. Arsip Poco mencakup event laci nyata dalam fixture dan perjanjian Investor. DV8910 lulus Restore Aman arsip legacy V90. | PASS |
| P22 | Kaki salah dengan aritmetika seimbang ditolak sebelum promosi pada Chromium dan native, dengan penerima tetap utuh. Oracle host menolak mutasi yang sama. | PASS |
| P23 | Realme disiapkan untuk beban 100 karyawan dan 1.200 slip. Pengukuran kandidat belum terverifikasi. | Belum lengkap |
| P24 | Host terarah lulus 11 tes. Poco lulus migrasi/Restore Aman/penolakan kaki salah/Kasir pada satu fase. Pengujian rute UI terhenti pada nama file fixture; APK dan data baseline cocok. DV8910 terhenti saat transfer salinan APK lama sebelum instalasi. Rerun memanfaatkan salinan lokal dengan hash identik. | Belum lengkap |
| P25 | Versi terpasang tetap +86/V90. Jenis rilis kandidat +87/V91. Penutupan remote dan rollout masih menunggu. | OPEN |

## Batas bukti

Windows memakai data sintetis. Log awal regresi laporan mencatat timeout
saat toolchain dan fixture dibangun bersamaan. Rerun terarah lulus. Uji
rollback memakai trigger SQL terisolasi. Belum ada uji penghentian proses
di tengah commit. Mode backup Sederhana, printer, scanner dan kamera tidak
termasuk cakupan terpengaruh.

### Run awal perangkat

- **Poco F6.** APK fixture `6c8460e7…` menyelesaikan migrasi V90,
  Restore Aman V91, reopen, penolakan kaki salah, serta Kasir. Pembuatan
  basis data untuk rute UI terhenti karena nama file di luar pola yang
  diizinkan oleh adapter SQLCipher fixture. Runner memulihkan APK lama dan
  memverifikasi UID serta sidik jari berkas terlindung. ANR teramati 0.
- **Realme C11.** APK fixture `d7d49fda…` selesai membentuk 100 karyawan,
  12 periode, 1.200 slip dan 60 pengesahan. Setup 131,66 dtk, total jalur
  lama 669,20 dtk, p95 draf 100 pekerja 39,37 dtk, p95 satu slip 433 ms
  dan p95 seluruh halaman periode 534 ms. Runner melaporkan kesalahan
  registrasi uji sebelum mengeluarkan marker akhir. Angka ini mengukur
  jalur lama yang selesai, bukan hasil benchmark integrasi. APK dan
  berkas fixture lama dipulihkan; ANR teramati 0.
- **DV8910 / AX810 / DV8947-KIX.** Transfer APK baseline melalui
  `192.168.0.102:5555` terhenti pada timeout. Percobaan berikutnya memakai
  salinan lokal dengan SHA-256 yang sama. Migrasi V90, Restore Aman arsip
  V90, reopen dan Kasir lulus. Assertion UI berhenti pada benturan guard
  pengujian Flutter. Runner memulihkan APK, UID, dan berkas fixture.
  CCTV kembali di foreground, tanpa force-stop. Nilai stay-awake tetap 0.

Uji ulang DV8910 lulus untuk Restore Aman V90, reopen, deteksi grant
lama, regresi Kasir, koreksi angsuran dari UI Pemilik, penolakan Gudang,
dan flag keamanan jendela. APK baseline, UID dan sidik jari fixture cocok.
CCTV kembali ke foreground dengan nilai stay-awake tetap 0.
[Bukti DV8910](evidence/m5173/dv-pass.json).

Pada run lanjutan Poco F6, APK fixture `f84ed764…` lulus pembuktian
migrasi V90→V91, Backup Aman/Restore Aman dengan histori laci dan Investor,
penolakan kaki salah, pencabutan grant lama, reopen dan Kasir. Assertion
data UI terhenti oleh guard test asinkron. Runner membandingkan 170
berkas `.skybee` dan enam berkas paket operasional dengan baseline,
menyatakan cocok, dan memulihkan fixture. ANR teramati 0.
