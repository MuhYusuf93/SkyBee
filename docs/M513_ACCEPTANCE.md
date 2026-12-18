# M5.13 · Metode pembayaran, MDR dan biaya admin

Status **CLOSED**, 18 Desember 2026. Basis M5.12 `40b4729`, versi
0.5.12+53 dan skema 69. M5.13 memakai versi **0.5.13+54 dan skema 70**.
Pembaruan aplikasi mandiri `.skybee` berhasil dipasang in-place pada
Poco F6 setelah penutupan. Startup dan migrasi V69→V70 lulus. UID,
sertifikat, paket, SHA APK, 124 sidik jari berkas sebelum startup dan
seluruh fakta lama pada 149 tabel telah dicocokkan.
[Bukti pembaruan](evidence/m513/poco-rollout.json).

## Penggunaan

- Pemilik membuka **Pengelolaan → Pengaturan toko → Kasir & Pembayaran
  → Metode pembayaran**. Aktifkan kapabilitas metode custom dan estimasi
  biaya secara terpisah. Keduanya tersedia secara bawaan pada Berkembang,
  Lanjutan dan Custom. Dalam Sederhana, Pemilik dapat mengaktifkannya
  dari menu ini. Pilihan eksplisit tersimpan saat mode diubah.
- Tambahkan nama, jenis, ikon, urutan, tujuan penerimaan opsional serta
  catatan internal. Perubahan status ke Nonaktif mengarsipkan metode
  dari pilihan baru. Untuk mengganti jenis instrumen, buat metode baru
  dan nonaktifkan metode lama. Riwayat memakai nama saat kejadian.
- Buka detail **QRIS → Gambar QRIS** untuk gambar toko warisan. Setiap metode
  QRIS custom memiliki gambar sendiri dan dapat menggunakan konfirmasi manual
  tanpa gambar. Tombol **Pintasan kasir → QRIS** mengendalikan semua metode QRIS
  pada penjualan baru. Draf QRIS bawaan yang telah menyimpan nominal dapat
  diteruskan dengan nominal yang sama setelah diperiksa ulang. Pelunasan dan
  retur memakai pilihan masing-masing.
- Edit **Biaya transaksi (MDR)** di detail metode nontunai. Aturan
  yang belum dikonfigurasi berarti belum diketahui. Tarif tetap nol
  yang diberikan secara eksplisit disimpan sebagai diketahui bernilai nol.
  Tarif lain disimpan sebagai estimasi. Rentang memakai batas atas inklusif,
  dan persentase dikenakan atas seluruh nominal pembayaran pada rentang
  terpilih. Aplikasi membulatkan sekali ke unit minor, setengah dibulatkan
  naik. Nominal yang menghasilkan biaya melebihi pembayaran ditolak.
- **Kasir & Pembayaran → Biaya admin** merupakan pengaturan Pemilik tersendiri.
  Default Nonaktif untuk semua mode, toko baru dan upgrade dari skema 69.
  Pilih nominal tetap atau persentase, minimum, batas maksimum opsional dan
  cakupan produk/kategori, atau semua penjualan yang menyediakan layanan
  terkait. Beritahukan biaya kepada pelanggan sebelum konfirmasi. Ketika
  perhitungan menghasilkan biaya, keranjang, Bayar dan struk menampilkan
  satu baris dengan label biaya. Kasir tidak mengatur tarif atau membuat
  biaya tambahan dari layar pembayaran.
- **Bayar → Metode pembayaran** tetap berupa dropdown. Pilih instrumen
  secara langsung atau pilih **Campuran** untuk tunai dan hingga delapan
  kejadian pembayaran nontunai. Kasir memeriksa dana dan nominal tiap pembayaran
  sebelum menyatakan konfirmasi. Pada **Bayar kasbon**, pilih instrumen
  nontunai dalam deklarasi pembayaran. Foto QRIS hanya menampilkan kode
  untuk dipindai. Konfirmasi kasir merupakan bukti penerimaan manual.
- Retur membuat kewajiban pengembalian sesudah memperhitungkan saldo
  kasbon. Layar catat pengembalian memakai metode tunai atau nontunai
  yang benar-benar dipakai. Untuk pengembalian nontunai yang dapat
  dibebankan ke satu pembayaran awal, pilih kejadian instrumen asal
  termasuk yang sudah diarsipkan. Riwayat biaya penyedia dipertahankan
  saat koreksi atau retur.

### Tarif QRIS

Templat **BI · Usaha Mikro (UMI)** memakai 0% sampai Rp500.000 dan 0,3%
di atasnya. **BI · UKE/UME/UBE** memakai 0% sampai Rp100.000 dan 0,7%
di atasnya. Keduanya versi 2026-10-01 untuk IDR. Pemilik memilih templat
berdasarkan klasifikasi penyedia. Pengaturan umum bisa mengisi aturan lain.
MDR ditanggung merchant. Gunakan biaya admin untuk layanan yang berlaku
dan ungkapkan tarif sesuai ketentuan yang berlaku.
[Sumber tabel tarif Bank Indonesia](https://www.bi.go.id/id/publikasi/ruang-media/cerita-bi/Pages/mdr-qris.aspx?gad%252525252525255Fsource=1) ·
[Siaran pers BI 28/159/DKom](https://www.bi.go.id/id/publikasi/ruang-media/news-release/Pages/sp_2815926.aspx) ·
[Permendag 35/M-DAG/PER/7/2013](https://peraturan.bpk.go.id/Download/267417/Permendag%20No.%2035%20Tahun%202013.pdf).

## Kontrak nominal dan sumber

1. Harga, satuan, diskon dan promosi membentuk dasar barang/jasa yang
   memenuhi syarat. Penukaran poin tetap dialokasikan ke barang yang
   memenuhi kebijakan loyalitas. Biaya admin persentase/minimum dihitung
   dari porsi setelah promosi dan sebelum penukaran poin. Label, cakupan,
   kategori/produk terpilih, basis, revisi dan hasil disimpan bersama penjualan.
2. Total resmi terdiri dari nilai barang setelah penukaran poin, ditambah
   biaya admin, dikurangi pembulatan tunai. Pembulatan dialokasikan dengan
   selisih kumulatif ke baris barang dan sisa ke komponen admin. Alokasi
   tunai bersih plus nontunai dan saldo kasbon cocok dengan total akhir.
3. `payments.id` dan `payment_allocations` tetap menjadi sumber koleksi
   resmi. `payment_events(payment_id, ordinal)` membedakan penerimaan
   instrumen dalam satu koleksi. Baris metode memuat ID, jenis, label,
   revisi, nominal, aturan dan status biaya. Mata uang dan waktu berasal
   dari pembayaran induk. Pada pelunasan, satu kejadian dapat mendanai
   beberapa alokasi dan biaya tetap dihitung sekali.
4. Kasbon dan loyalitas memakai status lunas dari penjualan resmi. Dasar
   poin dan tier memakai nilai barang bersih. Biaya admin tidak memenuhi
   dasar promosi, penukaran, atau perolehan poin. Pelunasan mengurangi
   piutang dan dapat melepaskan poin yang sudah tertunda.
5. Biaya persentase yang dikembalikan memakai porsi kumulatif dasar yang
   diretur, setelah membagi pembulatan. Biaya tetap dikembalikan ketika
   seluruh cakupan yang menghasilkan biaya dikembalikan. Selisih akhir
   mengikuti nilai yang benar-benar ditagihkan. Pembatalan satu penjualan
   membalik nilai admin bersama transaksi. Reversal pembayaran memakai
   referensi pembayaran asli. Pengembalian fisik dan pembayaran kembali
   memiliki dokumen terpisah. `payment_refund_sources` menautkan kejadian
   asal ketika dipilih. Kejadian biaya asli dipertahankan.
6. Penjualan barang dan HPP menggunakan fakta barang. Laporan menampilkan
   nilai admin, pengurangan admin, penerimaan kotor, estimasi biaya/neto
   penerimaan, cakupan biaya belum diketahui dan koreksi. Laba setelah
   estimasi biaya mengurangi estimasi MDR dari laba kotor barang dan
   disajikan bila HPP dan cakupan biaya lengkap. Angka
   penerimaan neto merupakan estimasi dana masuk sebelum pengembalian
   dan koreksi yang ditampilkan terpisah.
7. Penjualan lama mempertahankan fakta transaksi. Migrasi membuat identitas
   metode deterministik untuk QRIS/Transfer yang sudah dikenal dan tunai
   yang didukung bukti laci atau tender. Penerimaan yang tidak teridentifikasi
   tetap tidak diketahui. Gambar QRIS bawaan tetap pada tabel asli.
   Pemulihan memeriksa hubungan tender, pembayaran, biaya, retur serta aset.
8. Tahap komposisi tagihan dapat menerima komponen pajak pada M5.14 dengan
   fakta harga/promo/penukaran, biaya admin dan pembulatan terpisah.
   M5.15 dapat membaca kejadian, identitas, arah, status dan referensi
   koreksi yang sama. Tujuan penerimaan hanya label internal. Estimasi
   MDR tidak menyatakan settlement penyedia. Pencarian pengaturan
   M5.13.1, pajak M5.14 dan buku keuangan M5.15 dijadwalkan terpisah.

## Verifikasi kandidat

| Pemeriksaan | Hasil |
| --- | --- |
| Regresi Windows | 40 suite, 232 lulus dan satu gagal pada putaran awal. D-07 kemudian lulus setelah penyesuaian jalur QRIS dan perbaikan muat ulang daftar setelah editor ditutup. |
| Audit upgrade mandiri | 19 tes lulus, termasuk snapshot V69→V70, bukti terputus dan startup ulang. |
| Host M5.13 | Enam tes domain dan widget ID/EN lulus. Ekspor CSV/XLSX, HPP/laba, admin persentase pada retur bertahap serta basis loyalitas lulus. Upgrade V69, rollback, retry, MDR Rp1.806 pada Rp602.000, estimasi penerimaan Rp600.194, biaya Rp10 sekali untuk dua alokasi pelunasan dan retur biaya tetap Rp2.000 terbukti. |
| SQLCipher dan Backup Aman | Lulus Poco F6, Realme C11 dan DV8910. Restore arsip V69 ke V70 serta arsip V70 dengan biaya aktif lulus. UID dan sidik jari fixture lama cocok. Pada Poco, 124 berkas `.skybee` dan 6 berkas operasional cocok. Paket reguler dan mandiri tidak ditemukan pada DV8910 serta Realme saat run, sehingga keduanya memberi bukti isolasi fixture. |
| Backup Sederhana | Lulus Poco F6 dan DV8910 dengan skema 70. Bukti data fixture lama serta UID cocok. |
| Web | Startup build standar lulus. Chrome dengan origin dan profil fixture terisolasi menjalankan penjualan, mencadangkan workspace, memulihkan dan membaca kembali nominal sesudah reload. Metode aktif dan metode diarsipkan serta konfigurasi admin nonaktif diuji pada run terpisah. |
| APK | Build operasional dan mandiri versi 0.5.13+54 lulus identitas, sertifikat, ABI ARM32/ARM64/x86_64 dan alignment 16 KiB. |
| Dokumentasi dan lokalisasi | Inventaris UI 153 berkas dan 755 titik permukaan cocok. Audit metadata global sudah gagal pada basis 40b4729 karena 408 kunci lama tanpa deskripsi pada tiap katalog. Ke-58 tambahan M5.13 mempunyai pasangan ID/EN dan deskripsi. |

Bukti perangkat dan Web berada di [evidence/m513](evidence/m513/).
Pengujian perangkat memeriksa pencatatan manual melalui fixture. Cetak fisik
dan komunikasi dengan akun Drive nyata tidak diukur pada kandidat ini.

Pengujian awal menemukan penolakan trigger tender V70 untuk checkout custom.
Trigger kini memeriksa jumlah kejadian pembayaran. Retest host dan native
mencatat transaksi checkout custom dengan nominal yang diharapkan.

### Realme C11 · mode profile ARM32

Satu database fixture dengan 10.002 SKU dan 120 penjualan awal diukur pada
V69, lalu dimigrasikan in-place sebelum dua pengukuran V70. Setiap mode
mengambil satu sampel awal dan 16 sampel hangat. Pengukuran mencatat
durasi operasi sampai hasil, antrean dan waktu lease. Fitur loyalitas tetap
dalam keadaan yang sama. Split aktif memakai tunai, dua instrumen nontunai,
tarif campuran dan biaya admin Rp2.000.

| Mode | Scan→keranjang p95 | Kutipan p95 | Submit p95 | Lease submit p95 |
| --- | ---: | ---: | ---: | ---: |
| V69 | 483,401 ms | 83,951 ms | 850,994 ms | 817,610 ms |
| V70 dengan biaya nonaktif | 483,430 ms | 83,784 ms | 866,537 ms | 832,363 ms |
| V70 dengan Campuran dan biaya aktif | 483,525 ms | 84,022 ms | 916,502 ms | 882,964 ms |

Scan dan submit memenuhi ambang operasional 1.000/1.200 ms pada beban ini.
Benchmark M5.13 mengukur scan persis, kutipan dan submit. Ambang Quick/Deep
Search tetap mengikuti hasil penerimaan M5.11. Data pengukuran rinci ada
di [profil Realme](evidence/m513/realme-profile.json).

### Perintah utama

- `flutter analyze --no-pub`, `flutter gen-l10n` dan `dart format` pada file Dart yang berubah.
- `flutter test --no-pub --machine --concurrency=3` dengan daftar suite terdampak di `build/m513-host/suites.txt`.
- `tools/test_android.ps1 -PrepareOnly -DeviceId <serial> -AndroidSdkRoot <SDK> -TestFiles integration_test/m513_payment_test.dart` dengan `KASIR_FIXTURE_BACKGROUND_PAUSED=true`.
  Untuk Realme gunakan `-BuildMode profile -TargetPlatform android-arm`
  dan `KASIR_M513_PERF=true`. Runner ADB `tools/run_m510_android.py` memasang
  fixture secara in-place dengan `--retain-candidate` dan memverifikasi
  identitas, SHA, UID, tanda tangan dan data paket.
- `flutter build web --no-web-resources-cdn --no-wasm-dry-run` dengan
  folder keluaran khusus. Perangkat, browser dan paket menggunakan ruang
  fixture untuk pengujian yang mengubah data.

## Koreksi pascapenutupan M5.13

Koreksi memakai **0.5.13+55 / skema 71**. Bukti penutupan versi +54
dan pengujian V69→V70 di atas tetap menjadi riwayat M5.13.

- Kasir memilih **Metode pengembalian aktual** dan **Sumber pembayaran
  asal** secara terpisah. Transfer Mandiri bisa tercatat sebagai payout
  dengan Transfer BCA sebagai asalnya. Metode arsip mengikuti snapshot
  pembayaran yang sah dan kapasitas pengembalian historis. Payout
  eksternal generik dicatat dengan instrumen belum diketahui.
- Di **Laporan → Riwayat pembayaran → pilih pengembalian**, Pemilik bisa
  mencatat atau mengoreksi biaya penyedia dengan PIN baru dan alasan.
  Riwayat audit menyimpan biaya belum diketahui, nol terkonfirmasi,
  dan nominal terkonfirmasi. Laporan periode memakai tanggal payout
  dengan observasi terakhir, serta menampilkan jumlah refund tanpa
  biaya terkonfirmasi. Biaya tersebut tidak memotong uang pelanggan.
- **Laba kotor barang setelah estimasi biaya transaksi** memakai rumus
  yang sama, yaitu laba kotor barang dikurangi estimasi MDR masuk.
  Untuk penjualan barang Rp1.000.000, HPP Rp900.000 dan MDR Rp3.000,
  hasilnya Rp97.000. Biaya admin Rp2.000 dan biaya penyedia refund
  disajikan terpisah. Cakupan HPP dan MDR yang belum diketahui tetap
  ditandai. Ekspor XLSX memakai label yang sama, dan CSV mempertahankan
  kunci metrik stabil serta membawa metrik biaya refund tersendiri.


### Bukti koreksi

| Pemeriksaan | Hasil |
| --- | --- |
| Host pembayaran, retur dan laporan | 18 tes lulus, termasuk pilihan dan retry refund, penjagaan kasbon/loyalitas/HPP, widget retur ID/EN pada 320 px dan skala teks 2×, label laba ID/EN, metrik Rp97.000, serta isi CSV dan XLSX. |
| Startup dan audit upgrade | 19 tes lulus untuk preflight aditif, pemulihan bukti, penjagaan worker dan seed mandiri. |
| Poco F6, Realme C11 dan DV8910 | Fixture SQLCipher terisolasi lulus migrasi V70→V71, delapan refund, koreksi biaya dari nol ke Rp2.500, tujuh biaya belum diketahui, dan round-trip Backup Aman. UID, berkas fixture lama serta baseline aplikasi yang terdeteksi cocok. [Poco](evidence/m513-fix/poco-fixture.json) · [Realme](evidence/m513-fix/realme-fixture.json) · [DV8910](evidence/m513-fix/dv-fixture.json). |
| Identitas APK | APK operasional dan mandiri +55 lulus identitas, sertifikat, ABI dan alignment 16 KiB. APK operasional diperiksa sebagai artefak. [Identitas APK](evidence/m513-fix/apk-identity.json). |
| Poco F6 mandiri | Pemasangan in-place +54→+55 dan startup lulus. Paket, sertifikat, SHA APK, UID dan 125 sidik jari pra-startup cocok. Audit V70→V71 mencocokkan fakta lama pada 158 tabel serta lulus foreign key dan `quick_check`. Baseline paket operasional tetap cocok. [Bukti pemasangan](evidence/m513-fix/poco-rollout.json). |
| Chrome | Build Web +55 dimuat dalam profil terisolasi tanpa kegagalan aset atau exception startup. Fixture arsip workspace V71 memulihkan metode arsip, snapshot MDR Rp1.806 dan biaya admin Rp2.000. [Bukti startup](evidence/m513-fix/web-startup.json) · [Bukti restore](evidence/m513-fix/web-restore.json). |
| Lokalisasi dan inventaris UI | 15 pesan baru atau berubah diperiksa pada kedua bahasa. Audit metadata global masih menemukan 408 deskripsi lama yang belum diisi pada tiap katalog dan tiga referensi statis lama. Inventaris UI cocok pada 154 berkas dan 759 titik permukaan. |


DV8910 (hardware) / AX810 (reported model) / DV8947-KIX (reported device)
menggunakan Android 11 dan ADB Ethernet `192.168.0.102:5555`. Pengambilan
salinan APK fixture lama pertama melewati batas waktu. Percobaan ulang
menggunakan salinan lokal dengan SHA dan sertifikat yang dicocokkan
terhadap paket terpasang. Fixture berjalan dan lulus.
