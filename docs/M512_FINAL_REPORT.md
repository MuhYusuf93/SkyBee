# M5.12 · Poin Belanja & Tingkatan Loyalitas Otomatis

**Status OPEN · 18 Desember 2026.** Kandidat **0.5.12+53 / skema 69**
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
| T13 | Pemeriksaan UI ID/EN 320 px pada skala teks 2× sedang diverifikasi. Run awal menemukan aksi pemilih member menutupi hasil. Dialog dibuat dapat digulir. |
| T14 | PASS CSV poin sesuai filter, snapshot diskon, receivable dan aritmetika laporan. |
| T15 | PASS DV8910 untuk Backup Aman dan Sederhana. Chrome memulihkan workspace dan membaca saldo setelah reload. LAN host diuji melalui regresi terkait. |
| T16 | PASS sampel awal DV8910 untuk ketepatan. Pengukuran Realme dengan histori representatif sedang berjalan. |
| T17 | APK operasional dan mandiri +53 lolos identitas, sertifikat, tiga ABI, dan alignment 16 KiB. Build Web lulus. Rollout mandiri ditahan selama pemeriksaan akhir. |

## Bukti dan batas

- Checkpoint sebelum jeda disimpan pada `6d718de`. Percobaan awal Poco
  F6/DV8910 ditolak oleh guard namespace sebelum membuka database fixture.
  Perbaikan memakai namespace sintetis yang sudah diterima.
- Rerun DV8910 lulus migrasi, restore Backup Aman V68→V69 dan Backup Aman
  V69 dengan ledger. Audit mencocokkan 1.843 berkas fixture awal. Backup
  Sederhana pada kandidat dengan asal lot penukaran mencocokkan 1.834 file.
  UID tetap sama pada kedua run dan fixture +53 dipasang in-place.
- Poco F6 lulus asersi fixture, tetapi audit menemukan satu file database
  terlindungi berubah saat proses `.skybee` mulai aktif. Paket regular
  tetap cocok. Hubungan sebab-akibat perubahan belum dibuktikan.
- Browser Chrome menguji checkout Rp140.000, potongan Rp10.000, saldo
  264 serta tier sesudah pemulihan workspace dan reload. Bukti hardware
  fisik seperti printer dan Drive tidak diperbarui oleh pengujian ini.
- Windows kandidat mencatat p95 pembacaan keranjang 2,424 ms nonaktif dan
  3,753 ms aktif dari 12 sampel kondisi sederhana. Sampel tunggal submit
  22,454 ms dan pelunasan 7,675 ms. DV8910 mencatat p95 28,244 ms dan
  42,542 ms, satu submit 342,233 ms serta satu pelunasan 139,042 ms.
  Ini bukan metrik scanner fisik atau tekanan backup bersamaan.
- Percobaan Realme pertama habis 4 menit tanpa menerbitkan metrik. Rerun
  menyelesaikan persiapan 120 penjualan dan pengukuran, lalu pemeriksaan
  Pemilik di luar pengukuran ditolak karena sesi habis. Kunci fixture,
  UID dan sidik jari berkas yang dicakup cocok pada kedua run. Harness
  kini mengautentikasi ulang Pemilik di luar interval pengukuran.
- Rollout Poco F6 dan penutupan mengikuti gerbang final dari
  [status proyek](STATUS.md). Paket operasional tidak dipasang.
