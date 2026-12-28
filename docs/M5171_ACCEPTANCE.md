# M5.17.1 · Jadwal Kerja, Shift, dan Absensi Karyawan

**Status OPEN.** Baseline `c8bde85`, `0.5.17+81 / V85`. Kandidat
`0.5.17+82 / V86`. Aktivasi milestone berasal dari instruksi Pemilik
yang menunjuk prompt utama, roadmap dan addendum pascapenutupan.

## Kontrak data dan akses

- Migrasi V86 menambah tabel dan indeks, serta flag dengan nilai awal
  OFF untuk toko V85. Preset Custom mengaktifkan kemampuan opsional.
- Periode dan atribut memakai fakta efektif M5.17, dengan referensi
  revisi terpisah. Sesi, event asli, koreksi dan keputusan administratif
  dapat ditelusuri. Keutuhan struktur diuji saat staging pemulihan.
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
| A09–A13 | Alur Bebas, shift lintas malam dan pola berlaku ke depan tercakup. Salin minggu, tukar shift dan kombinasi split shift memerlukan pengujian penerimaan tambahan. |
| A14–A19 | Istirahat aktual, durasi hadir/net dan koreksi diuji. Kasus toleransi tepat di ambang, pause clock, serta seluruh desain alur input kurang lengkap belum selesai diverifikasi. |
| A20–A22 | Domain berjalan offline. Persistensi proses dan deteksi anomali lintas restart membutuhkan bukti perangkat. |
| A23–A25 | Cuti disetujui dan aktual bertumpuk dapat dipertahankan. Kuota setengah hari, retry persetujuan dan pembatalan diuji. Variasi penuh dashboard libur/dinas luar menunggu uji. |
| A26–A29 | Kandidat lembur, persetujuan terpisah, koreksi event dan penolakan sesi tanpa grant diuji. Uji gabungan seluruh variasi masih diperlukan. |
| A30–A31 | Gate hanya berlaku pada hubungan akun Pemilik sah. Pintasan, peringatan dan override mencatat tindakan pada jalur sesi kas. Cakupan penerimaan operasional pada perangkat masih diperlukan. |
| A32–A33 | Detail berhalaman dan ekspor PDF/XLSX dari pilihan konsisten diuji terarah. Rekonsiliasi laporan kehadiran untuk seluruh kategori administrasi masih terbuka. |
| A34–A36 | Fresh/upgrade SQLite, pemulihan Web, fixture benchmark 100 profil dan regresi Kasir dijalankan. Bukti pemulihan SQLCipher serta dampak platform perangkat memperbarui baris ini terpisah. |
| A37–A40 | Input kalender mendatang, sumber shift, audit original dan validasi struktur tercakup sebagian. Penggajian menunggu milestone tersendiri. |
| A41–A45 | Regresi M5.17, koreksi batas akhir setelah shift dimulai, pemulihan kelayakan dan persetujuan lembur dari sesi diuji. Relasi akun bersama dan cabang lifecycle lain memerlukan cakupan tambahan. |
| A46–A49 | Kalender mendatang, histori V85, V86 staging dan rekap bulanan mempunyai fixture terarah. Uji pada ketiga perangkat tetap wajib. |

### Kinerja dan perangkat

Fixture Windows berisi 100 profil, 78.400 sesi dan 178.182 revisi
event pada tiga tahun kalender. Satu panggilan awal dan enam panggilan
berikutnya dicatat dalam mikrodetik. Angka ini tidak menjadi SLA perangkat.
Percobaan Android pertama menemukan adapter SQLCipher menolak nilai
binding null pada parameter filter opsional. Versi berikutnya membentuk
predikat bersyarat dan meneruskan argumen yang tersedia. Percobaan awal
tetap tercatat.

Realme C11 lepas dari daftar ADB ketika fixture siap. Pemilik telah
diberi tahu. Persyaratan perangkat Realme tetap berlaku.
