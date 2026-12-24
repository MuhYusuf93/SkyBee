# Penyempurnaan terarah M5.15.5 · CLOSED

Penyempurnaan ini berangkat dari `0d4cd6c` pada `main`. Penerimaan
awal dan pemasangan versi `0.5.15+71 / V82` tetap tercatat di laporan
[M5.15.5](M5155_ACCEPTANCE.md). Rilis penyempurnaan pada 24 Desember 2026 adalah
`0.5.15+72 / V82`.

| Bagian | Perilaku dan bukti |
| --- | --- |
| 9.1 · Hak historis | Pemilik memilih versi kesepakatan, mencocokkan periode dan profil, lalu mengonfirmasi hak dan alasan dengan autentikasi segar. Periode yang menyentuh hari lokal arsip atau hilangnya kelayakan tidak lolos jalur historis. Profil yang diaktifkan kembali memerlukan versi yang mendukung periode baru. Dialog perubahan profil menyatakan kewajiban belum lunas dan kesepakatan yang masih berlaku jika ditemukan. |
| 9.2 · Restore | Validator membandingkan header penetapan, ID dan setiap nominal satuan minor dengan perintah yang dikonfirmasi. Swap Rp2 juta/Rp1 juta, penggantian ID dan entri ganda ditolak. Fixture arsip mempertahankan skema, trigger dan foreign key. |
| 9.3 · Cakupan laporan | Status peserta saat ini menyaring rincian. Total dan grafik usaha mencakup seluruh peserta pada cutoff. Laporan individual mencakup peserta yang dipilih. UI, PDF dan CSV memberi label cakupan. Fixture Windows memuat 43 rincian arsip dalam dua halaman. |
| 9.4 · Laci dan peran | Kontribusi dan pengembalian aktual memakai posting kanonis. Saat pelacakan aktif, setiap mutasi menautkan satu event laci sesuai arah dan sesi, termasuk setelah retry. Saat nonaktif, mutasi tetap tercatat pada akun tanpa event fisik. Kasir berizin mencatat pendapatan biasa dan ditolak oleh layanan Investor, demikian pula Gudang dan sesi terkunci. |

Versi historis memberi A hak 25% dari Rp3 juta (Rp750.000). A tetap
diarsipkan. Pembayaran Rp250.000 menyisakan Rp500.000, lalu pembayaran
akhir melunasi bagian A. Penetapan mempertahankan saldo dana, penjualan,
HPP dan hasil usaha. Fixture terpisah menambah penetapan manual Rp3 juta
sehingga total cutoff usaha menjadi Rp6 juta. Filter arsip masih
menampilkan Rp6 juta di bagian total. Bagian rincian hanya memuat A.

## Gerbang penyelesaian

| Lingkungan | Keadaan |
| --- | --- |
| Windows dan analisis statis | **LULUS** enam uji, termasuk empat uji penyempurnaan dan dua regresi Investor. Analisis statis bersih. [Bukti](evidence/m5155-refinement/host.json). |
| Chromium terisolasi | **LULUS** penetapan historis, restore arsip sah, penolakan alokasi dengan jumlah tetap sebelum promosi dan ekspor terfilter. [Bukti](evidence/m5155-refinement/chromium.json). |
| DV8910 / AX810 / DV8947-KIX | **LULUS** hak historis, pemulihan sah/ditolak, laci ON/OFF, penolakan peran, filter UI dan PDF/CSV. Peninjauan dan penetapan historis 6.148 ms. [Bukti](evidence/m5155-refinement/dv8910.json). |
| Realme C11 | **LULUS** hak historis, pemulihan sah/ditolak, laci ON/OFF, penolakan peran, filter UI dan PDF/CSV. Peninjauan dan penetapan historis 7.294 ms. [Bukti](evidence/m5155-refinement/realme-c11.json). |
| Poco F6 | **LULUS** hak historis, pemulihan sah/ditolak, laci ON/OFF, penolakan peran, filter UI dan PDF/CSV. Peninjauan dan penetapan historis 2.030 ms. [Bukti](evidence/m5155-refinement/poco-f6.json). |
| Mandiri Poco F6 | **LULUS** pemasangan satu kali sesudah penutupan, dari +71/V82 ke +72/V82. Checkpoint terenkripsi, sertifikat, UID, berkas, integritas V82 dan navigasi diperiksa. [Bukti APK](evidence/m5155-refinement/standalone-apk.json) · [Bukti pemasangan](evidence/m5155-refinement/poco-rollout.json). |

Pada APK terpasang, Pemilik membuka Investor & Kemitraan melalui
Pencarian Cepat. Layar menampilkan prasyarat aktivasi Keuangan dan opsi
toko sesuai keadaan saat pemeriksaan. Pemeriksaan bersifat baca saja.

## Riwayat verifikasi

Baseline `0d4cd6c` menolak peninjauan peserta yang baru diarsipkan
dan menerima perubahan alokasi manual yang mempertahankan total.
Checkpoint pertama `e0feb12` merekam reproduksi dan perbaikan awal.
Setelah hak historis diperketat, kandidat `a69d21a` menemukan perbedaan
adapter native dalam mengikat argumen kosong pada query alokasi manual.
Koreksi `e4a68d2` memakai ID kosong sebagai nilai yang tidak akan cocok
dengan ID kesepakatan yang sah. Bukti sebelum koreksi disimpan terpisah
dari hasil kandidat final. Fixture `06b22c5` membuka sesi uji sesudah
provider lama dilepas agar pemeriksaan UI menggunakan peran yang benar.
Fixture `1e0f37b` menggulir pilihan status hingga dapat menerima input pada
viewport DV8910. Sumber aplikasi untuk kedua fixture sama dengan `e4a68d2`.

Lingkup yang terdampak meliputi Investor, laporan keuangan yang
dipakai dalam penetapan, posting laci dan jalur validasi arsip. Bukti
penerimaan lama dipakai untuk alur yang tidak terdampak, termasuk
perangkat printer, stok, foto produk dan pemilih tujuan dokumen.
Kandidat diperiksa dengan ekspor asli di paket integrasi. Pengujian
Chromium memakai origin lokal dan workspace sintetis sendiri.
