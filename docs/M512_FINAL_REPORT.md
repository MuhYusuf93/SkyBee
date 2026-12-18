# M5.12 · Poin Belanja & Tingkatan Loyalitas Otomatis

**Status CLOSED · 18 Desember 2026.** Kandidat **0.5.12+53 / skema 69**
berasal dari baseline `86e146d` pada `main`. Metode pembayaran custom
dan Advanced Reporting & Analytics tetap ditunda.

## Kontrak dan keputusan

| ID | Perilaku dan bukti |
| --- | --- |
| LO01 | Pembayaran bawaan memakai tagihan sesudah penukaran. Fixture Windows meninjau ulang QRIS, menguji Transfer campuran dengan sisa kasbon serta memeriksa kembalian dan retry. |
| LO02 | `LoyaltyService` memasok alokasi ke kutipan harga dan menulis pada transaksi checkout, pelunasan, retur dan koreksi yang sama. Semua kalkulasi tersedia lokal. |
| LO03 | Poin dan tingkatan dimulai nonaktif dan disimpan independen dengan revisi aturan. Penetapan kategori manual tetap berlaku secara default. |
| LO04 | Pemilik menyimpan ambang, tarif, nilai tukar, maksimum, expiry dan izin promo sesudah pratinjau. Bukti batas integer dan pembulatan ada pada fixture Windows. |
| LO05 | Perolehan memakai nilai bersih setelah pembayaran lunas. Fixture memperoleh 14 dari Rp140.000 dan 22 dari Rp150.000 dengan pengganda 1,5. |
| LO06 | Kasir memasukkan penukaran pada draf member. Saldo tersedia, batas, promo, harga dan versi aturan diperiksa ulang saat komit. Potongan Rp10.000 tercatat terpisah dari tender. |
| LO07 | Jurnal append-only, proyeksi saldo, expiry FEFO, rekonsiliasi poin kedaluwarsa dan penyesuaian Pemilik. Fixture menguji defisit, pelunasan defisit melalui earn baru dan penolakan saldo restore yang rusak. |
| LO08 | Retur memakai unit/rentang snapshot. Kredit kembali merujuk lot asal dan mengikuti expiry asal. Refund uang mengikuti nilai bersih yang dialokasikan. |
| LO09 | Nama, urutan, ambang dan manfaat dibuat Pemilik. Tier memakai syarat AND dan tidak memberi capability operasional. |
| LO10 | Periode rolling 3/6/12 bulan, bulan/tahun kalender dan seumur hidup. Hari kunjungan memakai tanggal asal zona toko. Fixture menguji dua penjualan satu hari, batas tengah malam dan histori lunas tanpa award retroaktif. |
| LO11 | Transaksi yang memenuhi syarat memengaruhi tier transaksi berikutnya. Uji bulan kalender mencakup tenggang dua hari serta penurunan langsung akibat retur. |
| LO12 | Pengganda poin dan kategori opsional memakai kategori harga yang dikelola pada M5.10. |
| LO13 | Pemilik memilih manual, otomatis atau tanpa kategori. Fixture membandingkan kategori manual dan otomatis, fallback ketika kategori dinonaktifkan, lalu memulihkan assignment manual. |
| LO14 | Otomatis, Pelanggan umum dan Eceran berlaku per SKU. Mode grosir manual tetap tersedia pada jalur lama. |
| LO15 | Minimum satuan dasar per SKU layak dihitung dari jumlah fisik setelah konversi. Fixture menguji kandidat harga di bawah ambang dan dua unit hasil konversi kemasan. |
| LO16 | Pilihan berada pada label harga dengan alternatif yang relevan. Harga barang biasa tetap bisa dipindai dan ditambahkan langsung. |
| LO17 | Kasir dan Bayar memakai draf member yang sama. Ganti/lepas member mereset penukaran. Member baru disimpan bersama transaksi. |
| LO18 | Preset tidak memberikan persetujuan loyalitas dan mempertahankan keputusan aktivasi Pemilik. |
| LO19 | Fixture menyuntik kegagalan setelah stok, kas dan poin diproses dalam transaksi. Semua perubahan rollback, penjualan dan pembayaran dapat dicoba ulang sesuai kunci operasi. |
| LO20 | Riwayat poin/tier dan ekspor Pemilik memisahkan potongan, saldo, pending, tier dan ledger dari pembayaran atau omzet. Fixture memeriksa pemfilteran member dan potongan di CSV. |
| LO21 | Migrasi aditif dan restore memeriksa FK, data historis, alokasi, saldo dan lot. Klien Gudang LAN tidak menerima data loyalitas. |

## Matriks pengujian

| ID | Hasil atau cakupan |
| --- | --- |
| T01 | PASS Windows, V68→V69 mempertahankan draf, assignment, penjualan, pembayaran dan data barang. FK serta quick check lulus. Restore arsip V68→V69 lulus pada DV8910 dengan draf yang sama dan loyalitas nonaktif. |
| T02 | PASS terarah untuk revisi, batas angka, autentikasi penyesuaian, jurnal dan penolakan sesi terkunci. |
| T03 | PASS tunai/lunas, QRIS campuran, Transfer campuran dengan kasbon, penolakan tinjauan usang, angka kembalian, retry dan rollback. Cakupan tender dan auto-close lama berasal dari suite terkait. |
| T04 | PASS teks dan PDF dari nilai transaksi yang sama. Thermal memakai layout snapshot bersama. Pencetakan fisik memakai bukti lama. |
| T05 | PASS default off, pengaturan poin/tier independen, pemulihan assignment setelah preset dan hak pending diselesaikan setelah fitur dimatikan. |
| T06 | PASS 15 dan 22 poin sesuai contoh, floor dan nilai bersih 14 setelah penukaran, checkout retry. |
| T07 | PASS kasbon, dua pembayaran, hak pending memakai aturan awal meski dinonaktifkan dan retry pelunasan. |
| T08 | PASS penukaran 100 dari 350 pada Rp150.000, tarif dan maksimum, member berganti, tinjauan pembayaran usang, rollback dan validasi alokasi. |
| T09 | PASS retur parsial/penuh, retry, lot asli yang kedaluwarsa, defisit dan offset expiry. |
| T10 | PASS fixture tingkat dasar, syarat belanja/transaksi/hari, kalender toko, grace, penurunan karena retur dan histori lunas. |
| T11 | PASS kategori manual tetap tersimpan, mode otomatis dan fallback kategori saat preset menonaktifkannya, tier tetap aktif tanpa poin. |
| T12 | PASS harga Rp8.000/Rp9.000/Rp10.000, minimum dasar dan promo minimum/kategori dengan SKU dibatasi. |
| T13 | PASS UI ID/EN pada 320 px dan skala teks 2×. Kasir menguji harga, ganti/lepas member dan penukaran pada satu draf. Pemilik menguji simulasi. Dialog pemilih member dibuat dapat digulir setelah temuan awal. |
| T14 | PASS CSV poin sesuai filter, snapshot diskon, receivable dan aritmetika laporan. |
| T15 | PASS DV8910 untuk Backup Aman dan Sederhana. Chrome memulihkan workspace dan membaca saldo setelah reload. Rerun Windows menguji akses TLS/pairing Gudang dan migrasi LAN. |
| T16 | PASS Realme C11 ARM32. Barcode→keranjang p95 550 ms dan submit p95 1.034 ms saat poin dan tier aktif. Kesetaraan nominal dan saldo juga lulus pada Windows, DV8910 dan Web. |
| T17 | PASS analyzer, APK operasional dan mandiri +53, identitas, sertifikat, tiga ABI, alignment 16 KiB, Web, isolasi fixture serta pembaruan in-place dan startup `.skybee` di Poco F6. Audit aktual V68→V69 mencocokkan 141 tabel lama. |

## Bukti dan batas

- Checkpoint sebelum jeda disimpan pada `6d718de`. Percobaan awal Poco
  F6/DV8910 ditolak oleh guard namespace sebelum membuka database fixture.
  Perbaikan memakai namespace sintetis yang sudah diterima.
- Rerun DV8910 lulus migrasi, restore Backup Aman V68→V69 dan Backup Aman
  V69 dengan ledger. Audit mencocokkan 1.843 berkas fixture awal. Backup
  Sederhana pada kandidat dengan asal lot penukaran mencocokkan 1.834 file.
  UID tetap sama pada kedua run dan fixture +53 dipasang in-place.
- Pada percobaan Poco F6 sebelumnya, asersi fixture lulus dan audit
  menemukan perubahan satu file database paket mandiri saat prosesnya aktif.
  Penyebab perubahan belum dibuktikan. Rerun dengan kedua paket terlindungi
  tidak aktif lulus dan mencocokkan 123 berkas mandiri, 6 berkas reguler
  dan 2.029 berkas fixture. Identitas dan UID paket cocok.
- Build Web produksi dan fixture offline dirender di Chrome lokal tanpa
  galat runtime. Fixture menguji checkout Rp140.000, potongan Rp10.000, saldo
  264 serta tier sesudah pemulihan workspace dan reload. Smoke produksi
  mencatat satu permintaan fallback font lokal yang tidak ditemukan.
  Pencetakan thermal fisik, Drive dan scanner memakai bukti terdahulu.
- Windows kandidat mencatat p95 pembacaan keranjang 2,424 ms nonaktif dan
  3,753 ms aktif dari 12 sampel kondisi sederhana. Sampel tunggal submit
  22,454 ms dan pelunasan 7,675 ms. DV8910 mencatat p95 28,244 ms dan
  42,542 ms, satu submit 342,233 ms serta satu pelunasan 139,042 ms.
  Pengukuran ini dilakukan pada layanan dengan satu pekerjaan aktif.
- Percobaan Realme pertama habis 4 menit sebelum metrik terbit. Percobaan
  kedua selesai mengukur, lalu sesi Pemilik habis sebelum pemeriksaan akhir.
  Percobaan ketiga mengautentikasi Pemilik di luar interval pengukuran dan
  lulus. UID serta 303 sidik jari berkas fixture cocok, tanpa ANR.
- Kandidat `74af3bb` diintegrasikan ke `main` lewat fast-forward dan
  diverifikasi di GitHub. Paket `.skybee` diperbarui in-place +52→+53
  pada Poco F6. Identitas, tanda tangan, SHA APK dan UID cocok. Sebelum
  startup, 124 sidik jari berkas cocok. UI Kasir dan Kelola tampil.
  Audit SQLCipher V68→V69 mencocokkan seluruh fakta lama pada 141 tabel,
  foreign key dan `quick_check`. Paket operasional hanya dibangun dan
  diverifikasi. [Bukti rollout Poco F6](evidence/m512/poco-rollout-53.json).

## Pengujian Windows

`flutter analyze --no-pub` lulus. Run regresi awal mencatat 406 lulus dan
8 gagal. Penyebabnya meliputi timeout uji foto, versi metadata backup,
harness UI loyalitas dan pemilih grosir lama. Rerun 12 tes pada kandidat
akhir lulus semua kegagalan tersebut, termasuk UI ID/EN. Pada 23 suite
rencana awal yang belum terekam, 104 tes lulus. Rerun domain, LAN, checkout,
retur dan laporan lulus 35 tes. Suite audit upgrade SkyBee lulus 15 tes.
Hasil setiap run dicatat terpisah.

## Pengukuran Realme C11

Mode `profile`, ARM32, 101 SKU dan 120 transaksi lunas sebelum pengukuran.
Masing-masing mode memakai satu sampel awal dan 16 sampel hangat. Mode aktif
menggunakan member dengan histori, program poin, tingkatan dan transaksi
kasbon yang dilunasi. Angka di bawah dalam milidetik, diukur dari pemanggilan
layanan sampai hasil dikembalikan. Jejak mencatat total, tunggu antrean, dan
waktu lease database.

| Operasi | Nonaktif median | Nonaktif p95 | Aktif median | Aktif p95 |
| --- | ---: | ---: | ---: | ---: |
| Pencarian member | 183,293 | 199,470 | 183,082 | 183,715 |
| Barcode → perubahan keranjang | 483,347 | 533,217 | 533,874 | 549,994 |
| Kutipan keranjang | 99,744 | 100,184 | 133,457 | 134,037 |
| Submit checkout | 849,518 | 966,769 | 1.032,559 | 1.033,683 |
| Pelunasan | 416,558 | 451,110 | 599,594 | 632,465 |

Pemilihan awal member 266,629 ms saat nonaktif dan 433,657 ms saat aktif.
P95 tunggu/lease scan aktif 34,038/483,277 ms dan submit aktif
16,760/1.001,122 ms. Sampel awal submit aktif 1.066,284 ms. P95 scan dan
submit memenuhi 1.000/1.200 ms pada beban ini. Quick/Global Deep 10.002 SKU
memakai bukti M5.11. Batas lease snapshot Realme 7/20 detik tetap berlaku.
Scanner fisik dan overlap impor/backup memakai cakupan terdahulu. Fixture
Poco berjalan dalam mode debug untuk audit integritas. Sampel tunggal
submit-nya 1.245,596 ms, sedangkan gerbang kinerja memakai p95 mode profile
pada Realme.
[Bukti numerik Android dan Web](evidence/m512/candidate-verification.json).
