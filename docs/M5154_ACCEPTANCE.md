# M5.15.4 · Analitik Keuangan Lanjutan

## Penyempurnaan terarah 9.1–9.3 · CLOSED

Kandidat `0.5.15+70 / V81` dari `3b2320f` diterima pada 24 Desember 2026.
Penerimaan dan pemasangan +69 tetap tercatat sebagai bukti historis.

| Temuan | Kontrak |
| --- | --- |
| 9.1 | Pembilang memakai saldo kredit asli yang diposting, cocok dengan bruto checkout dikurangi pembayaran checkout tertaut. Penyebut memakai bruto dari dokumen yang sama, termasuk pajak dan administrasi. Void dalam kohort mengurangkan kedua nilai asli. Void di luar kohort, retur tanpa atribusi tender awal, cakupan sebelum aktivasi, dan basis bersih yang tidak layak tidak menghasilkan persentase. Penjualan neto, kredit baru, pelunasan dan saldo piutang mempertahankan definisinya. |
| 9.2 | Pencairan masuk basis bila nilai biaya langsung diisi secara eksplisit pada kolom MDR atau biaya lain, termasuk nol, dan pokok teralokasi cocok dengan komponen yang didukung. Dua biaya kosong tidak menetapkan nol. Pembalikan tertaut mengambil nilai asli dan menguranginya sesudah terlihat pada cutoff. Revisi biaya refund yang terpisah tidak mempunyai basis rasio biaya pencairan. |
| 9.3 | Perbandingan kelompok menyatukan akun, kategori, nama historis dan seed, termasuk NULL, dari kedua periode. Aktivitas yang absen bernilai nol hanya pada periode tercakup. Basis nol, nilai bertanda, rentang tidak sebanding dan cakupan tidak lengkap meniadakan persentase. Ekspor menyediakan baris saat ini, pembanding, dan perubahan. Label penyedia menyebut jenis angka. Ringkasan profitabilitas menyatakan total seluruh periode dan menyertakan konteks pilihan tanpa rincian kelompok tersaring. |

Penyempurnaan membaca fakta kanonis. Skema, arsip, dan aturan penulisan
transaksi tetap V81. Pengujian difokuskan pada jalur yang berubah.

Fixture `3b2320f` memposting penjualan neto Rp100.000 dengan pajak
sintetis Rp10.000. Kredit Rp110.000 menghasilkan porsi 100% dan kredit
campuran Rp55.000 menghasilkan 50% dengan bruto yang sama. Koleksi lama
Rp20.000 tetap terpisah. Retur dan void di luar kohort menghasilkan status
tidak tersedia. Biaya Rp7.000 atas dua pencairan yang didukung dengan basis
Rp2.000.000 menghasilkan 0,35%. Konfirmasi nol sendiri menghasilkan 0%,
biaya kosong tidak menghasilkan rasio, dan pembalikan tercatat belakangan
baru mengurangi pembilang serta penyebut setelah cutoff mencakupnya. Saldo
bank bertambah Rp993.000 saat pencairan Rp1.000.000 diposting dengan
potongan Rp7.000.

Kelompok Bunga pinjaman mempertahankan identitas akun dan membandingkan
Rp100.000 dengan Rp125.000, menghasilkan +Rp25.000 dan +25%. Fixture
memeriksa kelompok khusus periode pembanding dan periode kini, kategori
NULL pada biaya penyedia, basis nol, koreksi dan cakupan tidak lengkap.
Ringkasan profitabilitas mencantumkan klasifikasi katalog saat ini,
pengelompokan kategori, peringkat kuantitas, pencarian `=synthetic` dan
satuan `pcs`. Angka ringkasan mencakup seluruh periode. CSV mengamankan
awalan formula pada pencarian.

| Lingkungan | Hasil penyempurnaan |
| --- | --- |
| Windows | Sepuluh uji terarah lulus, termasuk empat pasang PDF/CSV pada fixture koreksi dan regresi pencabutan konfirmasi fee refund. Analisis statis bersih. [Bukti](evidence/m5154-refinement/host.json). |
| Chromium | Kueri dan ekspor pada workspace IndexedDB terisolasi lulus, fakta tetap cocok. [Bukti](evidence/m5154-refinement/chromium.json). |
| DV8910 / AX810 / DV8947-KIX | PASS pada Android 11 melalui `192.168.0.102:5555`. Rasio, perbandingan layar, empat PDF/CSV, pemilihan tujuan oleh Pemilik melalui MiXplorer, pembacaan balik, pembersihan dan isolasi terverifikasi. Saat perangkat dreaming, stay-awake sementara berubah dari `0` ke `7` dan pulih ke `0`. [Bukti](evidence/m5154-refinement/dv8910.json). |
| Realme C11 | PASS. Rasio, perbandingan layar, empat PDF/CSV, pembacaan balik pemilih dokumen, akses Pemilik, sidik jari fixture dan pembersihan berkas sintetis terverifikasi. [Bukti](evidence/m5154-refinement/realme-c11.json). |
| Poco F6 | PASS. Cakupan yang sama, dengan enam berkas ordinary dan 149 berkas mandiri tetap cocok. [Bukti](evidence/m5154-refinement/poco-f6.json). |

PDF diperiksa pada halaman yang memuat nilai rasio, identitas dan nilai
kelompok, label QRIS serta konteks profitabilitas. CSV diperiksa menurut
tipe baris, identitas tetap, unit, nilai integer, dan cakupan. Waktu kueri
terarah dicatat per perangkat. Bukti migrasi, restore dan fungsi hardware
historis tetap berlaku untuk jalur yang tidak terdampak.

APK mandiri lulus pemeriksaan paket, versi, sertifikat, SHA-256, tiga ABI
dan alignment 16 KiB. Poco F6 menerima satu pembaruan in-place dari +69 ke
+70 setelah penutupan `577c821` tercatat pada `main`, pada 24 Desember
2026 pukul 03:24:41 WIB. Paket dan sertifikat cocok serta UID tetap.
Checkpoint terenkripsi terverifikasi. Sidik jari 149 berkas mandiri
sebelum startup dan enam berkas ordinary cocok. Audit startup V81
mencocokkan fakta pada 201 tabel, dengan foreign key valid dan
`quick_check` menghasilkan `ok`. Pemilik membuka Analitik Keuangan Usaha.
Layar menampilkan panduan aktivasi atau opsi toko sesuai konfigurasi
perangkat. Angka dan ekspor diperiksa melalui fixture terisolasi.
[Bukti kandidat](evidence/m5154-refinement/standalone-apk.json) ·
[Bukti pemasangan](evidence/m5154-refinement/poco-rollout.json).

## Penerimaan awal +69

**CLOSED, 24 Desember 2026.** Rilis `0.5.15+69 / V81`. Dasar `e6f4b24`
mencakup penutupan M5.15.3 pada `2f3e6e5` dan pemasangan `0.5.15+68 / V80`.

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
| Windows | Enam uji analitik dan lima regresi M5.15.3 lulus dalam satu eksekusi terarah. Analisis statis bersih. [Bukti](evidence/m5154/host.json). |
| Chromium | PASS untuk restore workspace V81, muat ulang, retensi target, margin −3 poin persentase, pembuatan PDF/CSV, dan sidik jari fakta tetap. Ringkasan diperiksa pada viewport 420×820. [Bukti](evidence/m5154/chromium.json). |
| DV8910 / AX810 / DV8947-KIX | PASS untuk analitik, migrasi V80→V81, restore, restart, akses Pemilik, serta tulis dan baca kembali PDF/CSV melalui MiXplorer. Beban 10.000 kaki jurnal mencatat ringkasan 2.459 ms, filter 2.301 ms dan rincian 565 ms. [Bukti akhir](evidence/m5154/dv8910-document-picker.json) · [Fixture inti terdahulu](evidence/m5154/dv8910-core.json). |
| Realme C11 | PASS untuk analitik, migrasi V80→V81, restore, restart proses, akses Pemilik, pemilih PDF/CSV dan retensi fixture. Beban 10.000 kaki jurnal mencatat ringkasan 3.090 ms, filter 2.831 ms dan rincian 715 ms. [Bukti](evidence/m5154/realme-c11.json). |
| Poco F6 | PASS untuk analitik, migrasi V80→V81, restore, restart proses, akses Pemilik dan pemilih PDF/CSV. Sidik jari enam berkas ordinary dan 147 berkas mandiri tetap. Beban 10.000 kaki jurnal mencatat ringkasan 703 ms, filter 636 ms dan rincian 164 ms. [Bukti](evidence/m5154/poco-f6.json). |

Fixture inti menguji sumber `f4947ff`. Perubahan berikutnya merapikan
letak catatan cakupan tanpa mengubah kueri, penyimpanan atau ekspor.
Pemeriksaan baru pada sumber `9201cd6` memastikan catatan dapat dibuka
tanpa konflik posisi gulir di DV8910, Realme C11 dan Poco F6. Tidak ada
ANR pada PID fixture yang diperiksa. Hasil inti tetap berlaku pada jalur
yang sama. [Bukti tata letak Android](evidence/m5154/android-layout.json).

Sesudah Pemilik meminta pengujian dilanjutkan, DV8910 menguji paket
integrasi dari `ae7fe81` yang memakai kode aplikasi `9201cd6`. Pemilik
memilih tujuan lokal khusus melalui MiXplorer. PDF 53.487 byte dan CSV
8.570 byte lulus pembacaan kembali oleh penulis Android dan verifikasi
SHA-256. CSV memuat penjualan kini Rp12 juta, pembanding Rp10 juta,
hasil tercatat Rp1,5 juta dan pergeseran margin −3 poin persentase.
Berkas dan folder sintetis telah dibersihkan. Stay-awake bernilai `0`
sebelum dan sesudah uji. [Bukti pemilih DV8910](evidence/m5154/dv8910-document-picker.json).

Pengujian M5.15.3 yang terkait dijalankan sebagai regresi lima kasus.
Printer, pemindai, Drive aktif dan rangkaian historis lain berada di luar
dampak kode. Eksperimen foto produk M5.13.2 tetap pada worktree terpisah.

Angka uji pembanding mencakup penjualan Rp10 juta → Rp12 juta (+20%),
laba kotor Rp2,8 juta → Rp3 juta (+7,14%), biaya Rp1,1 juta → Rp1,5 juta
(+36,36%) dan hasil Rp1,7 juta → Rp1,5 juta (−11,76%). Margin 28% → 25%
dan subtotal tren penjualan Rp22 juta. HPP campuran menghasilkan laba
parsial Rp2 juta dengan cakupan 80%. Aktual Rp12 juta terhadap target
Rp15 juta menghasilkan 80% dengan sisa Rp3 juta. Ilustrasi penjualan 20
dari 30 hari dengan aktual Rp12 juta menghasilkan Rp18 juta. Uji PDF
memeriksa model baris dan tanda pengenal format pada fixture. Halaman
pertama PDF hasil pemilih Poco F6 juga dirender dan diperiksa secara
visual untuk penjualan, laba kotor, hasil tercatat dan cakupan HPP. Uji CSV
memeriksa nilai integer dan tipe baris. Berkas sintetis Poco F6 dan Realme
C11 dibersihkan sesudah pembacaan ulang dan verifikasi SHA-256.

## Pemasangan mandiri Poco F6

APK `com.example.kasir_app.skybee` dari `9201cd6` lulus pemeriksaan paket,
versi, sertifikat, SHA-256, ABI dan alignment 16 KiB. Poco F6 menerima satu
pembaruan in-place dari +68/V80 ke +69/V81 pada 24 Desember 2026 sesudah
commit penutupan `126f571` tercatat di `main`.

Checkpoint terenkripsi diverifikasi sebelum pemasangan. Sertifikat dan
UID cocok. Sidik jari 147 berkas mandiri tetap sama sebelum startup.
Migrasi mempertahankan fakta pada 200 tabel sumber. Startup V81 memeriksa
201 tabel, foreign key valid dan `quick_check` menghasilkan `ok`. Enam
berkas paket ordinary tetap sama. Pemilik membuka Analitik Keuangan Usaha
di Poco F6. Layar menampilkan bahwa analitik belum tersedia dan mengarahkan
Pemilik ke aktivasi Keuangan atau opsi toko. Pemeriksaan memakai label
layar. Angka analitik diuji pada fixture terisolasi.
[Bukti APK](evidence/m5154/standalone-apk.json) ·
[Bukti pemasangan](evidence/m5154/poco-rollout.json).
