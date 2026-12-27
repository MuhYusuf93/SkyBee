# M5.16.4 · Regresi dan kesiapan rilis internal · OPEN

Baseline `8205e64`, aplikasi `0.5.16+78 / V84` dari `03ff3d1`. Commit
`8205e64` dari Pemilik disinkronkan dengan fast-forward. Batas rilis
tetap internal. Paket mandiri +78 saat ini menjadi pembanding.

| Tahap | Risiko | Cakupan dan bukti awal | Gerbang aktif |
| --- | --- | --- | --- |
| A | P0 · Uang, stok dan idempotensi | Oracle M5.16.1/2, suite kebijakan dan snapshot | Oracle menyeluruh, variasi deterministik, ledger, laporan, restore dan checkout sesudahnya |
| B | P1 · Lease ekspor CSV panjang | M5.16.3 mengukur ekspor dan overlap agregasi | Ukur checkout dan backup ketika ekspor CSV sedang berjalan, batal dan validasi snapshot |
| C | P0 · Backup dan pemulihan | Mode Aman/Sederhana serta snooze 21.00–00.00 diterima pada V84 | Ulangi jalur risiko yang terdampak pada fixture, termasuk deadline, kegagalan dan generasi |
| D | P0/P1 · Otorisasi dan rilis | PIN, role, gate, LAN dan pengecekan rilis terdahulu | Uji denial dan rekonsiliasi audit privasi tanpa mencatat isi rahasia |
| E | P1 · Perangkat dan LAN | DV8910, Realme C11 dan Poco F6 memakai paket integrasi | Regresi otomatis tiga perangkat dan LAN terarah |
| F1 | P1 · Dokumen preset | Layar lama membandingkan 19 baris dan bisa membuka situs | PDF lokal ID/EN dari dua entrypoint, diverifikasi dari default profil |
| F2 | P1 · Aksesibilitas | Fokus dan skala teks sebelumnya teruji | TalkBack pada fixture Poco F6 dengan bantuan pengaturan oleh Pemilik |
| F3 | P1 · Cetak barcode gap | Printer struk pernah diuji. Dukungan TSPL gap model yang tersedia perlu bukti. | BLOCKED · Pemilik menunda karena printer belum siap. Uji 1 lalu 3 label Code128 dan uji pindai tetap wajib. |
| G | P0/P1 · Instalasi, migrasi dan paket | V84 dan artefak +78 terverifikasi | Hasil kandidat, tiga ABI, alignment, penandatanganan dan satu pemasangan sesudah penutupan |
| H | Bukti dan penutupan | Matriks dan bukti historis dipertahankan | Rekonsiliasi dokumen, commit dan verifikasi GitHub |

Pemilik menunda soak mandiri 2 jam dan M5.5 satu sif 8 jam. Keduanya
`DEFERRED_BY_OWNER` dan bukan gerbang penutupan. Bukti sif M5.5 tetap
belum terverifikasi. Uji manual fitur dibatasi ke Poco F6. M5.17, M5.18
dan M6 belum dimulai.

Pemilik meminta M5.16.4 tetap **OPEN** sampai uji fisik label gap dapat
dijalankan. Pemilik akan memberi kabar saat printer siap. Tidak ada job
cetak fisik dikirim dan tidak ada keputusan pengecualian yang diberikan.

## A · Oracle toko sintetis

`m5164_store_oracle.dart` menjalankan penerimaan 10 × Rp6.000 atas utang
pemasok, penjualan 4 × Rp10.000 dengan pembayaran Rp15.000 tunai dan
Rp5.000 transfer, sisa kasbon Rp20.000, pelunasan Rp8.000, retur layak
jual satu unit dan pengeluaran satu unit rusak. Hasil yang diperiksa
mencakup omzet Rp30.000, HPP Rp18.000, laba kotor Rp12.000, rugi stok
Rp6.000, hasil usaha Rp6.000, kasbon Rp2.000, utang pemasok Rp60.000,
enam unit senilai Rp36.000, tunai Rp23.000 dan transfer Rp5.000.
Fixture juga memeriksa retry checkout, pelunasan, retur dan pengeluaran,
jurnal seimbang, integritas dan FK, laporan operasional serta nilai CSV
laporan bisnis. PDF bisnis diperiksa sebagai keluaran dokumen pada
snapshot laporan yang sama. Windows dan Chromium lulus skenario eksak.

## B · Lease CSV histori

Pada baseline +78, checkout yang diajukan setelah halaman CSV pertama
memerlukan 63,00 detik pada Poco F6 dan 58,58 detik pada Realme C11.
Antrean proses masing-masing 61,99 dan 57,63 detik. Percobaan DV8910
terputus sebelum marker akhir. Kandidat awal +79 melepas lease sumber
sesudah mengekspor salinan SQLCipher. Checkout pada fase penyusunan
berlangsung dalam 0,47 detik di DV8910 dan 1,15 detik di Poco F6.
Akumulasi lease laporan masih 8,33 dan 4,81 detik. Angka tersebut
mencakup penyalinan snapshot dan pemeriksaan otorisasi singkat. Uji ini
belum mengukur checkout yang diajukan saat penyalinan snapshot dimulai.
Koneksi USB Realme C11 terputus pada tahap kandidat. Satu sampel di
setiap perangkat tidak menetapkan p95. Ambang tetap mengikuti dokumen
M5.16.3. [Sampel teredaksi](evidence/m5164/csv-checkout-overlap.json).

## F1 · PDF preset

`store_mode_pdf_catalog.dart` membaca ARB, `StoreProfileValues.defaults`,
nilai pembanding historis, dan default dari modul Keuangan/Laporan/
Analitik/Investor. Keputusan independen diberi status tersendiri.
`generate_store_mode_pdf.py` membangun dua PDF deterministik, masing-masing
58 baris, empat mode dan lima halaman, beserta salinan tertanam untuk Web.
`--check` memverifikasi kesegaran keduanya. Teks setiap halaman berhasil
diekstrak dan 10 halaman diperiksa visual dengan Poppler. Sumber website
historis tetap tersedia untuk pemeliharaan repo.

Android memakai URI `content://` sementara dengan izin baca terbatas.
Tanpa penampil, pengguna dapat memilih simpan lokal. Web memakai bytes
tertanam sehingga permintaan download pertama dari aplikasi yang sudah
dimuat tidak membutuhkan jaringan. Pada Windows, tindakan memakai asosiasi
PDF sistem. Repo menyediakan uji Windows host dan belum memiliki runner
aplikasi Windows.
