# Penerimaan M5.10 · Harga adaptif dan promosi

**CLOSED · 17 Desember 2026.** Baseline rekonsiliasi `86d43768015b061706e0ab05e9b0d4e33693353d`,
versi 0.5.10+49, skema 66. Kandidat rekonsiliasi 0.5.10+50 tetap memakai
skema 66. Baseline M5.9 `4515842` memakai versi
0.5.9+46 dan skema 65. Pembayaran kustom masuk M5.11 dan dasbor
efektivitas masuk M5.12.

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

| ID | Penerimaan bisnis dan bukti |
| --- | --- |
| P01 | `AdaptivePricingEngine` murni dan offline. `PricingRead` memakai indeks cakupan SKU, grup dan kategori. Oracle dan fixture perangkat menjalankan mesin produksi. |
| P02 | FK tunggal pada member dan otorisasi Pemilik di `PricingAdmin`. `category archive reprices the same draft and warehouse cannot edit` memeriksa arsip, perubahan harga draf, reaktivasi kategori yang sama dan penolakan Gudang. Tes role dijalankan pada host. |
| P03 | `normal and transaction alternatives use eligible normal subtotal` memeriksa diskon kategori, penggantian per SKU dan pembanding grosir. Arsip SQLCipher membawa tabel pengecualian. |
| P04 | Tes residual BOGO mengevaluasi ulang tier atas sisa unit. Realme UI melewati dua tingkat. Tes M5.9 XLSX lintas toko dan CSV Sederhana berjalan pada kode skema 66. Berkas katalog membawa harga grosir lama dan cadangan workspace membawa tier tambahan. |
| P05 | Enam tipe dipakai oleh mesin dan editor. Bukti tersedia dari oracle paket, alternatif transaksi, split BOGO, uji formulir ID/EN dan checkout promo persen pada Web. |
| P06 | Oracle exhaustive mencakup 80 contoh kecil. Keranjang baseline Rp100.000, produk Rp85.000, transaksi Rp80.000 memilih Rp80.000. |
| P07 | Oracle memakai alokasi unit. Tes konflik membalik urutan input dan memeriksa tie. Alternatif transaksi dan produk dibandingkan sebagai solusi tersendiri. |
| P08 | Tes jadwal meliputi lintas tengah malam dan jam akhir eksklusif. Fixture perubahan harga mengharuskan kutipan baru ketika jadwal bergeser. |
| P09 | Widget Kasir memeriksa CTA, hadiah tidak otomatis berada di draf, produk stok kosong disembunyikan dan diminta ulang melalui service tetap ditolak. Stok hadiah eligible tetap satu sebelum commit. |
| P10 | Fixture HPP membedakan unknown dan nol sah pada fakta checkout dan simulasi. Perubahan HPP Rp8.000→Rp9.000 menggugurkan token lama meski promonya tetap Rp6.000. Uji split tunai+QRIS dan pembulatan memeriksa revisi dan stok. |
| P11 | Retur split menyelesaikan Rp6.667 + Rp6.667 + Rp6.666. Retur keempat ditolak, persediaan kembali dan arsip tervalidasi. |
| P12 | Tes kompatibilitas Kasir/Bayar dan member umum menguji satu draf, penguncian dan kasbon. Checkout mengikat kategori yang memengaruhi harga dengan identitas member saat kutipan. |
| P13 | Tes widget memeriksa laba normal Rp4.000 (40%), laba promo Rp2.500 (29%) dan 160 keranjang setara tanpa posting atau versi promo baru. Simulasi Web berjalan sebelum posting. HPP campuran memakai cakupan biaya dan mengosongkan estimasi volume. |
| P14 | Empat nilai bawaan dan migrasi V65 menuju V66 diuji. Tes mengecek perilaku manual legacy, penerapan, penurunan preset dan reaktivasi promo/tier tanpa menghapus definisi. |
| P15 | `pricingSaleFacts` menyimpan baseline, sumber/versi, unit, harga sebelum dan sesudah pembulatan, waktu, kategori dan mata uang. Tes split, retur dan restore memeriksa penjualan serta alokasi historis. Fondasi analitik membaca snapshot ini. |
| P16 | Poco, Realme dan DV sama-sama membayar Rp49.004 dan mengalokasikan Rp35.670 pada fixture harga. Katalog 10.003 SKU/503 promo merekonsiliasi Rp86.006. Lihat pengukuran ketepatan waktu per operasi dan kondisi pada bagian berikut. |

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
dan pemeriksaan Dart fixture tambahan bersih. Hasil terintegrasi tersebut
tetap dicatat sebagai timeout, dengan diagnosis terpisah di bawah.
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

Masing-masing angka berasal dari satu sampel. Rangkaian memuat waktu
menunggu impor, pencarian persis dan submit. Retest Realme
memisahkan lookup menjadi 566,740 ms dan submit menjadi 965,997 ms.
Gabungan tetap 1.532,737 ms. Checkout setelah lease backup dilepas
966,771 ms, dengan lease backup maksimum 6.463,821 ms terukur terpisah.
Kedua retest nominal lulus dan 182 sidik jari fixture cocok. Toleransi
3,85 detik M5.9 berlaku pada fixture backup pembaruan atribut yang
disetujui saat itu. [Hasil overlap awal](evidence/m510/acceptance.json).

#### Definisi dan baseline distribusi Realme C11

M5.8 memakai p95 ARM32 1.000 ms untuk barcode sampai masuk keranjang,
Quick dan Scoped normal berbeban, 1.200 ms untuk submit checkout atau
penerimaan, serta 200 ms untuk umpan balik awal UI. Toleransi 1.100 ms
khusus barcode/Quick selama Global typo berat berlaku pada beban itu.
Submit diukur sejak pemanggilan `checkout.submit()` hingga hasil, termasuk
antrean koordinator/gate. Lookup berakhir saat `search.scan()` memberi
SKU persis. Scan→keranjang berakhir setelah `cart.add()` memberi draf
berharga dan berkuantitas benar. UI menambah biaya rute serta frame dan
memakai bukti terpisah. Rangkaian lookup→submit belum memiliki ambang
tersendiri. [Kontrak M5.8](M58_FINAL_ACCEPTANCE.md).

Satu fixture Realme profile ARM32 skema 66 memuat 10.001 SKU, CSV 10.000
baris dan promosi 20%. Masing-masing dari 20 percobaan per kondisi dimulai
oleh callback setelah penulisan pertama dalam commit impor. Operasi kedua
masih dimulai saat impor tertunda pada seluruh 40 percobaan. Impor menolak
revisi lama, mengenali receipt yang sudah tercatat, lalu menyelesaikan dua
halaman tanpa duplikasi. Semua 41 penjualan termasuk pemanasan membayar
Rp8.000. Rekonsiliasi, FK, quick_check dan 187 sidik jari fixture lulus.

| Baseline +49, satuan ms | n | Median | p95 | Maks. | Antre median / p95 / maks. | Lease terpanjang p95 / maks. |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Lookup sebelum submit | 20 | 582,502 | 583,555 | 583,887 | 432,701 / 433,881 / 434,031 | 134,231 / 134,621 |
| Submit setelah lookup | 20 | 965,821 | 966,544 | 967,214 | 16,523 / 16,997 / 17,108 | 933,124 / 933,489 |
| Lookup dan submit | 20 | 1.532,747 | 1.549,833 | 1.550,549 | — | — |
| Lookup sebelum tambah | 20 | 582,893 | 584,151 | 599,875 | 432,987 / 433,568 / 449,681 | 134,052 / 134,480 |
| Tambah setelah lookup | 20 | 558,074 | 567,391 | 567,870 | 16,555 / 16,991 / 17,005 | 533,304 / 533,952 |
| Scan→keranjang melalui service | 20 | 1.133,157 | 1.151,542 | 1.165,697 | — | — |
| Lease terpanjang impor saat lookup→submit | 20 | 948,819 | 950,031 | 950,694 | 997,803 / 998,650 / 998,686 | — |
| Lease terpanjang impor saat scan→keranjang | 20 | 949,091 | 965,849 | 967,185 | 590,143 / 599,482 / 600,393 | — |

Antrean satu operasi menjumlahkan tunggu lease yang diambil operasi itu.
P95 memakai nearest rank. Submit setelah lookup memenuhi batas, sedangkan
scan→keranjang melalui service melewati 1.000 ms. Bukti +49 ini memulai
lookup di tengah penulisan, sehingga antre submit rendah sesudah lookup.
Sampel submit langsung saat impor memegang lease diperlukan untuk menguji
waktu tunggu checkout itu sendiri. Riwayat UI Realme memuat satu masukan
Flutter SKU→baris 436,367 ms dan 20 penambahan→harga terlihat p95 265,539 ms.
Keduanya berjalan tanpa impor dan tidak mengukur scanner fisik atau p95
respons awal UI di tengah impor. [Sampel dan bukti](evidence/m510/acceptance.json).

Perbaikan pertama mengelompokkan pembacaan draf, produk dan struk serta
penulisan hubungan pembayaran dalam transaksi yang sama. Katalog memakai
satu pembacaan kebijakan, dan inventaris mengambil aturan stok serta form
dari baris yang sama. Perbaikan berikutnya memakai ulang produk, kuantitas
dan promo yang sudah divalidasi dalam commit penambahan keranjang, serta
membaca zona waktu bersama draf. Tes legacy, intent scanner, ketepatan
nominal dan aturan promo tetap menjadi pembanding.
Snapshot source `4e22aef55824e1d1e5a036345f2a03f14fd41775` menjalankan 70
tes Windows terarah dengan exit 0 dan hasil terminal. Cakupan mencakup
checkout dan rollback, intent scanner, penguncian Kasir, harga lama dan
adaptif, retur, metadata Backup Aman/Sederhana dan transfer katalog.

| Realme sesudah perbaikan pertama, satuan ms | n | Median | p95 | Maks. | Antre median / p95 / maks. | Lease terpanjang p95 / maks. |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Lookup sebelum submit | 20 | 549,445 | 566,795 | 566,831 | 399,568 / 416,663 / 416,951 | 133,979 / 134,177 |
| Submit setelah lookup | 20 | 731,957 | 766,185 | 916,332 | 16,312 / 16,981 / 17,026 | 734,241 / 884,033 |
| Lookup dan submit | 20 | 1.281,892 | 1.332,799 | 1.483,163 | — | — |
| Scan→keranjang | 20 | 1.031,924 | 1.049,808 | 1.066,504 | Lihat tahap di bukti | — |
| Submit langsung saat impor memegang lease | 20 | 1.116,118 | 1.133,338 | 1.149,001 | 399,543 / 417,560 / 432,348 | 700,187 / 701,612 |

Submit langsung memenuhi batas 1.200 ms dan menunggu impor pada semua
percobaan. Lease impor pada kondisi itu p95 849,731 ms dengan maksimum
865,671 ms. Semua 61 penjualan termasuk pemanasan membayar Rp8.000,
rekonsiliasi/FK/quick_check bersih dan 225 sidik jari fixture awal cocok.
Scan→keranjang masih melewati batas pada putaran ini. Retest perbaikan
kedua mengukur jalur scan→keranjang yang terdampak.

| Realme sesudah perbaikan penambahan, satuan ms | n | Median | p95 | Maks. | Antre median / p95 / maks. | Lease terpanjang p95 / maks. |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Lookup sebelum tambah | 20 | 516,483 | 533,098 | 533,205 | 399,671 / 416,550 / 416,850 | 100,946 / 101,068 |
| Tambah setelah lookup | 20 | 324,857 | 333,590 | 333,755 | 16,577 / 17,025 / 17,432 | 299,695 / 299,839 |
| Scan→keranjang | 20 | 841,483 | 865,571 | 866,097 | Lihat tahap di atas | — |
| Lease terpanjang impor | 20 | 832,735 | 849,566 | 849,612 | 357,016 / 366,163 / 366,234 | — |

Semua 20 penambahan bertumpang tindih dengan commit impor dan memenuhi
batas 1.000 ms di jalur service. Nominal 21 penjualan Rp8.000,
resume impor, rekonsiliasi, FK dan quick_check lulus. APK dan 235 sidik
jari fixture awal cocok setelah pengujian. Durasi frame UI saat impor
tidak termasuk pengukuran ini.

Uji ulang UI Kasir pada kandidat +50 mengukur satu input Flutter SKU
persis sampai baris terlihat dalam 348,629 ms. Dua puluh aksi tambah
sampai harga grosir tampil mencapai p95 218,916 ms. Dua ambang kuantitas
terlewati dan 22 unit menghasilkan Rp165.000. Kedua angka mengukur hasil
rute UI pada kondisi normal. APK, UID dan 245 sidik jari fixture cocok.

#### Investigasi sidik jari Poco F6

Run lama menyimpan jumlah berkas dan satu boolean. Nama, digest berbeda
dan status proses pada interval tersebut tidak tercatat, sehingga penyebab
selisih historis tidak dapat ditentukan. Ulang Backup Sederhana pada APK
fixture yang identik menghasilkan Rp49.004 dan Rp35.670 serta restore lulus.
Runner memeriksa package, UID fixture, lokasi APK, fase proses dan perbedaan
digest menurut jenis direktori tanpa menyimpan nama berkas atau muatan.
Seluruh enam sidik jari operasional, 118 sidik jari `.skybee` dan 1.967
sidik jari fixture awal cocok. Proses `.skybee` sama sebelum dan sesudah.
APK awal fixture kembali dan UID serta identitas paket terlindung cocok.
Audit +49 yang terpisah membuktikan startup dan preservasi saat pemasangan.
[Bukti isolasi](evidence/m510/acceptance.json).

#### Diagnosis timeout Windows

Log suite +49 mencatat timeout 30 detik pada skenario M53 role/PIN,
kemudian galat koordinator tertutup saat pekerjaan tertunda berlanjut.
Hasil historis tetap 1.193 lulus, 11 dilewati dan satu timeout.
Retest +49 dan kontrol M5.9 berbeda dari hasil tersebut. Reporter +49
terarah mencatat 32.341 ms dari `testStart` termasuk setup; kontrol M5.9
25.891 ms. Riwayat M5.8 mencatat timeout skenario yang sama dan suite
akhir lulus dalam 21.679 ms untuk kasus ini. Timeout telah muncul sebelum
M5.10. [Riwayat Windows M5.8](M58_WINDOWS_REGRESSION.md).

Pada kegagalan +49, suite berjalan bersama kasus yang mengulang KDF
Owner/Gudang serta widget QRIS/Kasbon. Retest berfase terbaru memakai
KDF asli dan batas 30 detik. Setelah setup, badan tes berlangsung sekitar
17,6–18,0 detik. Enrolment, pemasangan PIN Gudang (termasuk dua pemeriksaan
Owner), unlock Gudang dan autentikasi ulang memakan mayoritas waktu.
Perubahan pola peran selesai dalam 8–9 ms. Akses Gudang lama ditolak,
Owner dapat masuk lagi dan binding biometrik tetap berlaku. Implementasi
KDF dan keamanan tidak berubah. Profil fase mendukung diagnosis kontensi
pekerjaan autentikasi. Log historis tidak menyimpan metrik CPU, memori dan
tahap per langkah saat timeout, sehingga penyebab penjadwalan spesifik
tidak dapat dipastikan dari run itu. Satu suite akhir memakai dua worker,
mempertahankan batas waktu, KDF dan seluruh asersi keamanan.
Pada suite dua worker, kasus role/PIN lulus dalam 21.462 ms sejak
`testStart`. Badan tes berjalan 18.767 ms sampai Owner masuk kembali.
Perubahan pola peran memerlukan 7 ms. Ini pengujian terintegrasi yang
memisahkan fase KDF dari perubahan otorisasi, tanpa mengubah rutin
produksi ataupun asersi.

Suite tersebut mulai ketika metadata masih +49. Tes `portable source
version matches the declared Flutter release` membaca `pubspec.yaml`
setelah dinaikkan ke +50, sedangkan kernel uji yang sedang berjalan sudah
memuat konstanta +49. Ini kegagalan run yang tercatat. Pemeriksaan versi
diulang pada snapshot source +50 yang dibekukan dan kedua tes metadata
lulus. Hasil suite awal tetap mencatat kegagalan pemeriksaan versi.
Suite tersebut dihentikan saat pengguna meminta jeda setelah 455 lulus,
dua dilewati dan satu kegagalan metadata. Suite akhir dari snapshot
`76043e6` memakai tiga worker dan menyelesaikan 189 berkas dengan 1.199
lulus, 0 gagal, 11 skip yang sama, exit 0 dan `done.success=true`.
Tidak ada kasus tertinggal. Role/PIN lulus dalam 21,715 detik termasuk
setup, dengan badan 19,016 detik dan tahap perubahan peran 7 ms.
Prasyarat versi +50 lulus. Analyzer kandidat dan analyzer terarah untuk
instrumen tambahan bersih. Permintaan daya sementara dilepas.
[Bukti regresi](evidence/m510/acceptance.json).

#### Lease snapshot cadangan

Kontrol A/B menjalankan jalur produksi `BackupService.create` dengan
verifikasi salinan setelah lease pada fixture SQLCipher yang sama format.
Kontrol dua produk memakai 134 tabel V65 dan 140 tabel V66. Varian V66
menambahkan satu versi dan cakupan promo, lalu memakai katalog lebih
besar 10.001 produk. Pengukuran tahap terpisah memeriksa quick_check/FK,
ekspor SQLCipher dan fingerprint logis. Pengukuran lease sumber berasal
dari satu callback eksklusif. Durasi pengecekan salinan privat di luar
lease, autentikasi arsip dan penulisan indeks diukur terpisah.

| Baseline pembanding | Baris katalog | Bita snapshot | Lease sumber | Integritas / ekspor / fingerprint |
| --- | ---: | ---: | ---: | ---: |
| DV8910 V65 | 2 | 2.187.264 | 3,342 dtk | 0,169 / 2,516 / 0,526 dtk |
| DV8910 V66 tanpa aturan | 2 | 2.240.512 | 3,221 dtk | 0,175 / 2,623 / 0,478 dtk |
| DV8910 V66 satu aturan | 2 | 2.240.512 | 3,191 dtk | 0,175 / 2,583 / 0,426 dtk |
| DV8910 V66 satu aturan | 10.001 | 11.595.776 | 11,759 dtk | 1,790 / 4,588 / 5,153 dtk |
| Realme V65 | 2 | 2.187.264 | 6,047 dtk | 0,283 / 3,332 / 2,599 dtk |
| Realme V66 tanpa aturan | 2 | 2.240.512 | 8,245 dtk | 0,400 / 4,681 / 2,647 dtk |
| Realme V66 satu aturan | 2 | 2.240.512 | 8,028 dtk | 0,434 / 5,279 / 2,648 dtk |

Ukuran snapshot dua produk bertambah 53.248 bita dari V65 ke V66, sama
dengan 13 halaman 4 KiB. Di DV8910 lease kontrol kecil stabil sekitar
3,2–3,3 detik. Pada Realme, selisih kontrol kecil terutama muncul pada
ekspor SQLCipher dan variasi perangkat. Fingerprint kecil tetap 2,60–2,65
detik meski satu aturan ditambahkan. Peningkatan terbesar pada workspace
besar mencakup lebih banyak halaman ekspor dan baris fingerprint. Angka
ini berasal dari satu run per kondisi, serta mencakup konfigurasi yang
berbeda dari backup pengaman perubahan satu atribut M5.9. Dengan demikian,
3,849 detik tetap berlaku dalam persetujuan M5.9 yang spesifik.

Run Realme baseline selesai untuk tiga kontrol kecil dan mencapai timeout
fixture enam menit sebelum kasus besar menulis hasil akhir. Angka kecil
diambil dari penanda per kasus; hasil Realme besar baseline tetap parsial.
APK asal, UID dan 188 sidik jari fixture kembali cocok. Run lanjutan
fokus pada dua kondisi checkout dan kesetaraan hash. Kontrol V65/V66
yang selesai dipakai kembali.

Pada DV8910 katalog 10.001, submit di tengah lease menunggu 11,580 detik
dan selesai dalam 14,021 detik. Submit yang datang tepat setelah lease
menunggu 3,720 ms dan selesai dalam 2,455 detik ketika arsip masih
diproses. Arsip yang dibuka dengan kunci hasil turunan merekonsiliasi isi
sebelum commit, dan DB hidup berisi commit berikutnya pada kedua kondisi.
Keduanya lulus SQLCipher, FK dan quick_check. Durasi checkout selama lease
mencerminkan penguncian sumber yang saat ini menjamin salinan dan fingerprint
berasal dari satu keadaan. Pada penggunaan, dampak hanya terjadi saat
checkout bertemu snapshot lokal termasuk snapshot pengaman pembaruan
atribut. Frekuensi aktual bergantung jadwal backup dan tindakan Pemilik.

Kandidat membundel metadata dan probe keberadaan baris. Tabel kosong
mempertahankan hash kosong yang sama. Tabel berisi tetap di-hash dengan
urutan, batas halaman, dan algoritme yang sama. Kunci, integritas sumber
dan salinan, verifikasi arsip dan proteksi revisi tetap berlaku.
Pada DV8910, hash cepat sama dengan hash penuh pada kontrol kecil. Waktu
fingerprint 359 ms, dibanding 426 ms sebelumnya. Lease 10.001 produk
masih 11,570 detik saat submit bertumpang tindih dan 11,642 detik pada
kasus submit sesudah lease. Tunggu checkout turun dari 11,574 detik
menjadi 3,565 ms ketika waktu submit dipindah melewati pelepasan lease.
Semua fakta transaksi dan 1.754 sidik jari fixture awal lulus.
Pada kontrol kecil Realme, hasil hash juga sama. Fingerprint turun dari
2,648 menjadi 1,033 detik dan lease dari 8,028 menjadi 4,481 detik.
Verifikasi privat di luar lease turun dari 3,614 ke 1,582 detik.
Ekspor terpisah tetap dipengaruhi variasi perangkat (5,279→4,130 detik).

Pada katalog besar, checkout Realme setelah lease sempat menghabiskan
3,530 detik walau menunggu gate hanya 33 ms. SQLCipher Android
mengantrekan operasi koneksi sumber dan salinan pada satu handler native.
Kandidat memberi satu giliran kepada checkout yang sudah antre sebelum
verifikasi salinan. Proteksi tetap memakai lease sumber untuk ekspor dan
fingerprint, sehingga checkout sesudah pelepasan hanya mengubah DB hidup.
Di DV8910, setelah koreksi ini submit selesai dalam 180 ms sesudah lease,
turun dari 2,482 detik dengan ukuran snapshot sama. Saat submit tiba di
tengah lease, durasi turun dari 14,037 ke 11,688 detik dan hampir seluruh
sisanya merupakan tunggu snapshot sumber. Uji mencakup jalur verifikasi
di luar lease yang digunakan backup pengaman impor. Pengukuran ini belum
mewakili semua mode pemicu backup di aplikasi.

Pada Realme 10.001 produk, lease sumber akhir 16,707–17,540 detik.
Checkout yang sudah antre menunggu 16,740 detik lalu selesai pada
17,506 detik. Checkout setelah pelepasan menunggu 32,868 ms dan selesai
dalam 766 ms, sebelum arsip selesai. Arsip SQLCipher, transaksi hidup,
dan sidik jari fixture lulus. Riwayat Android untuk PID uji tidak merekam
keluar karena ANR atau crash sebelum cleanup. Cakupan uji stres ini
berbeda dari workspace kecil +49 yang sebelumnya terukur 6,464 detik.

Pada 17 Desember 2026, pengguna menyetujui lease sumber hingga 7 detik
untuk workspace 101 produk dan hingga 20 detik untuk uji stres 10.001
produk pada Realme C11. Persetujuan didasarkan pada respons UI, nol ANR,
backup terenkripsi yang selesai dan integritas transaksi yang terverifikasi.
Ambang checkout, harga, dan pencarian biasa tetap berlaku. Otorisasi,
enkripsi, integritas, dan fingerprint arsip tetap diperiksa. Uji terarah memakai
input CSV 10.000 baris dengan satu halaman 100 produk diposting dan
satu SKU target pada workspace, setara dengan overlap awal M5.10.
Pada dua percobaan workspace 101 produk, lease 4,541 detik ketika
checkout mengantre dan 3,979 detik ketika checkout dimulai sesudah lease.
Menu Kasir tampil dalam 134,9 ms setelah sentuhan selama lease masih
dipegang. Android mencatat nol ANR pada PID pengujian. Checkout yang
menunggu selesai dalam 4,698 detik, sedangkan checkout sesudah lease
selesai dalam 161,450 ms ketika arsip masih berjalan. Autentikasi arsip,
snapshot sebelum commit, transaksi hidup, FK dan quick_check lulus.
APK awal, UID dan 246 sidik jari fixture cocok.
[Bukti snapshot](evidence/m510/acceptance.json).

##### Rincian lease sumber Realme dengan 10.001 produk

Satu putaran profile ARM32 menambahkan penanda tepat di dalam
`BackupService` pada workspace yang sama ukurannya dengan uji stres
sebelumnya. Dua kondisi mempertahankan snapshot 11.595.776 bita dan
seluruh pemeriksaan SQLCipher serta fakta transaksi.

| Operasi selama lease sumber | Submit mengantre saat lease | Submit dimulai setelah lease |
| --- | ---: | ---: |
| Otorisasi, konfirmasi SQLCipher, `quick_check` dan FK | 2,905 dtk | 2,268 dtk |
| Versi skema, ID toko, pengaturan dan ruang kosong | 0,093 dtk | 0,012 dtk |
| Ekspor, termasuk `ATTACH`, `sqlcipher_export` dan `DETACH` | 6,039 dtk | 5,664 dtk |
| Fingerprint logis sumber, metadata dan hash baris terurut | 7,786 dtk | 6,468 dtk |
| Sisa pelepasan lease, tanpa logo pada fixture | 0,055 ms | 0,043 ms |
| **Lease sumber total** | **16,822 dtk** | **14,412 dtk** |

Waktu antre checkout saat sumber ditahan 16,811 detik dan total submit
17,099 detik. Checkout sesudah lease selesai dalam 211,859 ms dan hanya
menunggu 4,104 ms. Verifikasi salinan di luar lease menempati 9,443 dan
9,019 detik. Waktu pembuatan arsip masing-masing 41,779 dan 37,586 detik.

Selama lease 16,822 detik, 14 sentuhan pada menu **Lainnya** di Kasir
menampilkan menu, dengan latensi maksimum 174,320 ms. Sentuhan terakhir
dimulai pada detik 16,087 sejak awal probe dan jeda maksimum antarprobe
1,746 detik. Ini bukti interaksi UI yang tidak membutuhkan data baru
selama interval uji. Operasi tulis tetap mengantre sampai snapshot
konsisten selesai. Nol kejadian ANR atau keluar untuk PID sebelum cleanup.
Kedua kondisi selesai tanpa deadlock, dengan arsip autentik, fakta sebelum
commit di arsip, commit di database hidup, FK, `quick_check` dan 251 sidik
jari fixture awal cocok. [Penanda per fase](evidence/m510/acceptance.json).

Gerbang snapshot lulus pada dua skenario Realme yang disetujui. Lease
terbesar pada stress adalah 17,540 detik dalam run pembanding, dan
16,822 detik dalam run berfase dengan probe UI. Checkout yang tiba saat
source dipegang tetap menunggu. Persetujuan tidak menetapkan SLA untuk
ukuran lain atau untuk seluruh durasi pembuatan arsip.

Uji kompatibilitas backup sebelum pembaruan satu atribut pada DV8910
meluluskan pembukaan arsip terverifikasi, pembaruan atomik dan pengenalan
baris yang sudah tercatat. Lease maksimum 3,255 detik. Penanda terminal
Flutter lulus dan 1.772 sidik jari cocok. Parser pembungkus salah membaca
pemisah pada penanda durasi tersebut. Bukti mempertahankan status runner
dan hasil uji Flutter secara terpisah.

#### Alasan pemakaian ulang dan retest

Migrasi aditif, nominal lintas perangkat, pilihan preset, restore +48/+49,
UI Realme dan kasus Windows yang sudah selesai tetap terikat ke versi
asalnya. Retest P09/P10/P13 menutup celah CTA, biaya yang berubah dan
hasil simulasi yang terlihat tanpa menulis transaksi. Smoke Web +50
memeriksa katalog dan struk karena jalur baca Kasir dan checkout ikut
berubah. Backup profil mengecek SQLCipher pada fixture aktif yang sama
dengan produksi serta membuktikan checkout sebelum dan sesudah batas
lease. Regresi luas Windows dilakukan karena pembacaan keranjang, struk
dan pencatatan pembayaran dipakai lintas fitur.

### APK operasional

APK release AOT `com.example.kasir_app` +49 dibangun dan diverifikasi
terpisah dari paket uji. Paket, peluncur, sertifikat, ARM32, ARM64,
x86-64 dan alignment 16 KiB lulus pemeriksaan lokal. APK operasional
belum dipasang. SHA-256
`79183bdcfe79d8a4fb4674dcedeafb2fc54422bb3cc88aa934cdfef4b05f0da4`.
[Bukti metadata APK](evidence/m510/acceptance.json).

Kandidat +50 menghasilkan APK operasional AOT dan APK mandiri debug
sesuai jalur startup masing-masing. Keduanya lulus pemeriksaan package,
versi, peluncur, sertifikat, minSdk 24, ABI lengkap dan alignment 16 KiB.
Sertifikat cocok dengan paket mandiri +49. APK operasional diperiksa
secara lokal. Rollout mandiri tercatat di bawah.
[Metadata +50](evidence/m510/acceptance.json).

| Artefak `76043e6` pada `build/m510/reconcile-artifacts-final-candidate/` | SHA-256 |
| --- | --- |
| `SkyBee-Operasional-0.5.10+50.apk` | `7344cfcd25e6fa4b8dd35ff736c0ac6bd1e4c82d5005fc5894ae834c808b9289` |
| `SkyBee-Pengujian-Mandiri-0.5.10+50.apk` | `2d13b252e3c6e581523e21fe983e09caeadb693ecd7322ddb93d1d0252d71ddd` |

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

Poco F6 memakai +49 selama penundaan. SHA-256 APK mandiri +49
`83a5f252dc7aa1210cacfaa84067d7ca4f2ac3739d4973deae270caf88423e32`.
UID, sertifikat, 106 berkas sebelum startup dan Kasir tampil terverifikasi.
Migrasi aditif sudah dilakukan pada +47. Selama rekonsiliasi hanya paket
integrasi yang dipasang. Kandidat +50 ditetapkan final pada `1365c04`
dan diverifikasi di GitHub `main` sebelum pemasangan mandiri dimulai.
Poco F6 menerima pembaruan in-place +50. Identitas paket, UID, sertifikat
dan SHA-256 APK terpasang cocok. Sebanyak 106 sidik jari berkas database
dan penyimpanan privat terpilih cocok sebelum startup. Kasir tampil.
Skema tetap 66 dan bukti migrasi lama untuk 133 tabel, FK dan quick_check
cocok sesudah startup. [Audit pemasangan](evidence/m510/acceptance.json).

- [Cakupan dan ambang M5.8](M58_FINAL_ACCEPTANCE.md)
- [HPP dan cakupan biaya M5.7.3](M573.md)
- [Katalog, struk dan fairness M5.9](M59_FINAL_REPORT.md)
