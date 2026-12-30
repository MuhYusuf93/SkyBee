# Penyempurnaan penutup M5.17.3

**OPEN.** Baseline mandiri `0.5.17+87 / V91` telah dipasang dan diverifikasi
di Poco F6. `origin/main` pada awal pekerjaan menunjuk `0d07b1f`.
Penerimaan awal tetap CLOSED. Kandidat penyempurnaan `0.5.17+88 / V92`
memerlukan bukti gerbang RF11 dan RF12 sebelum pembaruan mandiri.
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
| RF03 | Oracle split shift, cuti parsial, hasil periode lampau tetap sama sesudah pembatalan; kasus riwayat lain di suite payroll dan absensi. | PASS untuk oracle split shift |
| RF04 | Windows memeriksa 44 sumber sintetis bertimestamp sama, pagination tanpa duplikasi, pencarian ID dan filter tanggal. | PASS |
| RF05 | Windows menguji data V91 isi, release/relink, race, retry, reversal, integritas dan invariansi jurnal, dana, opening, payroll, kasbon, dan data Investor. | PASS untuk host |
| RF06 | Dua slip pekerja yang sama menghasilkan Rp1.200.000 ÷ 120 jam = Rp10.000/jam. Jam pekerja lain tidak ikut pembagian. Rata-rata bruto dan biaya memakai penyebut unik. Rentang kerja yang bergeser membuat biaya per jam tidak tersedia. | PASS |
| RF07 | Tren, detail, mutasi dan laporan dibaca dari sumber program. Oracle Windows memeriksa nominal dan filter pada detail. Cakupan perangkat dicatat terpisah. | PASS untuk host |
| RF08 | Windows lulus pada lebar 320/360 piksel, teks 150%, lanskap, rekap slip, dan pembatasan sesi. Chromium membuktikan ekspor XLSX rute produksi. | PASS untuk host/Chromium |
| RF09 | Bukti pengeluaran historis tanpa arus uang baru diuji bersama RF05. Pengakuan dan penyelesaian kewajiban reimbursement baru diblokir oleh model sumber saat ini. | PASS untuk bukti historis di host |
| RF10 | Migrasi V91 isi dan fresh V92, koreksi kasbon, laci, Investor, serta nol beban tambahan saat pembayaran Januari lulus pada host. Chromium menerima arsip Aman dengan riwayat relink dan menahan promosi untuk kronologi atau kaki jurnal yang salah. | PASS untuk host/Chromium |
| RF11 | Windows, Chromium, DV8910, Realme C11 dan Poco F6. | OPEN |
| RF12 | Penutupan di remote sebelum satu pembaruan mandiri V92. | OPEN |

[Uji filter/ekspor](../test/m5173_analytics_snapshot_test.dart) ·
[Uji kalender](../test/m5172_payroll_sources_test.dart) ·
[Uji pencarian, migrasi dan relink](../test/m5173_historical_reconciliation_test.dart) ·
[Uji cohort biaya](../test/m5173_labor_cohort_test.dart).
[Bukti Windows](evidence/m5173-final/windows-host.json) ·
[Bukti Chromium](evidence/m5173-final/chromium-safe.json).

## Lingkungan dan pembaruan mandiri

Flutter l10n memverifikasi 3.959 pesan dua bahasa. DV8910, Poco F6 dan
Realme C11 terlihat di ADB. Pemilik mengonfirmasi Realme C11 kembali
tersedia untuk pengujian. Kandidat belum dipasang pada `.skybee`.
Pengujian arsip hanya mencakup Backup Aman dan Restore Aman karena
kontrak sumber persisten V92 berubah. Bukti sebelumnya tetap berlaku
untuk pemasangan `+87`, jalur perangkat keras pindai/cetak, serta mode
Sederhana yang tidak disentuh.
