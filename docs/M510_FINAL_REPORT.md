# Penerimaan M5.10 · Harga adaptif dan promosi

**Status OPEN.** Kandidat 0.5.10+49, skema 66. Baseline M5.9 pada `4515842`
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
| Grosir bertingkat | — | Ya | Ya | Ya |
| Kategori harga dan pengecualian | — | — | Ya | Ya |
| Promo produk adaptif dan jadwal | — | Ya | Ya | Ya |
| Promo transaksi, hadiah dan bundel | — | — | Ya | Ya |

Upgrade memulai flag baru pada nol. Penerapan preset versi 3 mengendalikan
promo lama menurut toggle induk. Promo dan grosir manual tetap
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

## Matriks P01–P16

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
scan fisik, render, RSS, katalog 10–50 ribu SKU atau beban catat impor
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

Flutter analyzer +47 bersih. Pemeriksaan host +47 mencatat 16 lulus
mencakup harga, migrasi V65, checkout lintas preset, purge, pengaturan dan
integrasi retur. Regresi historis migrasi V64→V65 lulus terpisah dengan
versi target eksplisit. Putaran awal mendeteksi konfirmasi berlebih pada
draf eceran yang tidak berubah saat preset diterapkan dan direktori
sementara fixture host yang belum dibuat. Keduanya lulus pada uji ulang. Regresi lebih luas menemukan kontrak
baca draf saat Kasir terkunci dan pembelian kasbon oleh member umum.
Kandidat +48 mengoreksi kedua jalur sambil mempertahankan keharusan
mengonfirmasi ulang kategori yang dapat mengubah harga. +49
menonaktifkan penerapan promo lama setelah preset yang menonaktifkan promo
diterapkan eksplisit. Uji migrasi schema 65, downgrade dan reaktivasi lulus.
Widget editor aturan lulus pada 320 px dan skala 2× dalam Bahasa Indonesia
terang dan Inggris gelap. Build dan smoke harga Web +48 lulus. Regresi
Windows pada kandidat awal mencatat 1.178 lulus, 11 dilewati, 12 error dan
1 failure. Regresi Windows +49 mencapai terminal dengan 1.193 lulus, 11 dilewati
dan satu timeout 30 detik pada skenario M53 pergantian peran/PIN antarmesin.
Skenario yang sama lulus saat dijalankan terarah pada +49. Kontrol M5.9
lulus dua skenario terkait. Bukti membedakan hasil run terintegrasi dari
retest, tanpa mengurangi batas waktu atau assertion. Flutter analyzer
dan pemeriksaan Dart fixture tambahan bersih. M5.10 tetap OPEN karena
regresi terintegrasi belum bersih dan sampel overlap Realme melampaui
pembanding saat lookup dan checkout dihitung sebagai satu rangkaian.
[Ringkasan host](evidence/m510/acceptance.json).

## Gerbang perangkat dan distribusi

Fixture native hanya memakai paket integrasi dengan APK terverifikasi.
Runner meninjau signer dan UID, membandingkan hash, lalu memulihkan fixture
awal. Bukti build dan run tersedia pada `build/m510/`. Backup Aman dan Sederhana sintetis terverifikasi. Realme C11 +49 profile
ARM32 lulus penambahan SKU persis melalui kolom pencarian (436,367 ms,
satu sampel), lalu mencapai 22 unit dengan total Rp165.000. Dua batas
grosir terlewati. P95 aksi penambahan sampai harga tampil 265,539 ms
dari 20 sampel. Pengukuran memakai masukan dan sentuhan Flutter sintetis.
APK fixture sebelumnya dipulihkan, UID dan 176 sidik jari cocok. Percobaan
awal salah menyiapkan input uji dan pembacaan tipe widget. Retest memakai
`EditableText`, observer rute dan fokus yang diperiksa, dengan assertion
harga dan kuantitas yang sama. [Bukti UI](evidence/m510/acceptance.json). Bukti M5.8, M5.7.3 dan M5.9 tetap menjadi acuan batas
kinerja dan cakupan regresi historis.

### Pemeriksaan kompatibilitas +49

31 uji host lulus untuk keputusan harga, draf, member umum, kasbon,
penguncian Kasir dan penerapan preset. Tes BOGO dengan pembayaran tunai +
QRIS menolak konfirmasi lama tanpa mengurangi stok, lalu mencatat
Rp20.000 setelah pembulatan. Tiga retur berurutan merekonsiliasi Rp6.667,
Rp6.667, dan Rp6.666. Retur keempat ditolak dan stok kembali tepat.
Fixture Android +49 lulus Backup Aman pada Realme C11 dan DV8910
dengan nominal penjualan serta retur yang sama. Bukti Web +49 lulus
pada origin sementara. Bukti lokal memakai `v49-compatibility.jsonl`,
`v49-split-payment.log`, `v49-realme/`, `v49-native/` dan
`web-v49-pricing-smoke.log` di bawah `build/m510/`.

Pada percobaan Backup Sederhana Poco, pengujian pemulihan dan pemeriksaan
fakta fixture lulus. APK, UID, dan berkas fixture awal dipulihkan. Audit
sidik jari paket mandiri yang sedang aktif melaporkan selisih, sehingga
putaran tersebut gagal membuktikan isolasi paket mandiri. Penyebab selisih
belum diketahui. Bukti pemasangan dan migrasi +49 berasal dari audit
terpisah sebelum percobaan tersebut. Pengulangan pada DV8910 lulus
dengan Backup Sederhana tanpa kode, 1.717 sidik jari awal fixture cocok
dan APK asal kembali terpasang. [Ringkasan bukti perangkat](evidence/m510/acceptance.json).

### Beban katalog 10.003 SKU

Fixture memakai 503 promo, termasuk 500 cakupan SKU yang tidak relevan,
dan tiga bundel bertumpang tindih. Semua checkout menghasilkan Rp86.006
dan rekonsiliasi lulus. Ambil 20 bacaan kutipan, 60 scan disertai tambah,
20 scan yang antre bersamaan dengan kutipan, dan 20 checkout. Eksekusi
awal dikeluarkan dari p95. Maksimum lease mencakup seluruh pengukuran.

| Platform | Kutipan p95 | Scan + tambah p95 | Scan beririsan p95 | Checkout p95 | Lease maks. | RSS awal → akhir |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Windows FFI | 14,423 ms | 26,387 ms | 19,250 ms | 38,504 ms | 66,770 ms | 225 → 261 MiB |
| DV8910 debug | 61,468 ms | 132,084 ms | 82,748 ms | 237,610 ms | 362,510 ms | 359 → 381 MiB |
| Realme C11 debug | 251,004 ms | 667,201 ms | 383,944 ms | 999,519 ms | 1.073,366 ms | 343 → 157 MiB |
| Realme C11 profile ARM32 | 186,152 ms | 666,642 ms | 317,211 ms | 999,374 ms | 1.012,811 ms | 155 → 148 MiB |

RSS merupakan bacaan proses sesaat, termasuk Flutter dan runner. Angka
bukan puncak RSS. P95 checkout Realme berada dekat satu detik. Pengukuran
memakai API produksi, dengan stok dan kampanye sintetis. Pengujian ini
belum mengukur render UI dan impor/backup bersamaan. APK kedua perangkat pulih dan fingerprint awal cocok
(DV8910 1.700 berkas, Realme 156). Bukti `build/m510/stress-native/`
dan `build/m510/pricing-stress-host.log`. Uji ulang profile +48 pada Realme
menyimpan bukti di `build/m510/v48-profile-realme/` dan memulihkan APK serta
165 sidik jari awal. Koreksi +49 membatasi promo legacy pada mode yang
menonaktifkan induknya. Skenario beban ini memakai induk aktif.

DV8910 +49 mode profile ARM32 juga lulus pada 50.003 SKU dan 503 promo.
Kutipan pertama 35,766 ms, kutipan p95 32,888 ms, scan dan tambah p95
95,867 ms, scan beririsan p95 46,945 ms, checkout p95 173,996 ms.
Lease maksimum 201,838 ms dan RSS tertinggi dari sampel checkout
193 MiB. SKU terakhir tetap ditemukan secara persis. Percobaan awal
menggunakan APK ARM64, sedangkan firmware DV8910 melaporkan ABI ARM32.
Percobaan tersebut berhenti tanpa mengubah fixture. Untuk pengulangan
runner memeriksa irisan ABI sebelum mencoba pemasangan.
[Bukti profile DV8910](evidence/m510/acceptance.json).

### Penjualan serentak dengan impor dan backup

Fixture profile ARM32 +49 memakai sumber CSV 10.000 baris dan pencatatan
berkelompok dua baris. Checkout adaptif selama pencatatan membayar Rp8.000
dari eceran Rp10.000. Dua baris sudah tercatat saat revisi berubah. Tinjauan
ulang mengenali kedua baris, lalu menyelesaikan halaman tanpa duplikasi.
Pada backup, fixture memulai checkout setelah snapshot privat diverifikasi
dan lease sumber dilepas. Checkout selesai sebelum berkas arsip selesai
ditulis. Kedua perangkat lulus rekonsiliasi, mempertahankan UID dan
mengembalikan APK serta sidik jari fixture awal.

| Perangkat | Lookup + checkout saat impor | Lease impor maksimum | Checkout sesudah lease backup dilepas | Lease backup maksimum |
| --- | ---: | ---: | ---: | ---: |
| DV8910 | 271,550 ms | 172,132 ms | 149,068 ms | 3.556,602 ms |
| Realme C11 | 1.547,897 ms | 948,853 ms | 948,906 ms | 6.680,114 ms |

Masing-masing angka berasal dari satu sampel, bukan p95. Rangkaian
lookup dan checkout pada Realme melampaui pembanding 1.200 ms M5.8.
Rangkaian memuat waktu menunggu impor dan pencarian persis. Retest Realme
memisahkan lookup menjadi 566,740 ms dan submit menjadi 965,997 ms.
Gabungan tetap 1.532,737 ms. Checkout setelah lease backup dilepas
966,771 ms, dengan lease backup maksimum 6.463,821 ms terukur terpisah.
Kedua retest nominal lulus dan 182 sidik jari fixture cocok. Data ini
belum memenuhi gerbang latensi rangkaian dalam laporan M5.10. Toleransi 3,85 detik M5.9 berlaku pada
fixture backup pembaruan atribut yang disetujui saat itu. Bukti M5.10
tidak mengubah ambang lama. [Hasil overlap](evidence/m510/acceptance.json).

### APK operasional

APK release AOT `com.example.kasir_app` +49 dibangun dan diverifikasi
terpisah dari paket uji. Paket, peluncur, sertifikat, ARM32, ARM64,
x86-64 dan alignment 16 KiB lulus pemeriksaan lokal. APK operasional
belum dipasang. SHA-256
`79183bdcfe79d8a4fb4674dcedeafb2fc54422bb3cc88aa934cdfef4b05f0da4`.
[Bukti metadata APK](evidence/m510/acceptance.json).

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
