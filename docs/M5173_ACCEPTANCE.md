# M5.17.3 · Integrasi Keuangan dan Analitik Karyawan

**CLOSED secara teknis.** Rilis `0.5.17+87 / V91` lulus seluruh gerbang
teknis pada 30 Desember 2026. Baseline awal `origin/main` adalah
`87b3de7`, versi mandiri awal `0.5.17+86 / V90`. Pembaruan mandiri Poco
F6 selesai dengan migrasi dan startup terverifikasi.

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
Komponen yang belum memiliki klasifikasi yang didukung tetap perlu ditinjau.
Untuk penggantian biaya yang telah dicatat, Pemilik menelusuri sumber
Keuangan yang sudah ada sebelum mengesahkan slip. Aplikasi tidak membuat
remittance, transfer bank, jatuh tempo sintetis, atau pembebanan HPP produksi.
Rekonsiliasi saldo dana memakai **Keuangan → Rekonsiliasi**, dengan referensi
mutasi Pemilik. Pengamatan ini tidak menghasilkan pengeluaran kedua.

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
| P01 | V90 menerima omission cuti yang lolos integritas SQLite. Replay baru menolak omission dan penanda kelayakan palsu yang tidak mengubah nominal. Pembatalan cuti kemudian dan slip lama tetap valid. Koreksi Pemilik lulus di Windows, DV8910, dan Poco. | PASS |
| P02 | Oracle host menguji fitur OFF, payroll operasional dengan Keuangan OFF, dan posting wajib sesudah cutover ketika pilihan integrasi disembunyikan. Finance-only memakai gerbang Keuangan yang sama. Pilihan V90 dan status default OFF diperiksa pada migrasi. | PASS |
| P03 | Draf tidak menulis jurnal. Pengesahan serentak dengan kunci sama menghasilkan satu posting. Snapshot yang telah disahkan tetap dapat dibuka setelah revisi. | PASS |
| P04 | Oracle independen Rp3 juta lulus. Desember mengakui beban dan utang Rp3 juta dengan arus kas nol. Januari mencatat pembayaran Rp1 juta dan Rp2 juta, arus kas keluar Rp3 juta, utang akhir nol dan beban tambahan nol. | PASS |
| P05 | Pengesahan tanpa pemetaan ditolak atomik. Potongan Rp100.000 masuk kewajiban lain, dan perubahan pemetaan kemudian tidak menafsirkan ulang posting lama. Oracle lama mencakup komisi, lembur, pembulatan dan sumber efektif. Klasifikasi yang belum didukung ditahan untuk tinjauan. | PASS |
| P06 | Pencairan Rp1 juta, angsuran Rp250.000, koreksi ke Rp100.000 serta empat saldo jurnal cocok di host. Rute UI koreksi lulus di Windows dan DV8910. | PASS |
| P07 | Oracle lebih bayar Rp50.000, pengembalian pembayaran, pelepasan angsuran dan reversal slip lulus di host. Percobaan pertama menemukan residu Rp50.000 pada dua akun. Rerun membuktikan kedua saldo kembali nol. | PASS |
| P08 | Host memeriksa bank, dompet, dana belum dikonfirmasi, revisi basi, dan sesi laci yang salah. Retry laci menyisakan satu event fisik. Kas luar laci diuji melalui rekening cadangan pada fixture native. | PASS |
| P09 | Oracle host memaksa satu pembayaran gagal dan satu berhasil. Retry melewati item sukses. Konfirmasi, pembatalan sisa dan penerbitan batch pengganti menjaga fakta yang sudah dicatat. Benchmark native menyimpan lima pembayaran. | PASS |
| P10 | Fixture native memakai donor V90 terisi. Host menguji preview basi, retry konfirmasi yang sama, kasbon/utang awal, dan tautan pengeluaran Rp25.000 tanpa penambahan jurnal atau perubahan dana. Saldo utang lama Rp50.000 tetap tercatat. | PASS |
| P11 | Validator dua arah menolak kaki salah yang tetap seimbang. Oracle menyimpan pengamatan saldo dompet melalui Keuangan tanpa posting baru. Rincian jurnal membuka slip atau kasbon. Koreksi sumber tetap melalui payroll. | PASS |
| P12 | Laba rugi dua periode, arus kas, posisi utang Rp150.000, kategori biaya payroll dan drilldown lulus di host. Suite laporan M5.15.3 lulus ulang dengan timeout sesuai suite. | PASS |
| P13 | Oracle laba Rp20 juta dan bagian Investor Rp6 juta lulus. Pembayaran Januari mempertahankan laba Desember dan penetapan yang sudah disahkan. Regresi Investor lama mencakup settlement dan pembalikan. | PASS |
| P14 | Oracle membuktikan rasio 15% terhadap omzet dan 37,5% terhadap laba kotor, keduanya tidak tersedia bila penyebut tidak sesuai. Jabatan historis, periode pembanding, dan nilai terposting tetap sesuai setelah perpindahan jabatan. | PASS |
| P15 | Oracle split shift menghitung 4 jam kerja dan 0,5 hari cuti, mengabaikan absensi pada filter manual, serta mempertahankan hasil awal setelah keputusan dibatalkan kemudian. Replay payroll sesi malam lulus. Angka kehadiran hanya ditampilkan bila kalender dapat dinilai. | PASS |
| P16 | Saldo dan pembayaran as-of lulus pada oracle Desember/Januari. Kasbon dan utang dipisahkan dari pembayaran aktual. Rekonsiliasi saldo mengikuti bukti Keuangan dan filter tanpa provenance menunjukkan nilai tidak tersedia. | PASS |
| P17 | Rute Manajemen Karyawan → Analitik Karyawan, pencarian pengaturan ID/EN, lebar 320/360 piksel, teks 150%, dan lanskap lulus. PDF dibuat melalui rute produksi; Rp3.300.000 diverifikasi pada worksheet XLSX yang dihasilkan. | PASS |
| P18 | Pergantian ke Gudang menyembunyikan gaji. DV8910 dan Poco memeriksa flag keamanan jendela. Restore sukses mencabut grant lama serta mempertahankan data jurnal. | PASS |
| P19 | Injeksi kegagalan SQL pada akrual, kaki pembayaran dan sesudah event laci menyebabkan rollback. Retry, pembayaran kolektif parsial serta race finalisasi lulus. | PASS |
| P20 | Migrasi donor V90 terisi membandingkan kolom/fakta terdahulu. Fresh V91 dibuka di host dan Chromium. Migrasi tidak memposting histori. Upgrade mandiri dicatat setelah gerbang teknis. | PASS |
| P21 | Chromium, Poco F6 dan Realme C11 lulus Restore Aman V91 dan reopen. Arsip Poco mencakup event laci nyata dalam fixture dan perjanjian Investor. DV8910 lulus Restore Aman arsip legacy V90. | PASS |
| P22 | Kaki salah dengan aritmetika seimbang ditolak sebelum promosi pada Chromium dan native, dengan penerima tetap utuh. Oracle host menolak mutasi yang sama. | PASS |
| P23 | Realme lulus benchmark 100 karyawan, 12 periode, 1.200 slip dan 60 pengesahan. Tujuh sampel analitik serta jurnal dan satu batch lima pembayaran dicatat. | PASS |
| P24 | Windows, Chromium dan tiga perangkat lulus sesuai cakupan komplementer yang dicatat. Build APK memverifikasi paket, tanda tangan, ABI dan alignment 16 KiB. | PASS |
| P25 | Rilis +87/V91 dan dokumentasinya telah diverifikasi. Satu pembaruan mandiri Poco F6 lulus pemeriksaan checkpoint, migrasi dan startup setelah verifikasi commit penutupan di remote. | PASS |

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
[Bukti fase Restore Aman](evidence/m5173/poco-safe-phase.json).
Uji ulang UI Poco kemudian lulus koreksi Pemilik, penolakan Gudang,
flag jendela aman dan Kasir. APK fixture sebelumnya dipulihkan.
[Bukti Poco F6](evidence/m5173/poco-pass.json).

## Benchmark Realme C11

Profil ARM32 `6a97cb18…` membuat data sintetis dalam SQLCipher. Setup
132,216 dtk dan workload pembentukan payroll 663,755 dtk termasuk setup.
RSS pada checkpoint pengukuran payroll mencapai 178.241.536 byte. RSS
setelah analitik dan Kasir tercatat 145.506.304 byte. Total lease
1.688, waktu tahan gabungan 692,825 dtk, dan waktu tunggu gabungan 49,534 ms.

| Jalur | Pertama | p50 hangat | p95 hangat | Sampel hangat |
| --- | ---: | ---: | ---: | ---: |
| 100 draf | 36,523 dtk | 36,573 dtk | 37,189 dtk | 11 |
| Satu slip | 349,7 ms | 349,8 ms | 366,5 ms | 11 |
| Seluruh halaman periode | 533,5 ms | 533,3 ms | 534,0 ms | 11 |
| Analitik karyawan | 1.934,1 ms | 1.899,8 ms | 1.900,2 ms | 6 |
| Jurnal saldo awal payroll | 181,7 ms | 182,1 ms | 182,6 ms | 6 |

Cutover 60 posisi memerlukan 6,844 dtk dan pencatatan lima pembayaran
memerlukan 3,181 dtk. Sampel Kasir tunggal mencatat pindai 133,2 ms,
pencarian 382,4 ms dan checkout 1.100,0 ms. V90 sebelumnya mencatat p95
100 draf 37,239 dtk, satu slip 350 ms dan seluruh halaman 550 ms. Sampel
yang sedikit tidak membuktikan perubahan kinerja umum. Dua jalur baru
memakai rentang tanggal dan halaman terbatas. Pengukuran memisahkan
setup, workload payroll yang sebanding, dan posting serta baca baru.
[Bukti Realme C11](evidence/m5173/realme-pass.json).

## Pembaruan mandiri Poco F6

Setelah commit penutupan `ec2fb05a6e4617fd2a261dc59ec3d4a5c8cf5e7f`
terverifikasi di `origin/main`, paket `com.example.kasir_app.skybee`
diperbarui sekali secara in-place dari `0.5.17+86 / V90` ke
`0.5.17+87 / V91`. Identitas paket, versi, hash APK terpasang dan
sertifikat cocok. Dua berkas checkpoint SQLCipher terverifikasi, dengan
material kunci dilindungi Windows DPAPI CurrentUser. UID tetap sama dan
177 berkas paket cocok sebelum startup.

Startup menampilkan Kasir setelah migrasi V90 ke V91. Isi 253 tabel
sebelumnya cocok dari total 263 tabel, dengan 10 tabel payroll tambahan
masih kosong. SQLite `quick_check` menghasilkan `ok` dan pemeriksaan
foreign key lulus. Sebelas berkas paket operasional pembanding cocok.
[Bukti pemasangan Poco F6](evidence/m5173/rollout-poco-87.json).

## Artefak dan bukti tambahan

- Sumber aplikasi kandidat dibekukan pada commit
  `fe22168fbf0ca13cf6d2a22e02b7ee19d3798881`. Commit bukti berikutnya
  mencakup uji dan dokumentasi.
- [Hasil uji Windows dan analyzer](evidence/m5173/host-verified.json).
- [Chromium Restore Aman](evidence/m5173/chromium-safe.json).
- [Paket Android, ABI, tanda tangan dan build Web](evidence/m5173/candidate-builds.json).
- [Oracle tanggal dan cutover](../test/m5173_payroll_cutover_test.dart),
  [sumber dana, laci dan batch](../test/m5173_payroll_funds_test.dart),
  [laba, rasio dan Investor](../test/m5173_investor_payroll_test.dart).
