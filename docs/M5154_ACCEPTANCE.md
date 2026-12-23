# M5.15.4 · Analitik Keuangan Lanjutan

**OPEN.** Kandidat `0.5.15+69 / V81`. Dasar `e6f4b24` mencakup
penutupan M5.15.3 pada `2f3e6e5` dan pemasangan `0.5.15+68 / V80`.
Penerimaan dan pemasangan perangkat diisi dari hasil aktual.

## Sumber, cakupan dan batas waktu

| Analitik | Sumber dan batas |
| --- | --- |
| Penjualan dan HPP | Snapshot barang setelah koreksi, pembatalan, diskon dan pajak yang berlaku. Jurnal mengesahkan penjualan tercatat. Penjualan operasional sebelum aktivasi tersedia terpisah. HPP parsial memakai kohort biaya diketahui dan cakupan berdasarkan aktivitas absolut. |
| Laba kotor dan hasil tercatat | Pendapatan barang dikurangi HPP kohort yang sama. Hasil tercatat memakai kelompok pendapatan dan biaya aktual serta penurunan nilai yang didukung. Margin memakai penyebut kohort yang positif. Penurunan margin memakai poin persentase. |
| Produk, kategori, kelompok | Identitas produk stabil dan nilai snapshot saat penjualan/retur. Kategori dan kelompok mengikuti katalog saat ini. Kuantitas hanya dijumlahkan saat seluruh kaki mempunyai satu satuan dasar yang sama. Peringkat kuantitas menggunakan satu satuan pilihan. |
| Pengeluaran dan rasio | Kaki jurnal biaya aktual dan penerimaan lain dengan kategori pada cutoff. Rincian memakai identitas akun, kategori dan nama historis yang sama. Biaya penyedia terpisah dari biaya operasional. Rasio biaya operasional memakai penjualan barang neto pada periode yang sama. |
| Dana dan arus kas | Saldo diketahui memakai konfirmasi per akun pada cutoff, termasuk akun arsip. Mutasi aktual dikelompokkan menurut aktivitas. Transfer antardana internal netral pada agregat. Dana tertunda dan piutang terpisah. |
| Piutang dan tagihan pemasok | Posisi jurnal pada cutoff serta piutang baru, koleksi dan koreksi sesuai sumber. Piutang tanpa tanggal jatuh tempo dan alokasi yang didukung disajikan tanpa klasifikasi terlambat. Tagihan memakai faktur, amendemen, pembayaran dan alokasi kredit sejak efektif sampai cutoff. Jatuh tempo pada cutoff memiliki kelompok sendiri. |
| Pencairan | Hasil aktual dan biaya tercatat per penyedia. Rasio hanya untuk biaya langsung dengan alokasi yang mendukung nilai aktual. Rata-rata durasi periode memakai bobot nominal alokasi yang memiliki waktu penerimaan. Dana tertunda tanpa tanggal historis yang didukung ditandai demikian. Selisih dan pengamatan berasal dari laporan kanonis. |
| Target dan proyeksi | Target opsional per toko, mata uang, bulan kalender dan metrik. Cakupan parsial ditandai sebelum menilai pencapaian. Batas biaya dan minimum dana menerima nol tanpa persen. Proyeksi mekanis hanya untuk bulan berjalan dengan minimal tujuh hari lokal selesai dan cakupan yang didukung. |

Rentang memakai tengah malam lokal awal dan tengah malam setelah tanggal
terakhir secara eksklusif. Tren dikelompokkan secara terbatas menurut bentang
hari, minggu atau bulan. Periode berjalan memakai hari selesai. Hari ini
tanpa hari selesai menampilkan aktual tanpa persentase pembanding. Pembanding
bulan atau tahun berjalan dipotong sampai bentang setara. Bulan kalender
penuh tetap memakai tanggal aktual dengan penanda panjang bulan berbeda.
Nilai negatif dan basis nol memakai selisih bertanda tanpa pertumbuhan biasa.

Insight membaca hasil yang sama. Ambang tampilan umum adalah 10 persen
dan setidaknya 100 unit minor, serta tiga poin persentase untuk penurunan
margin. Maksimum lima insight muncul sesuai bukti, tanpa dugaan penyebab.

## Gerbang penerimaan

| Lingkungan | Status |
| --- | --- |
| Windows | Enam uji analitik dan lima regresi M5.15.3 lulus melalui pemeriksaan terarah. Analisis statis bersih. Uji cakupan, target dan proyeksi dijalankan kembali setelah koreksi pengaturan fixture HPP. |
| Chromium | PASS untuk restore workspace V81, muat ulang, retensi target, margin −3 poin persentase, pembuatan PDF/CSV, dan sidik jari fakta tetap. [Bukti](evidence/m5154/chromium.json). |
| DV8910 / AX810 / DV8947-KIX | Pemilih dokumen PDF/CSV dijeda atas arahan Pemilik. Penerimaan selain pemilih memakai paket integrasi. |
| Realme C11 | Menunggu penerimaan paket integrasi. |
| Poco F6 | Menunggu penerimaan paket integrasi. |

Pemasangan mandiri kandidat +69 menunggu penutupan resmi. Bukti M5.15.3
tetap menjadi catatan tahap sebelumnya.

Angka uji pembanding mencakup penjualan Rp10 juta → Rp12 juta (+20%),
laba kotor Rp2,8 juta → Rp3 juta (+7,14%), biaya Rp1,1 juta → Rp1,5 juta
(+36,36%) dan hasil Rp1,7 juta → Rp1,5 juta (−11,76%). Margin 28% → 25%
dan subtotal tren penjualan Rp22 juta. HPP campuran menghasilkan laba
parsial Rp2 juta dengan cakupan 80%. Aktual Rp12 juta terhadap target
Rp15 juta menghasilkan 80% dengan sisa Rp3 juta. Ilustrasi penjualan 20
dari 30 hari dengan aktual Rp12 juta menghasilkan Rp18 juta. Uji PDF
memeriksa model baris yang dirender dan tanda pengenal format. Uji CSV
memeriksa nilai integer dan tipe baris.
