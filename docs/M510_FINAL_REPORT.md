# Penerimaan M5.10 Â· Harga adaptif dan promosi

**Status OPEN.** Kandidat 0.5.10+47, skema 66. Baseline M5.9 pada `4515842`
dengan versi 0.5.9+46 dan skema 65. Implementasi dan bukti akhir mengecualikan
metode pembayaran kustom M5.11 serta dasbor efektivitas M5.12.

## Kebijakan harga

- Harga kategori 80% atas eceran Rp10.000 bernilai Rp8.000 per unit.
  Pengecualian SKU menggantikan persentase kategori. Grosir Rp7.500 pada
  minimum 10 unit mengalahkan harga kategori tersebut atas seluruh unit
  yang belum terpakai paket.
- Minimum transaksi berasal dari harga normal efektif sebelum promo.
  Keranjang Rp100.000 dengan alternatif produk Rp85.000 dan alternatif
  transaksi Rp80.000 membayar Rp80.000. Baseline menang atas promo dengan
  nominal sama. Di antara hasil promo seri, solusi produk mendahului
  transaksi. Aturan stabil memakai ID dan versi, serta urutan pemakaian
  paket dari nol ke batas eligible.
- Beli dua gratis satu pada eceran Rp10.000 menghasilkan pembayaran
  Rp20.000. Retur contoh tiga unit mengonsumsi Rp6.667, Rp6.667, Rp6.666
  secara berurutan. Paket lintas SKU membagi nominal dengan bobot eceran
  dan sisa terbesar. Tie pembagian memakai ID SKU. Semua unit fisik keluar.
- Jadwal memakai tanggal lokal toko, termasuk tanggal akhir. Rentang jam
  memakai batas akhir eksklusif. Ekor lintas tengah malam dihitung memakai
  hari mulai dan tetap diperiksa terhadap batas tanggal.
- Pemilik mengelola konfigurasi. Kasir melihat peringatan harga setelah
  guard mendeteksi HPP terkonfirmasi di atas harga. Persetujuan terikat
  pada draf, revisi, alokasi, pembulatan dan biaya. Bagian dengan biaya
  belum diketahui tidak dihitung sebagai biaya nol. Struk tidak menampilkan HPP.

## Preset, migrasi dan cakupan

| Kemampuan | Sederhana | Berkembang | Lanjutan | Custom |
| --- | --- | --- | --- | --- |
| Eceran | Ya | Ya | Ya | Ya |
| Grosir bertingkat | â€” | Ya | Ya | Ya |
| Kategori harga dan pengecualian | â€” | â€” | Ya | Ya |
| Promo produk adaptif dan jadwal | â€” | Ya | Ya | Ya |
| Promo transaksi, hadiah dan bundel | â€” | â€” | Ya | Ya |

Upgrade memulai flag baru pada nol. Promo dan grosir manual tetap
berlaku seperti sebelum upgrade. Pada penerapan mode adaptif, promo lama
menjadi kandidat diskon produk dan harga grosir manual lama memiliki
minimum satu unit jika belum ada daftar tier. Contoh toko lama dengan
eceran Rp10.000 dan grosir Rp8.500 membayar Rp10.000 untuk satu unit pada
mode manual eceran dan Rp8.500 setelah grosir adaptif diaktifkan. UI
menjelaskan dampak tersebut sebelum penerapan. Saat menurunkan preset,
kategori, versi, tier dan fakta transaksi tetap tersimpan. Lihat
[perubahan skema](SCHEMA.md#skema-66--harga-adaptif).

Batas solver ialah 24 promo paket pada satu kelompok terkait dan 20.000
langkah kandidat per kutipan. Bila batas terlampaui, kasir menerima
pesan yang sama di setiap platform. Batasi penerapan paket pada aturan
atau kurangi jumlah keranjang. Fase penerimaan perlu mengukur distribusi
latensi terhadap katalog dan rule yang representatif. Konversi kemasan
pada penerimaan tidak menciptakan baris jual kedua. Kasir menyimpan satu
baris per SKU dengan kuantitas unit dasar. Template katalog M5.9 tetap
membawa atribut yang sudah didukung. Backup workspace penuh membawa
struktur harga adaptif.

## Matriks P01â€“P16

| ID | Bukti kandidat dan pemeriksaan tersisa |
| --- | --- |
| P01 | `AdaptivePricingEngine` mengevaluasi tanpa I/O. `PricingRead` membaca cakupan SKU, grup dan kategori yang relevan. |
| P02 | ID kategori stabil dan FK tunggal di member. Jalur pengelolaan menggunakan otorisasi Pemilik. Uji arsip, reaktivasi dan izin fisik masih diperlukan. |
| P03 | Pengecualian SKU menggantikan persentase umum. Harga kategori Rp8.000 diverifikasi pada tes mesin. |
| P04 | Tier multi-minimum dan sisa paket diuji. Uji round-trip impor/ekspor final mengikuti regresi M5.9. |
| P05 | Enam tipe tersedia di form. Fixture menguji persen, nominal, tetap, paket, minimum dan BOGO pada cakupan yang dicatat. |
| P06 | Oracle exhaustive pada 80 contoh kecil dan perbandingan harga transaksi serta produk. |
| P07 | Cache lokal hasil per kuantitas dan pemecahan kelompok paket. Uji tie dengan urutan input dibalik. |
| P08 | Uji jadwal lintas tengah malam dan perubahan batas jadwal pada checkout. |
| P09 | Saran hadiah dicocokkan dengan persediaan layak jual dan memerlukan tindakan kasir. Uji widget khusus masih diperlukan. |
| P10 | Fixture persetujuan harga di bawah modal. Uji matriks unknown, nol, split dan biaya berubah masih diperlukan. |
| P11 | Fixture retur sebagian dan lanjut yang merekonsiliasi refund, stok dan validasi arsip. |
| P12 | Draf dan lookup member dipakai dari Kasir dan Bayar. Checkout menolak identitas berbeda dari kutipan. |
| P13 | Fixture simulasi tanpa posting dan hasil nominal. Penerimaan UI margin/volume masih diperlukan. |
| P14 | Tes nilai bawaan empat preset dan upgrade legacy. Uji downgrade/reactivate lengkap masih diperlukan. |
| P15 | Snapshot baseline, aplikasi, kuantitas, kategori, waktu serta pembulatan. Retur/reversal memakai jalur historis. Ekspor analitik P15 terperinci masih memerlukan penerimaan. |
| P16 | Batas deterministik, kueri produk per batch dan indeks cakupan. Pengukuran representatif cold/warm, p95, RSS dan overlap masih diperlukan. |

## Bukti perangkat dan Web

APK integrasi skema 66 menghasilkan penjualan Rp49.004 dan alokasi retur
Rp35.670 pada ketiga perangkat. Fixture membuat Backup Aman, memulihkan
ke workspace SQLCipher dengan kunci berbeda, lalu mencocokkan snapshot
penjualan dan enam tabel harga. Pemeriksaan foreign key dan quick_check
lulus. APK awal dan UID fixture kembali terverifikasi. Pada Poco, 6
sidik jari paket operasional dan 117 sidik jari paket mandiri juga cocok
selama uji fixture.

| Perangkat | Kutipan hangat, p95 dari 20 | Lease maksimum dari 21 bacaan | Berkas fixture awal cocok |
| --- | ---: | ---: | ---: |
| Poco F6 | 332,371 ms | 301,286 ms | 1.933 |
| Realme C11 | 316,715 ms | 284,301 ms | 148 |
| DV8910 | 66,876 ms | 64,618 ms | 1.692 |

Ukur dari jalur baca draf yang sama pada fixture dua SKU, satu aturan
paket aktif dan satu kategori pelanggan. Satu bacaan pemanasan tidak masuk
p95. Lease maksimum mencakup bacaan pemanasan. Angka ini tidak mencakup
scan fisik, render, RSS, katalog 10â€“50 ribu SKU atau beban catat impor
secara serentak. Fixture APK SHA-256
`c2ca286e92d466d5f4a553a776fce764c316642e08be699e07ffd3ba6c2bf6dc`.
Perubahan sesudahnya pada simulasi waktu awal dan pengecekan hapus
permanen diuji pada jalur host terkait. Uji perangkat ini mencakup jalur
harga, pembayaran, retur dan cadangan sintetis.

Build Web dan dry run Wasm lulus. Smoke Chromium memakai origin sementara
dan memeriksa setup, impor CSV, ekspor XLSX, checkout SKU persis dan
unduhan struk teks/PDF. Smoke tambahan pada mode Berkembang membuat promo
20%, menjalankan simulasi, membayar Rp10.000 dari Rp12.500, dan memeriksa
unduhan struk teks dan PDF. Otomasi menyesuaikan locator tab Promo dan hasil
pemilih setelah percobaan awal melewati batas waktu locator Chromium.

Flutter analyzer bersih. Pemeriksaan host terbaru mencatat 16 lulus
mencakup harga, migrasi V65, checkout lintas preset, purge, pengaturan dan
integrasi retur. Regresi historis migrasi V64→V65 lulus terpisah dengan
versi target eksplisit. Putaran awal mendeteksi konfirmasi berlebih pada
draf eceran yang tidak berubah saat preset diterapkan dan direktori
sementara fixture host yang belum dibuat. Keduanya lulus pada uji ulang.

## Gerbang perangkat dan distribusi

Fixture native hanya memakai paket integrasi dengan APK terverifikasi.
Runner meninjau signer dan UID, membandingkan hash, lalu memulihkan fixture
awal. Bukti build dan run tersedia pada `build/m510/`. Backup Aman sintetis terverifikasi. UI Android dan tolok ukur katalog
representatif tetap menjadi gerbang terpisah. Bukti M5.8, M5.7.3 dan M5.9 tetap menjadi acuan batas
kinerja dan cakupan regresi historis.

### Rollout mandiri Poco F6

Versi +47 terpasang in-place pada `com.example.kasir_app.skybee`.
UID dan sertifikat cocok. Sebanyak 105 sidik jari berkas data cocok
sebelum startup. Kasir tampil. Audit migrasi V65→V66 mencocokkan 133
tabel yang sudah ada dan mencatat foreign key valid serta quick_check
`ok`. APK berisi ARM64, ARM32 dan x86-64 serta lulus pemeriksaan ELF
dan alignment ZIP 16 KiB. SHA-256 APK
`6fa7d404185932abf1b0ee2c839649057aa743daab5a446341dc92b1a39a4106`.
Bukti lokal `build/m510/skybee-rollout-apk.json` dan
`build/m510/poco-rollout-47.json`.

- [Cakupan dan ambang M5.8](M58_FINAL_ACCEPTANCE.md)
- [HPP dan cakupan biaya M5.7.3](M573.md)
- [Katalog, struk dan fairness M5.9](M59_FINAL_REPORT.md)
