# M5.16.3 · Arsitektur, lokalisasi dan kinerja · CLOSED

`main` dan `origin/main` mulai dari `f9ccb1b`. Sumber produksi pembanding
`14b3781` menghasilkan `0.5.16+76 / V84`. Penerimaan M5.16.1 dan M5.16.2
tetap CLOSED. M5.16 tetap OPEN dan M5.16.4 belum dimulai.

| Tahap | Baseline dan risiko | Batas kerja dan pemeriksaan |
| --- | --- | --- |
| A · Lokalisasi | 3.448 pesan ID/EN, 27 API berparameter, 3.704 baris dispatcher dan 40 switch. Sebagian cabang berkunci benar tidak dapat dijangkau. | ARB dan API Flutter tetap sumber. Hasil generator dibagi kecil. Periksa semua getter, parameter, reason historis, duplikat, stale-output, regresi ID/EN dan JIT/AOT. |
| B · Domain dan skema | Fasad persediaan mempunyai 14 `part`. Dokumen impor, opname, penerimaan dan retur pemasok berbagi akses transaksi dan penulisan stok. | Pindahkan kepemilikan dokumen secara bertahap, pakai executor transaksi pemanggil. Bandingkan fakta dan definisi skema sebelum/sesudah. |
| C · Presentasi | Kasir dan form produk memiliki state lokal besar. Pemisahan kontrol dapat memengaruhi fokus, pengisian awal dan penyimpanan input. | Ukur rebuild. Pertahankan lifecycle pengendali, validasi, fokus, overlay, scroll, Undo dan peran. |
| D–E · Lease/progres | Koordinator memiliki FIFO, gate lintas proses, generasi penggantian dan pengukur waktu lease. Penyimpanan lambat dan backup memiliki sinyal terpisah. | Ukur fase yang benar. Kurangi kerja di lease setelah ada bukti, pertahankan deadline, snapshot dan recovery. |
| F · Data besar | Preview impor membaca ulang seluruh sumber per halaman. Laporan memakai agregasi eksak dan loyalitas membaca riwayat berhalaman. | Ukur 100/1.000/5.000/10.001 SKU dan pertumbuhan riwayat. Uji duplikat lintas halaman, revisi, replay dan konservasi hasil. |
| G · Penerimaan | Baseline overlap profil SQLCipher +76 memakai 10.001 SKU, dua pemanasan dan 20 sampel transaksi. | Ulangi beban setara dan regresi yang terdampak pada Windows, Chromium dan tiga perangkat. APK mandiri hanya dipasang setelah penerimaan. |

[Pembanding +76](M5162_FINAL_REFINEMENT.md) · [Bukti mentah +76](evidence/m5162-final).

Tindak lanjut dicatat di [Penyempurnaan akhir](M5163_FINAL_REFINEMENT.md).
Rekaman lokal pengulangan +77 yang ditelusuri ulang tersedia untuk
[DV8910](evidence/m5163-final/replay-dv-77.json) dan
[Poco F6](evidence/m5163-final/replay-poco-77.json). Hasil putaran gabungan
tetap tersedia di bawah.

## A · Karakterisasi dan lokalisasi

Uji exhaustif awal menemukan 63 getter tanpa hasil terjemahan di setiap
bahasa. Penyebabnya mencakup cabang yang tidak terjangkau serta getter
yang belum ditautkan. Lima label/error yang sudah dipakai belum memiliki
entri katalog, sehingga entri ID/EN ditambahkan. Versi kandidat +77 tetap
V84. Keluaran generator mencakup 3.426 getter dan memisahkan 27 metode
berparameter. Pengujian host ID/EN, pencarian pengaturan, akses PIN, locale
hidup dan Undo mencatat 17 lulus pada tahap A.


### Karakterisasi Android tahap A

| Perangkat | Mode | p95 ID, ms | p95 EN, ms | Ketidakcocokan 12 getter ID/EN |
| --- | --- | ---: | ---: | ---: |
| DV8910 / AX810 / DV8947-KIX | debug | 83.04 → 17.57 | 66.83 → 17.16 | 10 → 0 |
| DV8910 / AX810 / DV8947-KIX | profile | 34.20 → 7.65 | 31.45 → 6.56 | 10 → 0 |
| Realme C11 | debug | 70.70 → 19.32 | 68.87 → 19.35 | 10 → 0 |
| Realme C11 | profile | 38.62 → 14.24 | 37.22 → 6.72 | 10 → 0 |
| Poco F6 | debug | 25.05 → 4.30 | 17.14 → 3.43 | 10 → 0 |
| Poco F6 | profile | 4.35 → 0.80 | 4.02 → 0.73 | 10 → 0 |

Pembanding menggunakan sumber `f9ccb1b`, dengan fixture yang sama dan 2
pemanasan serta 20 sampel per bahasa. Satu sampel berisi 4.800 pemanggilan.
p95 mengambil observasi ke-19 dari 20 yang diurutkan. Pengukuran
`mounted_idUs` dan `mounted_enUs` merupakan waktu kumulatif di dalam
fixture untuk mount MaterialApp dan locale switch. Metrik itu tidak
mengukur startup aplikasi mandiri. Pengukuran awal dan semua sampel
disimpan di [bukti mentah](evidence/m5163). Pada Poco F6 runner membuktikan
berkas dan identitas dua paket terlindungi tetap cocok sebelum/sesudah.

## B · Kepemilikan domain dan skema

| Alur | Sebelum | Pemilik baru dan batas transaksi |
| --- | --- | --- |
| Impor | Ekstensi dengan akses privat langsung ke inventori | `CatalogImportService` memiliki rencana, pratinjau, posting kelompok dan receipt idempotensi. `CatalogInventoryWrites` meneruskan executor ke kebijakan pencatatan produk. |
| Opname | Draf, vektor dan posting menjadi bagian pustaka inventori | `StocktakeService` memiliki sesi, observasi, sebab selisih dan finalisasi. Operasi stok kanonis dipanggil lewat port dengan executor yang sama. |
| Penerimaan | Draf, LAN, pencatatan dan reversal berbagi ruang privat | `ReceiptDraftService` memiliki siklus draf, posting lokal/LAN, pembiayaan dan reversal dokumen. Penulisan stok, HPP, histori biaya dan pembiayaan tetap memakai implementasi kanonis. |
| Retur pemasok | Eligibilitas, reservasi dan posting berbagi ruang privat | `SupplierReturnService` memiliki eligibilitas sumber, reservasi draf, kredit/pengembalian dan reversal. Alur persiapan pengiriman memakai dokumen dan kontrak terpisah yang sudah ada. |

```text
Sebelum
Pemanggil → InventoryService dan seluruh ekstensi → akses privat bersama

Sesudah
Pemanggil → fasad InventoryService → layanan dokumen → InventoryTransactions
                                                          |
                                                          v
                                   executor yang sama → port pencatatan kanonis
```

`InventoryTransactions` menjaga otorisasi sebelum/sesudah SQL, generasi
sesi, validasi maksud dan peristiwa perubahan persediaan. Fasad menyediakan
signature lama selama perpindahan. Kelompok/satuan mempertahankan CAS
produk dan konfigurasi historis. `FinanceService` dan `ManagementService`
tetap menjadi pemilik kontrak pencatatan serta otorisasi. Audit arsitektur
mempertahankan modul terkait yang telah mempunyai batas transaksi; pemisahan
yang hanya memindahkan SQL atau menggandakan aturan tidak diperlukan.

DDL V25/V26/V55 dipindahkan ke modul ukuran/gudang dan Gudang LAN. Urutan
dispatch dan teks SQL tetap. V84 tetap menjadi versi skema. Suite host
lintas domain mencatat 88 lulus, termasuk V83 berisi data, migrasi gagal dan
retry, LAN response-loss/replay, penerimaan, opname, retur pemasok dan impor.
Uji langsung menyuntikkan kegagalan pada finalisasi draf setelah penulisan
stok dan membuktikan rollback, replay yang sama lewat fasad, izin ditolak
serta kecocokan objek SQLite antara pembuatan awal dan jalur bertahap.
Baseline dan kandidat masing-masing menghasilkan 1.212 objek SQLite
dengan digest skema normalisasi yang sama. Pemeriksaan foreign key kosong
dan `quick_check` mengembalikan `ok` pada kedua sumber.
[Bukti kesetaraan skema](evidence/m5163/schema-v84-equivalence.json).

## C–E · Tampilan, lease dan status operasi

Kasir memiliki langganan tahap rute, pencarian, keranjang dan aksi Bayar
yang terpisah. Tombol Bayar memakai proyeksi terkait total dan guard. Baris
produk memiliki kunci stabil; pemilihan anggota, kotak harga dan
promo tetap menerima konteks kutipan yang sama. Form Produk memakai widget
atribut ukuran dan unit yang menerima controller dan callback dari form.
Lifecycle fokus, scroll, input belum disimpan dan validasi tetap milik
form induk. Uji tahap arsitektur mencatat 19 lulus termasuk layout ID/EN,
harga diterima, pencarian grup dan lebar layar kecil dengan teks 2x.

FIFO dan gate asli tetap dipakai. Telemetri opt-in memisahkan antrian
di dalam proses, akses gate, kepemilikan executor, kedalaman saat masuk
dan penolakan karena generasi. Waktu dalam gate mencakup open/SQL dan
penutupan yang diperlukan. Callback akuisisi Checkout berasal dari
koordinator setelah cek generasi. Sekitar 400 ms tetap menjadi jeda
tampilan; status membedakan penyiapan keranjang, menunggu database/backup,
menyimpan masukan pembayaran, validasi, commit dan pemeriksaan hasil asal.
Penerimaan, opname, impor dan ekspor memakai indikator tertunda yang
hapus saat berakhir atau layar ditutup. Pembatalan/guard berfungsi segera.
Impor menyebut baris yang ditangani dan jumlah tersimpan berdasarkan
callback sesudah commit.

## F · Jalur data besar

Sesi layar Transfer Katalog menyimpan satu indeks dari sumber immutable,
header, urutan pemetaan dan aturan normalisasi yang relevan. Referensi
sumber berperan sebagai identitas sepanjang satu hasil decode; mengganti
sumber menghasilkan identitas baru. Posisi dan tanda duplikat memerlukan
lima byte per baris sumber. Peta kerja dibuang setelah indeks terbentuk.
Preview halaman berikut mematerialisasi paling banyak 100 baris, memeriksa
ulang otorisasi dan revisi SQL, serta membaca ulang status commit. Uji 10.000
baris memeriksa duplikat pada halaman pertama/terakhir, identitas input
yang berubah, pemetaan ulang dan rencana lama yang harus ditolak.

XLSX menulis satu baris XML lengkap per panggilan sink dengan koordinat
kolom yang dipakai ulang. Query, snapshot, urutan output, teks dan tipe
kolom tetap sama. CSV mempertahankan neutralisasi formula dan batas Web.
Pada Windows, preview halaman 100 dari sumber 50.000 baris mencatat median
258 ms saat indeks dibuat ulang dan 158 ms ketika indeks yang sama dipakai.
p95 tercatat 328 ms dan 202 ms dari 20 sampel tiap kondisi. Pada 10.000
baris, median 498 ms dan 444 ms. Metrik mencakup validasi SQL dan overhead
host. Urutan A/B bergantian, pada kandidat yang sama, sehingga isolasi
pengaruh indeks tidak bergantung pada refaktor lainnya. Uji tunggal
decoding 50.000 baris memerlukan 288 ms. Angka 5.000 baris memperlihatkan
noise host yang lebih besar. [Sampel katalog](evidence/m5163/host-catalog-preview.json).

Loyalitas memakai keyset yang sama dan halaman lanjutan 400 setelah
halaman pertama penuh (200), dengan kunci hari lokal integer. Penyimpanan
status tier dan invalidasi mengikuti model yang sudah ada. Skema baru
untuk cache tidak diperlukan.

## G · Penerimaan kandidat

Kandidat `0.5.16+77 / V84` dari
`29b39745f88a31989530d47627f4c39b1419f058` lulus gerbang implementasi,
Windows, Chromium dan ketiga perangkat fisik. Paket biasa
`com.example.kasir_app` dan paket Poco `com.example.kasir_app.skybee`
lulus pemeriksaan identitas, versi, signature dan alignment 16 KiB.
APK biasa tetap sebagai artefak build.
[Manifest APK integrasi](evidence/m5163/android-artifacts.json) ·
[APK biasa](evidence/m5163/ordinary-apk.json) ·
[APK Poco](evidence/m5163/standalone-apk.json).

### Pemasangan mandiri Poco F6

Pembaruan in-place +76 ke +77 dilakukan satu kali setelah penutupan.
Checkpoint terenkripsi cocok dengan sidik jari perangkat sebelum
pemasangan. Sertifikat, UID dan data historis dipertahankan. Startup
lulus di V84, dengan fakta yang sama, foreign keys valid dan
`quick_check` OK. Paket operasional biasa ikut diverifikasi.
[Bukti pemasangan](evidence/m5163/poco-rollout.json).

### Bukti Windows dan Chromium

Suite regresi terarah akhir lulus 67 uji. Uji tambahan koordinator
membuktikan callback akuisisi tidak dipanggil dan tidak ada SQL lama yang
masuk setelah pergantian generasi. Fixture histori 100.000 dan 250.000
penjualan lulus ekspektasi eksak penjualan, HPP, kasbon, pembayaran,
persediaan dan ledger. Masing-masing query memiliki satu pemanasan dan
lima sampel. Ringkasan bulanan membaca seluruh periode dan diukur terpisah
dari halaman detail. [100.000 penjualan](evidence/m5163/host-history-100000.json) ·
[250.000 penjualan](evidence/m5163/host-history-250000.json).

- Analisis lengkap bersih. Audit tahapan akhir mengenali 3.456 pesan ID/EN
  dan 27 metode bertipe, 1.889 referensi statis dan 31 keluarga dinamis
  langsung. Pemeriksaan checkout menambah tiga label untuk fase aktual.
  Pembangkitan dan audit memakai `flutter gen-l10n` lalu
  `python tools/audit_localization.py`.
- Uji perubahan jumlah memvalidasi fokus yang sama. Setelah header
  selesai dimuat, pembanding membangun ulang header sedangkan kandidat
  mempertahankan instansinya. Ini observasi widget terkontrol, tanpa
  klaim angka build/raster seluruh aplikasi.
- Uji XLSX berukuran 10.000 baris, 2 pemanasan dan 5 pengukuran, menghasilkan
  checksum XML yang sama. Median penulisan payload 7.773 ms pada baseline
  dan 1.235 ms pada kandidat, di proses Windows terpisah. RSS puncak
  proses sekitar 430 dan 432 MiB, termasuk runner, dekompresi dan parsing
  verifikasi. Sejumlah kondisi beban host tidak dikontrol.
- Uji loyalitas 1.200 transaksi menghasilkan 1.167 transaksi lunas
  dan 150 hari unik pada kedua sumber. Query plan menggunakan indeks
  pelanggan/waktu, alokasi pembayaran dan retur. Median berada sekitar
  7,3 ms pada kedua sumber. p95 tercatat 9,21 ms dan 10,12 ms. Selisih
  kurang dari 1 ms pada pengukuran host ini belum membuktikan percepatan.
  Halaman riwayat berkurang dari enam menjadi empat untuk fixture ini.
  [Data mentah XLSX dan loyalitas](evidence/m5163/host-large-workloads.json).
- Chromium dengan profil terisolasi lulus checkout dan reload draf, indeks
  impor 5.000 baris dengan 99 baris tercatat dan receipt retry, lokalisasi
  ID/EN, serta restore arsip dan pembacaan hasil pajak/periode. Uji
  gabungan awal berbagi pengelolaan fixture IndexedDB pada satu bootstrap
  dan gagal membuka PIN setelah reload. Uji ulang memakai tiga entrypoint
  mandiri dengan profil baru. [Checkout](evidence/m5163/chromium-checkout.json) ·
  [Pratinjau](evidence/m5163/chromium-staging.json) ·
  [Arsip](evidence/m5163/chromium-archive.json).

### Profil perangkat dan ambang kinerja

| Perangkat | Barcode p95, ms | Quick p95, ms | Scoped p95, ms | Checkout p95, ms | Feedback p95, ms (n) |
| --- | ---: | ---: | ---: | ---: | ---: |
| DV8910 / AX810 / DV8947-KIX | 410,736 | 404,596 | 383,341 | 673,079 | 194,211 (20) |
| Realme C11 | 473,640 | 453,167 | 429,731 | 793,884 | 191,046 (20) |
| Poco F6 | 147,483 | 119,465 | 91,102 | 294,684 | 172,628 (2) |

Profil SQLCipher memakai 10.001 SKU, satu promo aktif, query Global
`kopi`, dua pemanasan dan 20 operasi utama per jenis. p95 memakai
nearest rank. Belum cukup sampel untuk p99. Umpan balik mengukur
skeleton rute Global pertama yang sungguh tampil. Maksimum Poco di atas
merupakan observasi kedua dari dua. Replay Poco merekam sembilan
observasi umpan balik dengan maksimum 189,318 ms.
Gerbang p95 untuk barcode, Quick dan Scoped adalah 1.000 ms di ARM32
dan 800 ms di Poco. Checkout dan penerimaan memakai 1.200 dan 1.000 ms.
Umpan balik memakai 200 ms di kedua kelas perangkat. Seluruh metrik
profil di tabel lulus. Sasaran aspiratif belum tercapai untuk DV8910 dan
Realme C11. Pada putaran Poco di tabel, Scoped dan checkout mencapai
sasaran aspiratif.

DV8910 memperlihatkan satu maksimum checkout 1.200,019 ms dan p95
673,079 ms pada putaran gabungan. SQL Global dan antre lease dapat memiliki distribusi berbeda antar putaran. Replay
isolasi beban yang sama menghasilkan p95 barcode/Quick/Scoped/checkout
360,081/341,219/321,710/576,109 ms dan maksimum checkout 590,833 ms.
P95 checkout pembanding +76 adalah 576,023 ms. Putaran pertama dipertahankan
dalam evidence. Replay tidak mengulang pergeseran tail putaran gabungan.

Hasil debug dipakai untuk memeriksa JIT, UI dan domain. Angka skeleton
JIT ditampilkan di evidence dan tidak digunakan sebagai perbandingan
gate profile. Pengukuran antre/eksekusi/penghitung lain disimpan per operasi;
p95 fase tidak dijumlah. [DV8910](evidence/m5163/native-dv-profile.json) ·
[Realme C11](evidence/m5163/native-realme-profile.json) ·
[Poco F6](evidence/m5163/native-poco-profile.json).

### Penerimaan barang ketika Global aktif

| Perangkat | p50, ms | p95, ms | Maksimum, ms |
| --- | ---: | ---: | ---: |
| DV8910 | 462,901 | 472,778 | 476,008 |
| Realme C11 | 626,460 | 637,439 | 637,968 |
| Poco F6 | 246,891 | 297,774 | 298,366 |

Masing-masing baris memakai dua pemanasan dan 20 transaksi yang diukur.
Pencatatan memakai `ReceiptDraftService` melalui fasad. Oracle memeriksa
identitas penerimaan, stok akhir 30, HPP Rp4.000 per unit dan integritas
SQLCipher. Seluruh p95 penerimaan lulus.
[DV8910](evidence/m5163/receiving-dv-profile.json) ·
[Realme C11](evidence/m5163/receiving-realme-profile.json) ·
[Poco F6](evidence/m5163/receiving-poco-profile.json).

### Penerimaan skala di perangkat

| Perangkat | Android/ABI | Staging 10.000, ekspor, opname dan loyalitas | Median selesai XLSX 5.000 baris, ms | Loyalitas 1.200 transaksi p95, ms |
| --- | --- | --- | ---: | ---: |
| DV8910 / AX810 / DV8947-KIX | Android 11 / ARM32 | Lulus | 1.520,0 | 200,5 |
| Realme C11 | Android 11 / ARM32 | Lulus | 3.127,4 | 183,6 |
| Poco F6 | Android 16 / ARM64 | Lulus | 989,4 | 217,3 |

Ketiga perangkat menjalankan suite tambahan pada profile. XLSX memiliki
dua pemanasan dan tiga sampel dan menghasilkan hash lembar yang sama
di ketiga perangkat. Loyalitas memiliki 20 sampel dan merekonsiliasi
1.167 penjualan lunas serta 150 hari unik. Selain staging, suite mencakup
hasil XLSX/CSV, kegagalan I/O, pembatalan, penolakan akses dan opname
ID/EN. Percobaan awal Poco mencapai timeout watchdog 30 detik pada
empat kasus ekspor. Suite yang diperiksa ulang mengisolasi setup dan
memakai watchdog kasus lima menit. Ambang benchmark utama tetap sama.
[DV8910](evidence/m5163/scale-dv-profile.json) ·
[Realme C11](evidence/m5163/scale-realme-profile.json) ·
[Poco F6](evidence/m5163/scale-poco-profile.json) ·
[Percobaan awal](evidence/m5163/scale-initial-poco-profile.json).

Ketiga perangkat menyelesaikan kampanye dasar debug dan profile
dengan dua restart fixture yang disengaja. Uji fisik terarah memeriksa
checkout ulang, lease saat backup, review harga, impor yang bertabrakan
dengan checkout, restore Aman/Sederhana serta transaksi setelah restore.
Runner tidak mencatat crash atau ANR pada proses yang diuji. Drive dan
tujuan keluaran yang disimulasikan dilaporkan sesuai cakupan fixture.
Verifikasi perangkat keras lebih luas dan soak rilis berada di M5.16.4.

### Reproduksi

`tools/test_android.ps1 -PrepareOnly` membuat satu APK paket integrasi
untuk `integration_test/m5163_native_test.dart`. Flag fixture
`KASIR_FIXTURE_BACKGROUND_PAUSED`, `KASIR_M511_SEARCH_TRACE`,
`KASIR_M5163_MEASURE`, `KASIR_M59_CHECKOUT_OVERLAP`,
`KASIR_M5162_REFINEMENT_UI`, `KASIR_M5162_CASHIER_UI`,
`KASIR_M5162_BACKUP` dan `KASIR_M5162_SNAPSHOT_REVIEW` bernilai `true`.
Tetapkan nonce `SKYBEE_INTEGRITY_FIXTURE` sepuluh digit yang baru untuk
setiap kampanye. Gunakan `tools/run_m510_android.py` dengan
`--require-inactive-protected --retain-candidate`, versi 77 dan marker
`M5163_NATIVE_RESULT`, serta kedua marker restart
`M5162_INTERRUPT_BEFORE_COMMIT` dan `M5162_INTERRUPT_AFTER_COMMIT`.
Mode profile terpisah memakai `integration_test/m5162_checkout_performance_test.dart`
dengan `KASIR_M5163_RECEIVING=true` untuk menerima barang dengan Global
Search aktif. Marker hasil `M5163_RECEIVING` memuat 20 sampel.

Uji host XLSX dan loyalitas menggunakan
`flutter test --dart-define=KASIR_M5163_BENCHMARK=true test/m5163_large_data_benchmark_test.dart`.
Benchmark preview memakai flag sama di
`test/m5163_catalog_staging_test.dart`. Benchmark histori penuh memakai
`flutter test --dart-define=KASIR_PERFORMANCE_FIXTURE=true test/m4_performance_test.dart`.
Aset APK, backup terenkripsi dan log mentah bertahan di direktori build
lokal. Evidence Git hanya memuat hasil sintetis dan identitas artefak.
