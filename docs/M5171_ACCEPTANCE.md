# M5.17.1 · Jadwal Kerja, Shift, dan Absensi Karyawan

Dokumen ini menyimpan penerimaan baseline `0.5.17+82 / V86`.
Hasil kandidat V88, matriks aktif, dan bukti perangkat terbaru ada
di [penyempurnaan akhir](M5171_FINAL_REFINEMENT.md).

**Status OPEN.** Laporan ini mempertahankan bukti kandidat awal
`0.5.17+82 / V86` dari baseline `c8bde85`, `0.5.17+81 / V85`.
Kandidat penyempurnaan `0.5.17+83 / V87` dan tindak lanjut
`0.5.17+84 / V88` dicatat terpisah, termasuk hasil fisik QR/Code 128
dan gerbang yang menunggu Realme C11.
[Penyempurnaan dan verifikasi](M5171_FINAL_REFINEMENT.md).
Aktivasi milestone berasal dari instruksi Pemilik
yang menunjuk prompt utama, roadmap dan addendum pascapenutupan.

## Kontrak data dan akses

- Migrasi V86 menambah tabel dan indeks, serta flag dengan nilai awal
  OFF untuk toko V85. Preset Custom mengaktifkan kemampuan opsional.
- Periode dan atribut memakai fakta efektif M5.17, dengan referensi
  revisi terpisah. Sesi, event asli, koreksi dan keputusan administratif
  dapat ditelusuri. Keutuhan struktur diuji saat staging pemulihan.
- Sesi aktif unik per karyawan pada basis data. Perintah berulang memakai
  identitas operasi yang sama; event dan proyeksi sesi ditulis dalam satu
  transaksi. Konflik kelayakan diperiksa kembali terhadap riwayat efektif.
- PIN memakai derivasi dan penyimpanan kredensial aplikasi, dengan
  pembatas percobaan yang persisten. Kartu memuat pengenal buram.
  Pencarian barang menolak format kartu absensi. Alur scan dan absensi
  diproses lokal, dengan pemberitahuan terpisah untuk anomali waktu.
- Akun individu operator dan banyak kasir aktif tetap
  `DEFERRED_BY_OWNER / ACCEPTED_LIMITATION`. PIN absensi terpisah dari
  akses operasional. Cakupan M5.17.2 dan milestone selanjutnya menunggu
  instruksi Pemilik.

## Pemeriksaan

### Rute dan keputusan

Pemilik membuka **Pengelolaan → Manajemen Karyawan → Kehadiran Harian**.
Menu tersebut berisi jadwal, riwayat, izin/cuti, lembur, input manual,
serta PIN dan kartu. Pengaturan tingkat toko dan pencarian Settings
menautkan **Pengaturan Absensi**. Kasir membuka **Lainnya → Absensi**
atau ikon absensi di layar kunci. Kartu tidak membuka sesi Kasir.
Lihat [alur ATT-01–05](ALUR_LENGKAP_APLIKASI_SKYBEE.md#alur-absensi).

Aktual, pengurangan istirahat dan toleransi disimpan terpisah.
Lembur membedakan kandidat durasi dari persetujuan administratif.
Riwayat menyimpan alasan, metode, versi, pencatat atau identitas
profil, zona toko dan offset waktu. Koreksi profil maupun perubahan
template tidak menulis ulang fakta yang sudah dipakai. Untuk konflik
ketenagakerjaan, Pemilik dapat menyelesaikan sesi yang terbuka atau
menerbitkan koreksi yang dapat ditelusuri. Calon konsumen M5.17.2
perlu membaca sumber immutable, versi yang disetujui dan penanda
konflik. Hasil sementara memerlukan peninjauan.

### Matriks skenario

Hasil di bawah membedakan cakupan yang teruji dari gerbang yang
memerlukan bukti tambahan. Status **teruji sebagian** bukan
kelulusan seluruh skenario pada tabel prompt pemilik.

| ID | Cakupan pemeriksaan |
| --- | --- |
| A01–A03 | Migrasi V85 mempertahankan OFF dan histori. Preset Custom serta penolakan mematikan absensi selama sesi aktif tercakup pada fixture domain. |
| A04–A08 | Profil tanpa akun, kartu dengan PIN, PIN salah, retry dan pengamanan grant tercakup. Fixture ekspor menghasilkan PDF kartu QR dan Code 128. Dekode fisik dan perangkat input fisik belum diverifikasi. |
| A09–A13 | Alur Bebas, shift lintas malam dan pola berlaku ke depan tercakup. Uji Windows terarah mencakup assignment massal, salin minggu, tukar shift, split shift dan penolakan overlap. |
| A14–A19 | Istirahat aktual, durasi hadir/net, ambang toleransi dan dua flag terlambat/pulang awal diuji. Variasi clock dan seluruh alur input kurang lengkap masih teruji sebagian. |
| A20–A22 | Domain berjalan offline. Restart terisolasi menguji kelanjutan sesi saat istirahat. Uji Windows menilai perubahan zona dan event aktual di luar urutan. |
| A23–A25 | Cuti disetujui dan aktual bertumpuk dapat dipertahankan. Kuota setengah hari, retry persetujuan dan pembatalan diuji. Variasi penuh dashboard libur/dinas luar menunggu uji. |
| A26–A29 | Kandidat lembur, persetujuan terpisah, koreksi event dan penolakan sesi tanpa grant diuji. Uji gabungan seluruh variasi masih diperlukan. |
| A30–A31 | Gate hanya berlaku pada hubungan akun Pemilik sah. Pintasan, peringatan dan override mencatat tindakan pada jalur sesi kas. Cakupan penerimaan operasional pada perangkat masih diperlukan. |
| A32–A33 | Dashboard memfilter karyawan dan menampilkan waktu awal/terakhir. Detail, ringkasan dan ekspor PDF/XLSX membaca pilihan sesi yang konsisten. Keputusan administratif terbaru tampil terpisah dengan tanda konflik. Uji mencakup angka kandidat dan persetujuan pada XLSX. |
| A34–A36 | Fresh/upgrade SQLite, metode Aman serta Sederhana untuk V85 dan V86 pada SQLCipher, pemulihan Web, benchmark 100 profil dan regresi Kasir terarah dijalankan. Lingkup data benchmark dan arsip per perangkat dijelaskan di bawah. |
| A37–A40 | Input kalender mendatang, sumber shift, audit original dan validasi struktur tercakup sebagian. Penggajian menunggu milestone tersendiri. |
| A41 | Batas awal revisi bisnis V85 dan konflik akhir setelah shift dimulai diuji. Uji gabungan seluruh transisi periode dan koreksi beruntun masih terbuka. |
| A42 | Uji kebijakan Windows mencakup profil tanpa akun, identitas khusus pada pintasan, akun Pemilik tertaut dan override. Penerimaan alur operator bersama pada semua perangkat masih terbuka. |
| A43 | Sesi asli tetap tersedia setelah akhir kerja, dan restart terisolasi melanjutkan status istirahat. Skenario pulih pada setiap varian nonaktif, arsip dan pencabutan akses masih terbuka. |
| A44 | Fixture shift lintas malam menyimpan tanggal asal, durasi aktual dan konflik batas akhir kerja. Split shift dan penolakan overlap diuji terpisah. |
| A45 | Fixture memeriksa histori persetujuan dan penilaian ulang saat sesi maupun kelayakan berubah. Artefak sumber dan revisi lama tetap dibaca. Variasi perubahan jabatan, tipe dan template belum seluruhnya dipadukan. |
| A46 | Rencana masa depan dan pola pergantian tahun diuji pada domain. Widget tanggal manual kabisat dan pembatalan lulus pada ketiga perangkat. |
| A47 | Arsip V85 sah dengan pola revisi lama sintetis dipulihkan ke V86 pada ketiga perangkat. Arsip yang dibuat langsung oleh setiap build +80/+81 belum diuji terpisah pada kandidat ini. |
| A48 | SQLCipher dan Chromium menolak proyeksi absensi invalid saat staging. Positif V86 mengembalikan histori event. Seluruh variasi referensi dan duplikasi maupun arsip sah dengan setiap jenis konflik masih terbuka. |
| A49 | Rekap bulanan menggunakan batch fakta efektif dan paging tanggal. Benchmark sintetis inti dan campuran lulus pada ketiga perangkat. Konsistensi agregat/detail dan ekspor diuji terarah. Variasi data tambahan tercatat pada gerbang terbuka. |

### Bukti platform

- **Windows.** Suite gabungan terbaru lulus 28 pengujian, termasuk
  regresi karyawan M5.17, Kasir, dan migrasi. Pengujian terarah meliputi jadwal,
  PIN/cooldown, widget tanggal/HID, ringkasan dan ekspor. Jumlah per
  rangkaian tercatat di [bukti platform](evidence/m5171/platforms.json).
  Rangkaian regresi tambahan lulus 74 uji scanner sintetis, pencarian,
  penguncian Kasir, laci kas, dan kebijakan absensi. Satu benchmark
  opsional pencarian mendalam M5.8 dilewati sesuai konfigurasi standar.
- **Chromium.** Fixture staging memulihkan arsip V86 sah dengan dua
  event dan satu keputusan cuti, menghasilkan XLSX, serta menolak
  histori bisnis yang rusak. Unduhan PDF lokal pada
  fixture cocok dengan bytes sumber saat jaringan diblokir. Build
  aplikasi produksi Web diperiksa terpisah dari fixture.
- **Android.** APK operasional dan kandidat mandiri +82 dibangun secara
  lokal. Check APK memeriksa ID paket, sertifikat, versi, launcher,
  ABI dan penyelarasan 16 KiB. Instalasi uji memakai paket `.integration`
  dan memulihkan APK sebelumnya secara in-place.

| Perangkat | Bukti perangkat fisik |
| --- | --- |
| DV8910 (hardware) / AX810 (reported model) / DV8947-KIX (reported device), Android 11 | Fixture profile +82/V86. Domain, filter dashboard, pemulihan terenkripsi, restart, widget kalender/input dan kedua benchmark lulus. CCTV kembali ke foreground tanpa force-stop. [Bukti DV8910](evidence/m5171/dv.json). |
| Realme C11 (RMX3231), Android 11 ARM32 | Fixture profile +82/V86. Domain, filter dashboard, pemulihan terenkripsi, restart, kalender/input dan kedua benchmark lulus setelah USB tersambung kembali. Lima fase mencatat nol ANR. Build 79 fixture sebelumnya, UID dan berkas awal terverifikasi setelah pemulihan. [Bukti Realme](evidence/m5171/realme.json). |
| Poco F6 | Fixture profile +82/V86. Domain, filter dashboard, pemulihan terenkripsi, restart, widget kalender/input dan kedua benchmark lulus setelah koneksi kembali. Uji domain ulang mencatat nol ANR. [Bukti Poco](evidence/m5171/poco.json). |

Pemulihan Android pada ketiga perangkat meliputi V85 Aman dan Sederhana
dengan revisi lama sintetis, V86 Aman dan Sederhana dengan event, serta
arsip autentik dengan proyeksi tidak valid. Penolakan mempertahankan
penerima. Bukti M5.17 dari ketiga perangkat tetap berlaku untuk fondasi
yang telah ditutup. Arsip yang dihasilkan langsung dari tiap APK +80 dan
+81 masih termasuk cakupan tambahan A47. Bukti terdahulu untuk printer
penjualan dan penjadwalan Google Drive tetap berlaku bagi jalur yang
tidak berubah. Kandidat menguji validasi isi arsip, dokumen kehadiran
dan kartu absensi secara terarah.

### Kinerja

Fixture deterministik berisi 100 profil, 78.400 sesi dan 178.182 revisi
event pada tiga tahun kalender. Setiap pengukuran mengambil panggilan
pertama dan enam panggilan berikutnya. Nilai di bawah dalam milidetik
dengan urutan **pertama / p50 / p95**. Fixture inti mengukur sesi
dengan variasi istirahat dan koreksi event. Fixture campuran menambah
split shift, periode kerja kembali, cuti, lembur dan 11 keputusan
administratif pada volume yang sama. Rekap campuran mencakup keputusan
serta pemeriksaan konflik. Hasil pengukuran tidak menetapkan SLA.

| Lingkungan | Dashboard tanpa sesi | Dashboard berisi sesi | Rekap sesi bulanan |
| --- | ---: | ---: | ---: |
| Windows SQLite FFI | 8,9 / 4,0 / 4,1 | 14,7 / 9,9 / 11,4 | 469,4 / 367,9 / 416,4 |
| DV8910 Android 11 SQLCipher, profile | 64,0 / 53,3 / 57,1 | 113,6 / 94,5 / 98,0 | 4.122,8 / 4.032,4 / 4.063,0 |
| Realme C11 Android 11 ARM32 SQLCipher, profile | 128,5 / 75,7 / 83,1 | 218,3 / 124,2 / 148,9 | 7.076,0 / 4.810,8 / 4.877,5 |
| Poco F6 SQLCipher, profile | 94,7 / 95,0 / 99,9 | 62,8 / 41,2 / 47,8 | 3.909,1 / 2.995,8 / 4.161,6 |

| Fixture campuran | Rekap bulanan | Ekspor XLSX | Scan / pencarian / checkout p95 |
| --- | ---: | ---: | ---: |
| Windows SQLite FFI | 362,1 / 319,9 / 335,1 | 88,5 / 25,5 / 31,7 | 1,7 / 3,1 / 11,4 |
| DV8910 Android 11 SQLCipher, profile | 6.801,4 / 6.719,9 / 6.740,1 | 316,4 / 287,5 / 304,4 | 161,2 / 279,9 / 1.020,1 |
| Realme C11 Android 11 ARM32 SQLCipher, profile | 6.697,8 / 6.646,1 / 6.679,1 | 380,5 / 350,8 / 353,0 | 133,6 / 233,8 / 850,5 |
| Poco F6 SQLCipher, profile | 6.755,3 / 6.805,5 / 7.004,3 | 81,5 / 32,4 / 36,4 | 134,5 / 233,9 / 933,1 |

Fixture M5.17 V85 mode debug mencatat p95 scan, pencarian dan checkout
sebesar 136,4 / 329,7 / 982,3 ms pada Poco F6 dan
134,2 / 300,0 / 900,2 ms pada Realme C11. Mode, ukuran data dan
jumlah sampel tiap rangkaian dicatat terpisah.
[Poco F6](evidence/m517/poco.json) · [Realme C11](evidence/m517/realme.json).

### Temuan dan gerbang

| Temuan | Dampak dan status |
| --- | --- |
| Tinggi · Filter opsional SQLCipher | Percobaan awal pada DV8910 dan Poco F6 gagal karena binding `null`. Query sekarang hanya mengirim argumen filter yang berlaku. Domain dan arsip pada kedua perangkat lulus pada percobaan berikutnya. |
| Sedang · Kalender dalam harness Android | Percobaan awal gagal ketika input tanggal kabisat sintetis belum mengisi field. Harness mengaktifkan registrasi `TestTextInput` secara eksplisit. DV8910 dan Poco F6 lulus saat diulang. Hasil percobaan tetap tercatat per APK. |
| Sedang · Asersi riwayat arsip V85 | Fixture tambahan pada Poco F6 berhasil mempromosikan V85 Sederhana, lalu mengharapkan jabatan revisi berikutnya untuk tanggal lama. Asersi disesuaikan untuk memeriksa tanggal kelayakan, jabatan historis dan snapshot revisi terbaru secara terpisah. Pengulangan lulus pada DV8910 dan Poco F6. |
| Sedang · Waktu rekap campuran | Rekap 2.300 sesi dan keputusan administratif pada ketiga perangkat memerlukan sekitar 6,7–7 detik pada p95 mode profile. Angka dicatat untuk evaluasi responsivitas. |
| Sedang · ANR Poco F6 | Android mencatat timeout fokus jendela pada 20:27:58,674 dan exit ANR pada 20:28:08,363 waktu lokal. Pemilik melaporkan melepas USB sekitar 20:28. Penyebab belum terverifikasi. APK fixture terdahulu dipulihkan in-place setelah USB kembali. UID, hash 3.147 berkas fixture yang dibandingkan, dan identitas kedua paket yang dilindungi cocok saat pemulihan. Domain lulus tanpa laporan ANR pada percobaan ulang. |
| Riwayat · Realme C11 | Pemilik melepas USB untuk menerima panggilan, lalu menyambungkan perangkat kembali pada 29 Desember 2026. Preflight awal mencatat 4,86 GB ruang, dengan estimasi ruang kerja dan pemulihan 1,70 GB untuk uji domain. |
| Terbuka · Cakupan penerimaan | Lengkapi bukti arsip dari APK +80/+81, variasi lifecycle dan operator bersama, serta matriks fisik scanner/kamera sesuai cakupan. Rangkaian fixture wajib pada ketiga perangkat telah selesai. |

### Pengulangan penerimaan Android

Siapkan setiap fixture dengan `tools/test_android.ps1`, serial yang
telah dikonfirmasi, `-PrepareOnly`, `-BuildMode profile`, dan
`-AdditionalDartDefines KASIR_FIXTURE_BACKGROUND_PAUSED=true`. Simpan
masing-masing APK hasil build dengan nama khusus. Uji dijalankan
in-place dengan `tools/run_m510_android.py` dan versi `0.5.17` build
`82`; pemulihan fixture dan perbandingan data dilakukan per tahap.
Preflight identitas, sertifikat dan ruang memperhitungkan ukuran kedua
APK, kebutuhan staging dan cadangan kerja. Untuk restart, gunakan
`--restart-marker M5171_RESTART_READY`. Ikuti aturan perlindungan CCTV
untuk DV8910 dan beri jeda antara tahap agar pemulihan selesai.

| Entrypoint dalam `integration_test/` | Marker kelulusan | Pengaturan tambahan |
| --- | --- | --- |
| `m5171_test.dart` | `M5171_RESULT` | Domain serta regresi riwayat efektif. |
| `m5171_restore_test.dart` | `M5171_RESTORE_RESULT` | Arsip sah dan penolakan staging. |
| `m5171_restart_test.dart` | `M5171_RESTART_RESULT` | Restart paket fixture dengan marker di atas. |
| `m5171_ui_benchmark_test.dart` | `M5171_UI_RESULT` | Kalender dan input sintetis. `KASIR_M5171_BENCHMARK=true` menyertakan benchmark inti. |
| `m5171_ui_benchmark_test.dart` | `M5171_MIXED_RESULT` | Gunakan `KASIR_M5171_BENCHMARK_MIXED=true` untuk rekap, ekspor dan Kasir pada data campuran. |

Pada akhir pengujian kandidat +82, M5.17.1 masih OPEN. Paket mandiri
`.skybee` di Poco F6 saat itu masih `0.5.17+81`. Milestone M5.17
sudah CLOSED.
