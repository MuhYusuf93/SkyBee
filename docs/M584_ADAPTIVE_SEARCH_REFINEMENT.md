# M5.8.4 · Adaptive Search Refinement · CLOSED — ACCEPTED BY OWNER

## Keputusan penerimaan Pemilik · 2 Januari 2027

Kandidat final 0.5.17+98 / V95 memakai runtime P8 1792d9a60e57df7916797c08ae4b7e7507355fbd.
Penerimaan fungsional lulus pada tiga perangkat. Quick Gudang 40/40, Quick Kasir 39/40 numerik, Deep Kasir 40/40 dan commit 6/6. Empat kondisi diterima Pemilik secara khusus. P7/P8 menuntaskan 8/8 putaran. Finalisasi memakai 0 putaran dan 0 benchmark ulang. Kebijakan kinerja bertingkat dan baseline +93 tetap menjadi
pembanding. Penerimaan ini khusus M5.8.4 dan angka yang tercantum.

| Kondisi | Baseline / batas asli (ms) | P95 +98 (ms) | Selisih | Penerimaan |
|---|---|---:|---|---|
| Realme Quick Kasir xabun, 10.002 SKU | Batas 1.800 | 1.854,576 | +54,576 ms (+3,03%) dari batas | ACCEPTED BY OWNER · pengecualian absolut |
| Poco scan, 500 SKU | +93 128,460, batas +10% 141,306, toleransi P6 156,472 | 150,354 | +21,894 ms (+17,04%) dari +93 | ACCEPTED BY OWNER · toleransi P6 |
| Poco scan, 10.002 SKU | +93 140,680, batas +10% 154,748 | 164,893 | +24,213 ms (+17,21%) dari +93 | ACCEPTED BY OWNER · toleransi khusus |
| DV8910 scan, 10.002 SKU | +93 235,446, batas +10% 258,991, toleransi P6 259,659 | 261,714 | +26,268 ms (+11,16%) dari +93, +2,055 ms dari toleransi P6 | ACCEPTED BY OWNER · menggantikan toleransi P6 pada kondisi ini |

Gerbang numerik pada empat baris tersebut tetap terlampaui. Tiga scan
lain lulus numerik, yaitu Realme 500 dan 10.002 serta DV8910 500.
Scan dan commit 5.000 SKU Realme dan DV tanpa pasangan +93. P8 memakai
kampanye lengkap pengganti pada Realme setelah gangguan USB. Bukti +96
kamera fisik Poco, pengujian host, UI, backup/restore, Chromium dan
hasil integritas ketiga perangkat digunakan kembali sesuai cakupannya.
[Benchmark P8 dan sampel](evidence/m584/targeted8/BENCHMARK.md).

APK mandiri 3c3f2b9165047f0fde68610c0b29d34f9e220e26a782c5577a061603e07c96f1, sertifikat 002029d011716641cfb6c8490df92d309920c38be4150770ed14423dd37fcd4c. Build debug melalui
launcher .skybee dengan audit startup yang sudah ada. Disimpan lokal
T1 dalam arsip APK. [Verifikasi APK](evidence/m584/closure/skybee-apk.json).

Poco F6 menyelesaikan pemasangan in-place, migrasi dan pemeriksaan singkat Kasir serta Gudang.
Integrasi kandidat ke main melalui fast-forward 5060cd1368b8aca275d296cc40e1e912592b5878.
Identitas APK terpasang, penandatangan dan UID Android user 0 cocok.
Checkpoint lokal terenkripsi mencakup 187 berkas.
Seluruh hash snapshot cocok dan pembacaan balik DPAPI berhasil. Cadangan
mencakup SQLCipher, berkas kunci, pengaturan dan APK +93 terverifikasi.
Artefak privat tetap di penyimpanan lokal yang dibatasi akun Windows.
Prosedur pemulihan memakai checkpoint pra-migrasi sesuai otorisasi terpisah.

Peluncur menjalankan migrasi normal V94→V95. Audit membandingkan data
lama pada 265 tabel. quick_check menghasilkan
ok, foreign_key_check kosong dan Kasir tampil. Sebanyak
61 berkas aplikasi persisten cocok, termasuk
pengaturan dan berkas kunci. Penanda ProfileInstaller dan dua sidecar WorkManager
diperbarui saat startup. Metadata foto dan berkas foto bernilai nol
sebelum dan sesudah pada instalasi ini. Cakupan dengan foto tetap memakai
bukti fixture tiga perangkat. [Bukti pemasangan](evidence/m584/closure/poco-rollout.json).

Pemilik mengamati saran SKU di Poco melalui akses yang sudah berlaku.
Pilihan Terakhir dikelola terlihat pada hierarki UI perangkat.
 M5.18 memerlukan instruksi terpisah dan belum dimulai.
Bagian di bawah mencatat keadaan sebelum keputusan penerimaan ini.

## Putaran khusus Quick Gudang · 2 Januari 2027

Mandat baru mengizinkan maksimal dua putaran khusus sesudah
`e3ecf7676d5b82c02dc2c8d11374a19c84ac4c55` di cabang
`m584-adaptive-search`. Tidak ada perubahan kebijakan umum atau
dispensasi baru. Rilis +93/V94 di remote main `74dead2c4ab62bd29ff2607e89b6ea96d47bb03a`,
P6 +94/V94 `4053a3be031a3688844519100d0208204fce8e84`,
+96/V95 `d03c0129e384897e1de688c03b682148686ad9a0` dan
harness `8ea9f74afb2cc49aa4cf4047bb407afcf317af0c` dipertahankan.
Hash lokal APK profile +96 cocok dengan [manifest](evidence/m584/managed/builds.json)
`1fa90bb2de9c465ca0beda45a0f05318d95feab14365e07663913ead7ae4c131`.
Checkout main lokal terpisah berada di +92/V93 saat pemeriksaan awal.
Tidak ada tabrakan dengan V95.

### Diagnosis dan ledger P7

Masalah menengah pada pembacaan SQL. InventoryProvider membatalkan
permintaan lama, menyalin cakupan katalog, lalu menjalankan pencarian
adaptif 12 saran. Profil lite, balanced dan enhanced memakai debounce
300/220/150 ms serta anggaran typo 100/240/450. InventoryService memeriksa
akses sebelum kueri, memperkaya halaman terpilih dengan stok, label dan
alternatif kelompok, lalu memeriksa hari dan generasi basis data.
Waktu UI mencakup render hingga hasil pertama dapat disentuh.
Pada +96, median lease aktif sabun/xabun di 10.002 SKU yaitu 518/796 ms
pada Poco, 3116/5230 pada Realme dan 2685/4290 pada DV. Antrean dan
gerbang jauh lebih kecil. Lease juga memuat pekerjaan selain SQL.

[Plan awal](evidence/m584/targeted/before-plans.json) dan
[perbandingan dalam satu fixture](evidence/m584/targeted/diff-plans.json)
memisahkan jalur penuh, shortlist, gabungan ID dan hasil terverifikasi.
Windows FFI, 10.002 produk aktif, n=1 per pernyataan, anggaran 100.
Sebelumnya pencarian memakai products_selection_price untuk is_deleted
dan mengevaluasi ekspresi relevansi dalam cakupan lebar. Pada fixture
ini shortlist sabun/xabun berisi 3/2 ID dan gabungan ID juga 3/2,
dengan satu hasil sah masing-masing. Waktu penuh vs P7 dalam probe
berpasangan 44,257→34,103 ms dan 51,192→34,439 ms. Angka host hanya
diagnostik. Saran s dan sa berpotensi mengumpulkan 2.002 ID per kueri
dan tidak dialihkan ke jalur baru.

P7 `bec2185`, 0.5.17+97/V95, mengubah hanya SQL saran di
[warehouse_query.dart](../lib/features/inventory/application/warehouse_query.dart)
dan identitas build. Hipotesisnya adalah menghindari skor lengkap bagi
produk yang mustahil cocok. Shortlist aktif mempertahankan urutan nama
biner dan ID serta batas profil. activeWordIds dari jalur P6 menghimpun
semua kemungkinan kecocokan normal dan shortlist melalui UNION. Huruf
berurutan diperlukan untuk kecocokan biasa pada nama dan alias.
Kode, kategori, satuan pembelian dan semua anggota kelompok diperiksa
melalui sumber tersendiri. CROSS JOIN mengambil produk per ID melalui
indeks primer. Skor penuh tetap menentukan kecocokan, urutan dan LIMIT.
Tidak ada aliran daftar ID ke Dart, indeks, cache, perubahan matcher
bersama, skema, debounce, hak akses, protokol atau jalur tulis.
Kueri selain satu kata ASCII 4–18 dengan shortlist aktif, arsip, filter,
selection, daftar utama serta keyset tetap pada jalur awal.

Uji diferensial tambahan `651f076` membandingkan seluruh kolom terurut
dengan cabang skor penuh pada basis data yang sama. Fixture 96 SKU
meliputi hasil melebihi halaman, stok dan arsip, kode xabun persis,
barcode nol awal, SKU, label, alias, kategori, kelompok, varian, satuan
pembelian, kata majemuk dan batas typo 0/3/100. Risiko data padat tetap
ada karena semua kandidat normal wajib lolos prapenyaringan.
Suite host 90 lulus dan dua dilewati. Dua uji plan/diferensial lulus
sesudah perapian. Angka antarsuite bertumpang tindih.

### Pengukuran P7 dan keputusan

[Hasil +97](evidence/m584/targeted/BENCHMARK.md) · [APK](evidence/m584/targeted/builds.json).
Probe UI n=4 di 10.002 SKU mengindikasikan xabun di bawah batas,
tetapi n=30 menunjukkan dua kegagalan. Gudang 38/40, Kasir 80/80.
Sabun lulus di ketiganya. Pada Realme dan DV, xabun mencapai 1828,798
dan 1863,875 ms dengan median lease aktif 1395,07 dan 1431,28 ms.
Poco 500 scan 143,405 ms ACCEPTED BY OWNER. DV 10.002 scan 273,467 ms
FAIL. Realme 5000 scan 389,470 ms, turun 38,582 ms dari +96 yang
sebelumnya naik 62,386 ms terhadap P6. Tanpa pasangan +93.
Keputusan setelah P7 adalah mempertahankan prapenyaringan dan menggunakan
satu putaran tersisa untuk mencegah penghitungan berulang pada shortlist.
Uji UI terpisah +97 hanya dijalankan pada Poco. Realme dan DV beralih
ke fixture UI kandidat akhir. Kegagalan scan tidak menjadi dasar P8.

### Ledger P8

[Plan P8](evidence/m584/targeted8/diff-plans.json) · [APK](evidence/m584/targeted8/builds.json).
Pada P7, EXPLAIN host untuk xabun menampilkan tiga cabang SCAN p terkait
shortlist, termasuk LIST SUBQUERY berulang. Ini indikasi kerja berulang
dalam plan host, bukan pengukuran berapa kali SQLCipher mengeksekusinya.
P8 `1792d9a`, 0.5.17+98/V95, hanya mengubah kueri saran yang sama.
UNION ALL dan MAX per ID membawa izin koreksi dari shortlist yang telah
diurutkan dan dibatasi sekali. Kecocokan normal tidak bergantung pada
izin tersebut. LIMIT -1 OFFSET 0 membatasi penggabungan subkueri oleh
planner tanpa membatasi jumlah baris. Satu cabang membaca produk untuk
shortlist, lalu pencarian per ID dan pemindaian hasil skor. Dalam probe
FFI n=1 pada proses P8, sabun penuh/P8 68,683/23,090 ms dan xabun
78,113/22,859 ms. Dua pengujian diferensial lulus kembali. Risiko
tambahan ialah pengelompokan sementara pada cakupan padat. Tidak ada
perubahan Kasir, Deep, kamera, `updated_at`, timestamp Gudang atau migrasi.

### Pengukuran akhir dan keputusan

**OPEN, pertahankan P8.** Anggaran tambahan 2/2 dan kumulatif 8/8
terpakai. Tidak ada putaran lanjutan. Dengan P7 dua kondisi Gudang masih
gagal. P8 memenuhi seluruh 40 batas termasuk 500 dan 5000, tanpa memotong
kandidat atau mengubah fitur. Pada 10.002 SKU, sa Realme 1518,952 ms
masih di atas sasaran ideal 1500 namun di bawah batas 1800.
[Penerimaan +98, tabel lengkap](evidence/m584/targeted8/BENCHMARK.md)
memuat median/p95, selisih, n, timeout, profil, beban, suhu mentah,
lease, frame dan RSS. Kondisi sistem tidak identik antarrun. Hasil
Kasir dan scan dapat bervariasi tanpa perubahan kode jalur tersebut.
Tidak menggabungkan nilai terbaik dari beberapa build.

| Gudang 10.002 SKU | +96 median/p95 ms | P7 p95 | P8 median/p95 ms | Δ p95 P8 dari +96 |
|---|---:|---:|---:|---:|
| Poco xabun | 1150,577/1179,054 | 671,967 | 538,498/546,646 | −632,408 (−53,64%) |
| Realme sabun | 3505,595/3778,135 | 1556,092 | 1023,795/1053,220 | −2724,915 (−72,12%) |
| Realme xabun | 5614,388/5770,142 | 1828,798 | 1024,344/1067,676 | −4702,466 (−81,50%) |
| DV sabun | 3057,770/3175,759 | 1659,107 | 1007,144/1025,918 | −2149,841 (−67,70%) |
| DV xabun | 4654,703/4863,780 | 1863,875 | 1005,701/1043,654 | −3820,126 (−78,54%) |

Lease aktif median xabun Poco/Realme/DV turun menjadi 158,87/648,64/628,00
ms. Probe layanan xabun n=6 tanpa ranking satu huruf 103,297/639,184/575,850
ms p95. P6 hanya pembanding layanan. Waktu UI Quick diukur dari input
terakhir sampai baris bisa disentuh termasuk debounce. Satu pemanasan dan
30 sampel per kondisi. Deep sampai hasil terlihat. Probe facet kumulatif
serta riwayat padat tidak mengukur p95 konkurensi. Tidak ada optimasi facet.

| Perangkat | Quick Gudang | Quick/Deep Kasir | Scan 500 | Scan 10.002 | Commit berpasangan |
|---|---:|---:|---|---|---:|
| [Poco F6](evidence/m584/targeted8/poco-accept.json) | 10/10 | 20/20 | ACCEPTED BY OWNER | FAIL | 2/2 |
| [Realme C11](evidence/m584/targeted8/realme-accept.json) | 15/15 | 29/30 | PASS | PASS | 2/2 |
| [DV8910](evidence/m584/targeted8/dv-accept.json) | 15/15 | 30/30 | PASS | FAIL | 2/2 |

- Quick Kasir Realme xabun stress 1854,576 ms, 54,576 ms di atas batas.
  P7 1791,911 ms tidak menggantikan hasil ini.
- Poco scan 500 150,354 ms terhadap 128,460 ms (+17,04%) berada dalam
  pengecualian sampai 156,472 ms. Pada 10.002, 164,893 terhadap 140,680
  (+24,213 ms, +17,21%) tidak termasuk pengecualian.
- DV scan 10.002 261,714 terhadap 235,446 (+26,268 ms, +11,16%),
  melampaui pengecualian 259,659 sebesar 2,055 ms. Realme 5000 scan
  366,508 ms. Tanpa baseline +93 pada 5000, scan dan commit kedua
  perangkat terbatas tidak dinilai relatif.
- Tiga kegagalan di atas membutuhkan keputusan Pemilik. Tidak ada
  dispensasi otomatis. Tidak ada merge main, checkpoint pemasangan,
  pembaruan mandiri, publikasi Play atau deploy Web. Poco tetap
  +93/V94. M5.18 ditunda.

### Isolasi dan kepatuhan UI/UX P8

Runner profile memakai tools/test_android.ps1 PrepareOnly, paket
com.example.kasir_app.integration in-place dan APK benchmark
`d28da39d143edd4ed7721dd39519d7f671edcc2f8856efe589c1f284f92402bf`.
Fixture dan metodologi sama seperti +96. [Realme terputus](evidence/m584/targeted8/realme-interrupted.json)
setelah 180 baris Kasir dan 131 Gudang tercatat pada tier 500. Sembilan
timeout baca PID, koneksi USB dipulihkan Pemilik, UID dan berkas awal
cocok. Hasil parsial tidak dipakai untuk penerimaan. Satu pengulangan
lengkap pada APK identik memakai seluruh sampel baru. Tidak ada pengulangan
untuk mencari nilai lulus. DV8910 / AX810 / DV8947-KIX Android 11
menggunakan Wi-Fi 192.168.0.113:5555. Onvifer tidak aktif sebelum/sesudah,
tanpa penghentian atau relaunch. DV masuk Dreaming sebelum blok pengukuran
diagnostik P7. Stay-awake sementara 0→7→0 dibaca ulang. Fase penerimaan
dimulai Awake tanpa perubahan daya.

Uji host P8 91 lulus dan dua dilewati. Format dan analyze bersih.
[Chromium](evidence/m584/targeted8/chromium.json) lokal dan release biasa
lulus. Tujuh APK unik P7/P8 dicocokkan dengan hash, sertifikat, ABI,
alignment 16 KiB, katalog dan salinan lokal T1. Tidak mengubah Dropbox
atau MEGA. [Kamera fisik +96](evidence/m584/managed/poco-camera2.json)
tetap sah karena tidak ada perubahan scanner, izin, resolver atau keranjang.
[Tulis +96](evidence/m584/managed/writes.json) tetap relevan karena skema
dan transaksi tidak berubah. Printer, Drive, soak dan TalkBack fisik
tidak diulang. TalkBack tetap DEFERRED.

Pada dua kampanye lengkap masing-masing terdapat 1.200 baris Gudang dan
1.440 Kasir, tanpa timeout pengukuran atau ANR terdeteksi. Di Realme
5/30 pengamatan Quick Kasir xabun stress P8 melebihi 1800 ms. Korpus
tiap tier 13/13 positif posisi pertama dan 0/4 negatif. PRAGMA quick_check
dan foreign_key_check lulus. UID dan sidik jari berkas awal cocok,
termasuk paket biasa dan mandiri pada Poco. Realme dan DV tidak melaporkan
paket terlindungi terpasang. Satu [percobaan UI Realme](evidence/m584/targeted8/realme-interruptedUI.json)
juga terputus sebelum pengukuran foto. Sesudah tersambung otomatis,
fixture UI identik lulus tanpa mengulang benchmark.

Ketiga perangkat P8 lulus urutan Terakhir dikelola dua arah, kontrol
Deep, s→mi→s, penyegaran saat penerimaan, pemilihan SKU, migrasi SQLCipher
V94→V95 dan round-trip Backup Aman/Restore Aman. Thumbnail dingin/hangat
6/6 lulus pada 32 SKU dengan 30 foto sintetis. Layar aktual ID Emerald
gelap pada potret dan lanskap, uji widget ID/EN 320 px teks 2×. Tidak
ada perubahan tata letak atau warna, kombinasi palet lain tidak diulang.

- [poco · PASS](evidence/m584/targeted8/poco-ui.json) · [gudang-terbaru](evidence/m584/targeted8/poco-gudang-terbaru.png) · [kasir-kata-mirip](evidence/m584/targeted8/poco-kasir-kata-mirip.png) · [kasir-satu-huruf](evidence/m584/targeted8/poco-kasir-satu-huruf.png) · [pengaturan-koreksi](evidence/m584/targeted8/poco-pengaturan-koreksi.png)
- [realme · PASS](evidence/m584/targeted8/realme-ui.json) · [gudang-terbaru](evidence/m584/targeted8/realme-gudang-terbaru.png) · [kasir-kata-mirip](evidence/m584/targeted8/realme-kasir-kata-mirip.png) · [kasir-satu-huruf](evidence/m584/targeted8/realme-kasir-satu-huruf.png) · [pengaturan-koreksi](evidence/m584/targeted8/realme-pengaturan-koreksi.png)
- [dv · PASS](evidence/m584/targeted8/dv-ui.json) · [gudang-terbaru](evidence/m584/targeted8/dv-gudang-terbaru.png) · [kasir-kata-mirip](evidence/m584/targeted8/dv-kasir-kata-mirip.png) · [kasir-satu-huruf](evidence/m584/targeted8/dv-kasir-satu-huruf.png) · [pengaturan-koreksi](evidence/m584/targeted8/dv-pengaturan-koreksi.png)

## Finalisasi kontrak Gudang dan kamera · 2 Januari 2027

**OPEN.** Bagian ini menggantikan keputusan P6 yang terdahulu, tanpa
mengubah hasil historis. Cabang `m584-adaptive-search`, dasar main
`74dead2c4ab62bd29ff2607e89b6ea96d47bb03a` (+93/V94), runtime P6
`4053a3b` (+94/V94), audit awal cabang `47457b78be49621273661734533ff4d96806abef`.
V94 adalah versi tertinggi kedua garis saat pemeriksaan. Kandidat antara
+95/V95 `2ffcfc9` menambah pengelolaan. Runtime +96/V95 `d03c012`
mencakup revisi pilihan urutan Pemilik. Sumber uji akhir `8ea9f74`
mempersempit pencari widget ke rute Gudang. Nama versi 0.5.17.
Tidak ada optimasi tambahan, 6/6 terpakai. M5.18 tetap ditunda.
Tidak ada merge main, deploy Web, publikasi Play atau pembaruan mandiri.
Poco F6 tetap +93/V94. Checkpoint pemasangan belum diperlukan.

### Kontrak dan sumber waktu

| Aktivitas | Keputusan per SKU dan jalur |
|---|---|
| Buat barang termasuk stok awal, impor, ukuran dan kelompok | Ya dalam INSERT InventoryService saat pembuatan berhasil. |
| Edit nama, kode, harga, kategori, rak, supplier, atribut, alias manual, satuan | Bandingkan nilai master, himpunan alias ternormalisasi dan perubahan relasi/satuan. Bila berubah, tulis waktu dalam transaksi edit yang sama. |
| Foto, konfigurasi pelacakan, penetapan kelompok, edit massal | ProductPhotoService membandingkan konten, StockTrackingService mengikuti perubahan konfigurasi, ProductGroupService hanya baris yang berubah. |
| Penerimaan langsung atau dokumen diposting, koreksi, opname, retur supplier, pembalikan Gudang, susut dan penilaian stok | Jalur tulis stok Gudang dan pembaruan referensi penerimaan memakai jam host. Berlaku pula jika perintah melalui klien yang sudah didukung. |
| Arsip, pulihkan, undo | Ya bila status atau harga benar-benar berubah. Filter arsip tetap berlaku. |
| Penjualan, pengurangan stok Kasir, retur penjualan, refund | Tidak. Transaksi Kasir tetap dapat menulis stok dan updated_at serta merevisi popularitas. |
| Lihat, cari, draf, simpan identik, rollback, retry tanpa efek, alias otomatis, efek master tak langsung, cache, migrasi dan restore | Tidak membuat waktu baru. Restore memulihkan nilai sumber. |

V95 menambahkan satu INTEGER nullable nonnegatif dalam milidetik jam toko.
Tidak ada rekonstruksi dari waktu pembuatan, mutasi umum, penjualan atau ID.
Ledger lama tidak mencakup seluruh edit master. Validasi garis skema dan
cadangan membedakan V94 dari V95 dan menolak nilai tidak sah.
Tidak ada hak akses, akun, statistik baru atau perubahan protokol LAN.

Untuk satu huruf ASCII manual, Quick Gudang lokal menyaring kecocokan sah,
mendahulukan kode persis, lalu waktu terbaru, relevansi, nama dan ID.
Contoh untuk s, Sikat Gigi diedit 10.15, Susu diterima 09.00 dan Saus dibuat
08.00 tampil sebelum Sabun tanpa riwayat. Penjualan dan retur Sabun 10.30
tidak mengubahnya. Penerimaan Sabun berikutnya mengangkat Sabun.
Dua huruf mengikuti relevansi. Fuzzy 4–18, Kasir, Favorit dan Paling laku
tetap pada kontraknya.

Revisi terakhir Pemilik mengganti Terakhir diubah di slot lama
`WarehouseSort.modified`, mempertahankan nama internal dan ordinal.
Pilihan ID adalah Prioritas stok (bawaan), Nama, Terakhir dikelola dan
Paling laku. Label EN opsi ketiga **Last managed**. Enter mengikuti
pilihan daftar. Katalog, kelompok dan Deep lokal ketika opsi ketiga aktif
memakai indikator waktu kosong, waktu, nama dan ID sebelum LIMIT dengan
keyset searah. Nilai NULL selalu terakhir. Kelompok mengikuti SKU terbaik
yang lolos filter, kelompok kosong tidak diberi waktu. Dalam saran, sesama
NULL kembali ke relevansi. Urutan eksplisit tidak membaca updated_at.
[EXPLAIN Windows](evidence/m584/managed/plans.json) menunjukkan akses
products_selection_price dengan filter is_deleted dan B-tree sementara
untuk urutan. Tidak ada JOIN statistik pada ranking waktu, indeks tambahan
atau agregasi histori. Indeks lama tetap dipertahankan untuk kompatibilitas.

### Biaya tulis dan uji host

[Probe Windows](evidence/m584/managed/writes.json) memakai service kandidat
pada dua basis data FFI V94 dan V95, satu pemanasan, n=30 berpasangan,
urutan bergantian. Durasi operasi termasuk commit, tanpa pembacaan detail
pembanding. Bukan benchmark SQLCipher Android atau pembanding binary +93.
Edit nyata dapat menambah satu UPDATE pada transaksi yang sama.

| Operasi | V94 median/p95 ms | V95 median/p95 ms | Δ p95 ms |
|---|---:|---:|---:|
| Buat | 12.706/13.978 | 12.633/15.286 | +1.308 (+9.36%) |
| Edit harga | 13.204/14.789 | 13.498/16.809 | +2.020 (+13.66%) |
| Simpan identik | 12.051/13.970 | 12.421/14.517 | +0.547 (+3.92%) |
| Terima | 14.999/17.238 | 15.061/17.127 | −0.111 (−0.64%) |

Regresi Windows 251 lulus, 2 dilewati. Uji terarah Gudang, Deep dan fakta
portabel 20 lulus. Lineage dan Gudang setelah perapian 17 lulus.
Angka antar-suite bertumpang tindih. Uji host mencakup alias, rollback,
arsip/undo, retry penerimaan, koreksi, checkout dan retur parsial, cache,
kunci akses, tautan supplier, satuan, stok, filter dan LAN. Uji 35 kecocokan
dengan timestamp sama dan kosong, kode s persis, Kopi tidak cocok, s→sa→s,
halaman empat SKU, kelompok serta Deep lintas halaman dua arah.
Matriks aktivitas juga memuat hasil audit jalur bersama. Tidak setiap
variasi mempunyai assertion waktu tersendiri.
[Chromium lokal](evidence/m584/managed/chromium.json) lulus dengan V95,
termasuk urutan sesudah penerimaan. Tidak ada perubahan protokol jaringan.
Build release biasa berhasil setelah regenerasi daftar plugin melalui
build standar. Percobaan --no-pub pertama merujuk plugin integration_test.

### Kamera Poco F6

Percobaan pertama +96 dihentikan sebelum instalasi karena proses mandiri
masih aktif. Sesudah izin eksplisit satu kali, proses mandiri dihentikan
tanpa menghapus data. [Bukti kamera fisik](evidence/m584/managed/poco-camera2.json)
lulus pada paket integrasi. Pemilik mengarahkan kamera ke QR label SBP1
dengan UUID aktual fixture. Tombol konfirmasi menghasilkan Minyak Sania ×1
dan nonaktif setelah dipakai. Setelah tampilan PC berganti, ketukan pada
**Pindai lagi** menghapus hasil lama. Code 128 `00058401` terbaca utuh
dan menghasilkan Sabun ×1. Ketukan BackButton yang dapat disentuh
mengembalikan fokus alur Kasir. Keranjang tepat dua ID, masing-masing
satu, tanpa penambahan ganda. Tidak ada injeksi kode, Navigator pengganti,
tangkapan kamera atau pembacaan galeri pribadi.

Kegagalan menemukan tombol kembali pada harness lama teratasi dengan
pencari widget aktual. QR sekarang mengikuti ID produk saat runtime.
Keluhan tombol tidak dapat ditekan tidak terulang setelah hasil siap.
Kontrol dinonaktifkan saat busy. Penyebab persis percobaan lama belum
terbukti. Tidak ada perubahan resolver atau scanner produksi. Adapter,
izin, pause/rearm, hasil usang, kegagalan, tampilan ID/EN 320 px teks 2×
dan system back diuji otomatis. Uji fisik hanya pada Poco.

### Gerbang perangkat +96

[Median, p95, perubahan, n, timeout, lease, facet, RSS dan frame](evidence/m584/managed/BENCHMARK.md)
· [Identitas, SHA-256, signer, ABI dan alignment](evidence/m584/managed/builds.json).
Tiga fixture profile SQLCipher diinstal in-place melalui guard PrepareOnly
dan runner ADB. T1 lokal dicocokkan dengan katalog, tanpa mengubah arsip
cloud. APK biasa release diverifikasi terpisah tanpa dipasang.
Uji +95 awal di Realme dan DV berhenti sesudah blok Kasir 500 karena
pencari field menangkap layar lama saat transisi. Bukti parsial disimpan
terpisah sebagai *-bench.json. APK full sebelum koreksi tidak dipakai.

| Perangkat | Quick/Deep Kasir | Quick Gudang | Scan berpasangan | Commit berpasangan |
|---|---:|---:|---:|---:|
| Poco F6 | 20/20 | 9/10 | 1/2 | 2/2 |
| Realme C11 | 29/30 | 13/15 | 2/2 | 2/2 |
| DV8910 / AX810 / DV8947-KIX Android 11 | 30/30 | 13/15 | 2/2 | 2/2 |

Keputusan Pemilik untuk P6 berlaku hanya pada dua scan. P6 Poco
500 (156,472 ms vs 128,460) dan DV 10002 (259,659 vs 235,446)
**ACCEPTED BY OWNER**, keduanya secara numerik melebihi 10%.
Pada +96 DV 250,054 ms (+6,20%) **PASS**. Poco 165,674 ms
(+37,214 ms, +28,97%) **FAIL**, 9,202 ms di atas persetujuan.
Tidak ada perluasan toleransi. Scan/commit 5000 tidak memiliki pasangan.

Terdapat 1440 baris Kasir dan 1200 Gudang tanpa timeout atau ANR terdeteksi.
Korpus di semua tier menempatkan 13 positif di posisi satu dan 0/4 negatif.
P6 Kasir 80/80 tetap bukti historis. Pada +96 Quick Kasir xabun Realme
10002 mencapai 1948,341 ms (batas 1800). Seluruh Quick Gudang s/z dan
sa lulus. Pada 10002, p95 sabun/xabun Poco 888,701/1179,054 ms
(batas 1000), Realme 3778,135/5770,142 ms dan DV 3175,759/4863,780 ms
(batas 1800). Total lima kegagalan Gudang. Layanan xabun tanpa ranking
Realme 4602,284→5337,606 ms dan DV 3950,569→4084,317 ms.
Perubahan satu huruf tidak memperbaiki jalur lima huruf. P6 tidak
mempunyai pembanding UI Gudang. Probe facet lanjutan dan 3046 struk
tidak mewakili p95 konkurensi. Hasil pertama dapat terlihat sebelum
seluruh facet selesai. P6 digunakan sebagai pembanding, tanpa mengganti
pengukuran kandidat. Diperlukan keputusan Pemilik untuk tujuh kegagalan
di atas. Tidak dilakukan percobaan optimasi lanjutan.

### Kepatuhan UI/UX dan penerimaan perangkat

| Perangkat | Urutan, penerimaan aktif, migrasi dan Restore Aman | Tampilan aktual |
|---|---|---|
| Poco F6 | [PASS](evidence/m584/managed/poco-ui.json) | [kasir-satu-huruf](evidence/m584/managed/poco-kasir-satu-huruf.png) · [kasir-kata-mirip](evidence/m584/managed/poco-kasir-kata-mirip.png) · [pengaturan-koreksi](evidence/m584/managed/poco-pengaturan-koreksi.png) · [gudang-terbaru](evidence/m584/managed/poco-gudang-terbaru.png) |
| Realme C11 | [PASS](evidence/m584/managed/realme-ui.json) | [kasir-satu-huruf](evidence/m584/managed/realme-kasir-satu-huruf.png) · [kasir-kata-mirip](evidence/m584/managed/realme-kasir-kata-mirip.png) · [pengaturan-koreksi](evidence/m584/managed/realme-pengaturan-koreksi.png) · [gudang-terbaru](evidence/m584/managed/realme-gudang-terbaru.png) |
| DV8910 | [PASS](evidence/m584/managed/dv-ui.json) | [kasir-satu-huruf](evidence/m584/managed/dv-kasir-satu-huruf.png) · [kasir-kata-mirip](evidence/m584/managed/dv-kasir-kata-mirip.png) · [pengaturan-koreksi](evidence/m584/managed/dv-pengaturan-koreksi.png) · [gudang-terbaru](evidence/m584/managed/dv-gudang-terbaru.png) |

Ketiganya lulus pemilihan Terakhir dikelola dari dropdown, pembalikan
arah, Deep lokal dua arah melalui service, s→mi→s, penerimaan saat saran
terbuka dan ketukan menuju detail SKU yang naik. Uji SQLCipher membuka
V94 berisi stok, membandingkan seluruh baris lama sesudah upgrade (kecuali
kolom baru NULL), membuat SKU baru dan memulihkan Backup Aman V95 ke
namespace terpisah. Nilai kosong dan waktu SKU baru tetap sama, integrity,
quick_check dan foreign_key_check lulus. Bukti layar ID memakai Emerald
gelap, ponsel potret dan TV lanskap. Panel saran tampil di atas konten
seperti rancangan. Screenshot Gudang diambil saat saran terbuka, dropdown
diverifikasi melalui ketukan dan assertion. Uji widget ID/EN 320 px teks
2× dan keyboard lulus 2/2 untuk empat slot dan label baru. Komponen tema
dan warna tidak berubah. Empat palet lain dan mode terang tidak diulang.
Thumbnail dingin/hangat lulus 6/6 pada fixture 32 SKU dengan 30 foto
sintetis per perangkat, tanpa klaim seluruh katalog berfoto.

Format 25 berkas Dart bersih, flutter analyze lulus. Uji Gudang dengan
M584_WRITE_PROBE aktif 11 lulus. Pemeriksaan khusus tambahan terhadap
waktu kedua SKU dan saran satu huruf sebelum/sesudah checkout serta retur
juga lulus. Drive nyata, printer, soak dan TalkBack fisik tidak diulang.
Tidak ada perubahan integrasi tersebut dan TalkBack tetap DEFERRED.

Runner menggunakan com.example.kasir_app.integration, tanpa uninstall
atau clear. UID, berkas fixture terdahulu dan identitas paket terlindungi
tetap cocok. Fingerprint biasa dan mandiri cocok di Poco. Realme dan DV
tidak memiliki paket terlindungi yang dilaporkan untuk perbandingan berkas.
Terminal sukses runner hanya menyatakan skenario selesai. DV8910 memakai
Wi-Fi 192.168.0.113:5555. Onvifer tidak aktif sebelum dan sesudah tiap
fase, tanpa force-stop atau relaunch. Stay-awake pada percobaan +95
dipulihkan 0→7→0 dan dibaca ulang. Dua fase +96 dimulai saat Awake
dengan nilai 0 tanpa perubahan. Aturan Wi-Fi cabang dipertahankan.

## Keputusan putaran 4–6 · 2 Januari 2027

**OPEN.** Anggaran tambahan 3/3 dan kumulatif 6/6 terpakai. Tidak ada
putaran ketujuh, perubahan ambang atau pengecualian. Cabang
`m584-adaptive-search` menyimpan kandidat penelitian +94/V94. Rilis
mandiri Poco F6 tetap +93/V94. Tidak ada integrasi ke main, pemasangan
mandiri, publikasi Play Store atau deploy Web. M5.18 tetap ditunda.

[Tabel lengkap](evidence/m584/continuation/BENCHMARK.md) memuat seluruh
kueri, median/p95, delta ms dan persen, timeout, antrean, RSS, frame,
instalasi, startup, tautan JSON dan tangkapan layar. Status di bagian
ini menggantikan keputusan sementara putaran 1–3 di bawah.

### Hasil P6 dibanding P3

Ketujuh pelanggaran absolut stress P3 kini lulus. P95 Quick xabun Realme
3.570,7 → 1.774,4 ms dan DV8910 3.229,5 → 1.679,8 ms masih di atas
sasaran 1.500 namun di bawah batas 1.800. Quick z Realme 2.115,3 →
1.318,5. Deep sabun/xabun Realme 4.954,2/4.987,7 → 1.371,4/1.350,3
dan DV8910 4.263,1/4.127,2 → 1.262,5/1.244,5. Pada Poco, Deep sabun
559,8 → 264,5 dan commit stress 165,217 → 139,2 ms (dasar 149,990).
Tidak ada timeout pada 1.440 baris final. Satu baris memuat pasangan
Quick/Deep atau scan/commit.

| Cakupan | Poco F6 | Realme C11 | DV8910 |
|---|---|---|---|
| Quick/Deep Kasir 500 dan 10.002 | PASS | PASS | PASS |
| Quick/Deep Kasir 5.000 | NOT RUN, profil tinggi | PASS | PASS |
| Scan 500 / 10.002 | FAIL / PASS | PASS / PASS | PASS / FAIL |
| Commit 500 / 10.002 | PASS | PASS | PASS |
| Korpus, overlap refresh, halaman dan facet layanan | PASS | PASS | PASS |
| Integritas, UID, preservasi dan terminal benchmark | PASS | PASS | PASS |
| UI, pemilihan, ID/EN dan thumbnail | PASS | PASS | PASS |
| Kamera fisik pada fixture | PASS Code 128 | NOT RUN | NOT RUN |
| Rollout mandiri | BLOCKED | Di luar sasaran | Di luar sasaran |

**Dua kegagalan relatif** memerlukan keputusan eksplisit Pemilik.
Pada Poco 500, p95 scan 128,460 → 156,472 ms (+28,012 ms, +21,81%),
median 110,2 → 112,1. Dua lease pada sampel p95, durasi aktif
100,9 → 109,6 ms dengan antrean <1 ms. Tiga scan terlambat masing-masing
≥156 ms. Pada DV8910 10.002, p95 235,446 → 259,659 (+24,213 ms,
+10,28%), median 207,4 → 212,0. Enam lease pada sampel p95, waktu
antrean 168,0 → 222,6 ms dan gate 51,4 → 63,1 ms meski waktu aktif
turun. Variasi terjadi juga di luar koneksi. Resolver tidak berubah.
Tidak cukup bukti untuk menyalahkan satu tahap atau membuang sampel.
Keduanya dalam rentang pertimbangan ≤50 ms, belum disetujui.

Quick s/z masih lebih lambat dari +93 pada stress. Delta p95 Poco
+10,19/+6,67%, Realme +10,99/+22,16%, DV8910 +17,02/+36,54%.
Satu halaman otoritatif menggantikan pratinjau cepat. Kuantitas ID
berbeda jauh namun kueri langka tetap memeriksa indeks dan perlu
menunggu pekerjaan lain. Kontrol sa tanpa statistik turun terhadap
+93 pada Realme dan DV8910. Tidak menguji perubahan relevansi dahulu
karena dapat mengubah urutan Minyak Sania dan belum ada bukti bahwa
JOIN sendiri penyebab utama. Tidak ada perubahan preferensi pengguna.

Median tambahan saran Gudang satu huruf 0,3–25,5 ms (0,33–4,45%).
Pertahankan kandidat lokal pada branch. Probe layanan belum menjamin
p95 UI Gudang. Kontrol xabun tanpa ranking satu huruf masih mahal,
p95 layanan Realme 4.602,3 dan DV8910 3.950,6 ms. Jangan menyatakan
semua jalur Gudang lulus berdasarkan hasil Kasir. Penyelesaian semua
facet juga dapat melampaui 3 detik meski halaman pertama sudah siap.
Bukti dense memverifikasi 3.046 total hitungan struk per SKU di setiap
perangkat. Refresh selesai 48,1/164,5/301,6 ms (Poco/Realme/DV8910).
Bukti ini tidak menghapus risiko antrean pada toko dengan beban lain.

### Diagnosis dan ledger

Acuan branch sebelum pekerjaan `fdfcd8c`, runtime P3 `b1ad05e`.
[Plan SQLite host](evidence/m584/continuation/plans.json) membantu
memilih perubahan. Bukti perangkat memakai SQLCipher. Plan host tidak
membuktikan plan identik pada perangkat. Pada 10.002 SKU median waktu
koneksi aktif Deep `sabun` +93 → P3 naik 305,1 → 524,4 ms pada Poco,
3.247,5 → 4.521,8 pada Realme dan 2.764,5 → 3.933,4 pada DV8910.
Pada Realme P3 jumlah median antrean per aksi Quick `z` dan `sa`
mencapai 4.416 dan 4.653,4 ms. Ini mencakup pekerjaan yang tumpang
tindih. Cap fase diagnostik bisa melintasi fokus ulang. Tidak ada
atribusi tunggal ke SQL, JOIN statistik, render atau debounce.

| Putaran dan waktu commit WIB | Hipotesis, intervensi dan hasil p95 stress (ms) | Keputusan dan sisa |
|---|---|---|
| 4 · `ed27cbf` · 02.22 | Shortlist Global jarang cocok, namun traversal indeks katalog membaca baris lebar hingga akhir. Baca tabel berurutan dengan `NOT INDEXED`, kumpulkan ID alias lalu urutkan dengan tie-breaker sama sebelum LIMIT. Deep sabun P3 → P4 Poco 559,8 → 256,4 dan Realme 4.954,2 → 3.372,0. Quick xabun Realme 3.570,7 → 1.958,8. | Pertahankan. Risiko biaya sort saat kecocokan padat. Masih di atas batas Realme. Sisa 2. |
| 5 · `d02d88f` · 02.31 | Kurangi pemanggilan skor penuh atas ID yang mustahil cocok. Untuk kata ASCII 1–18 tanpa filter aktif, gabungkan ID berdasarkan urutan huruf melalui indeks nama, alias, kategori, kode, satuan, anggota kelompok dan shortlist. Realme Quick z 1.784,9, sa 1.151,0, Deep sabun 2.387,6 dan xabun 2.190,1. Quick xabun 2.006,9 dan Deep sabun Poco 311,4 memburuk terhadap P4. | Pertahankan dengan verifikasi diferensial. Risiko kehilangan kandidat dan kerja tambahan UNION saat banyak yang cocok. Sisa 1. |
| 6 · `4053a3b` · 02.39 | Plan UNION P5 memindai indeks ID produk bahkan ketika tak ada kelompok. Pakai indeks parsial `products_group_browse` yang ada sejak V58 untuk semua anggota non-null. Uji plan dan hasil pada 10.002 SKU. Hasil perangkat di matriks dan lampiran. | Simpan di branch. Keuntungan tergantung distribusi kelompok. Sisa 0. |

P4–5 menyentuh `adaptive_product_query.dart`, `deep_catalog_query.dart`
dan `product_search_queries.dart`. P6 hanya mengubah file pertama pada
runtime. P4–5 masing-masing 24 baris diagnostik per perangkat pada Poco
dan Realme, empat pengulangan dan satu pemanasan. P95 diagnostik sama
dengan maksimum, sehingga selisih kecil bukan dasar keputusan. Tidak
ada timeout diagnostik. P6 memakai kampanye penuh. Penambahan probe,
perbaikan data sintetis stok awal agar valid dan koreksi kurung kurawal
test plan untuk analyzer merupakan verifikasi. Biaya instalasi aktual
terpisah dari pengukuran aplikasi di lampiran.

### Kebenaran dan cakupan

- Prapenyaringan hanya memberi himpunan calon. Kata pendek memerlukan
  awal kata. Kode persis, kelayakan, skor lengkap, aturan satu edit,
  pengelompokan dan ranking sebelum LIMIT tetap berjalan. Pada host
  jumlah ID normal s/z/sa/sabun/xabun adalah 2.002/1/2.002/1/0.
  Shortlist sabun/xabun 3/2 menghasilkan masing-masing satu hasil Deep.
  Uji pembanding dengan penilaian seluruh baris mencakup pemisah kata,
  huruf berulang, jalur bertahap dan langsung. Tidak ada pengurangan
  batas calon atau perubahan aturan alias.
- Saat cache kosong, urutan normal diawali Sabun. Sesudah cache siap,
  Minyak Sania pertama untuk Quick dan Deep satu huruf. Pratinjau
  indeks lama tidak dipulihkan karena bagian awal indeks belum tentu
  memuat SKU terlaris dan revisi dapat berganti sebelum halaman akhir.
  Fallback normal memakai snapshot yang sesuai. Kedaluwarsa TTL,
  revisi penjualan, rollback, perubahan katalog, zona dan hari diuji
  di host. Tidak ada distribusi p95 terpisah untuk cache kedaluwarsa.
- Fixture menguji 13 positif di posisi pertama dan empat negatif tanpa
  hasil untuk Sabun. Uji host melengkapi alias, filter, Global/Scoped,
  satuan, otorisasi, penguncian, cursor, pembatalan, facet, pengaturan,
  scanner, stok, checkout/retur, rekonstruksi cache dan Gudang/LAN.
  Tidak ada perubahan protokol atau pengurutan eksplisit Gudang.
- Formatter 9 file bersih, analyze bersih. P4 25 lulus/1 dilewati,
  P5 34/1. P6 35/1 untuk plan, histori padat, pencarian dan Deep serta
  151/1 regresi terkait. Rerun plan setelah lint lulus, tidak dihitung
  dua kali. [Chromium lokal](evidence/m584/continuation/chromium.json)
  selesai pada V94. Tidak mengulang migrasi penuh, Drive, printer atau
  soak karena skema, format, layanan tersebut dan kontrak backup tetap.

### Metode dan Kepatuhan UI/UX

Quick dari input terakhir hingga hasil terlihat termasuk debounce,
antrean dan render. Deep dari ketukan hingga rute serta hasil terlihat.
Scan memakai aksi kode hingga baris keranjang, commit dari layanan
checkout. Waktu diukur dalam aplikasi. Fixture sama dengan P3 pada 500
dan 10.002, profil Global tanpa filter, campuran stok dan alias sintetis,
12 struk awal, Favorit menyegarkan cache sebelum setiap siklus dan
penjualan kontrol menginvalidasinya. Waktu rolling mengikuti perangkat.
5.000 dijalankan terakhir pada perangkat terbatas tanpa baseline pasangan.
Tidak ada foto pada beban utama. Suhu dan beban tidak dikunci.

Probe lanjutan 10.002 dijalankan setelah loop utama. Halaman dan tiga
facet berurutan dicatat kumulatif sejak awal layanan, sekali per kata
tanpa render. Gudang lokal memakai 16 baris, enam pasangan per huruf
dengan giliran urutan ON/OFF, kontrol sa dan xabun tanpa ranking.
Histori ditambah 3.000 struk sintetis satu baris dalam jendela 30 hari.
Satu refresh per perangkat. Scan dan pencarian s dikirim setelah cache
dikosongkan sebelum agregat selesai. Waktu penyelesaian diamati setelah
menunggu refresh lalu scan. Ini menguji tumpang tindih permintaan,
belum mengukur p95 toko padat atau commit bersamaan.

Rute UI menguji s → mi → s, lalu sa → xabun, pemilihan hasil dan
Pengaturan ID/EN. Sampel foto pada 32 SKU memakai 30 identitas berbeda
dengan aset sintetis sama, terenkripsi, sampai RawImage siap, lalu
pengulangan hangat. Batas p95 1.500/500 ms. Tidak mengekstrapolasi ke
10.002 foto. Warna, tata letak, label, peran, skala dan komponen
bersama tetap. Acuan tema dan aksesibilitas memakai bukti sebelumnya untuk
bagian yang sama serta regresi widget baru. Tidak mengklaim seluruh
kombinasi palet diuji fisik. TalkBack fisik DEFERRED. Kamera fisik diuji khusus Poco F6 atas bantuan Pemilik.

### Isolasi dan arsip

[Manifest](evidence/m584/continuation/builds.json) menyimpan SHA-256,
source, ukuran, paket, sertifikat, ABI dan mode delapan APK. Build melalui
`tools/test_android.ps1 -PrepareOnly` untuk fixture profile terisolasi,
runner ADB in-place dengan verifikasi paket dan APK sebelumnya.
Pemeriksaan release biasa dan fixture mencakup tiga ABI serta alignment
16 KiB. T1 lokal tersimpan terpisah dan katalog diperbarui. Tidak ada
penghapusan artefak, reset data atau perubahan skema V94.


Runner membandingkan UID sebelum dan sesudah tanpa mengekspor nomor
UID Poco. UID dan seluruh fingerprint awal cocok dalam setiap run
lengkap. Poco juga mempertahankan 6 file operasional dan 180 mandiri.
Tidak ada paket terlindungi yang terdeteksi pada dua perangkat lain.
Semua tier lulus quick_check, foreign_key_check, terminal dan korpus.
Tidak tercatat ANR kandidat. Fixture +94 dipertahankan lalu dihentikan.
[Percobaan USB Realme](evidence/m584/continuation/realme-interrupted.json)
terputus setelah 159 baris, dengan verifikasi akhir cocok. Saat USB
tersedia kembali, kampanye diulang penuh tanpa menggabungkan sampel.

Pada awal dan akhir benchmark, load average satu menit dan suhu baterai
mentah masing-masing Poco 4,16 → 8,51 dan 348 → 367, Realme 4,99 →
6,22 dan 390 → 409, DV8910 3,36 → 4,96 dan 40 → 40. Nilai STB tidak
ditafsirkan sebagai suhu CPU. DV8910 / AX810 / DV8947-KIX Android 11
tetap satu target Wi-Fi `192.168.0.113:5555` terverifikasi. Tidak ada
investigasi transport baru. Dreaming, stay-awake 0 → 7 → 0 dibaca
kembali. Onvier tanpa PID sebelum dan sesudah, tidak dihentikan
atau dibuka. Status tayangan tidak diperiksa.

### Kamera Poco dan batas verifikasi

Fixture tambahan hanya dengan `KASIR_M584_MANUAL_CAMERA=true` pada
paket integrasi. Tidak ada perubahan runtime setelah P6. Build awal
bermasalah encoding disisihkan sebelum instalasi. Hash lokal
`aa38a541dfbb97d979fa0cdfd1bde6f9cac141d18877abfbb0d13afcc3be8567`
tidak dipakai sebagai bukti. Hanya harness pengujian kamera yang
berubah pada `a14de5a`, `1b281b7` dan `20038b1`. Analisis terarah
tambahan bersih. [QR](evidence/m584/continuation/poco-camera-qr.json)
tidak memperoleh kode yang diharapkan dalam 90 detik. Pemilik melaporkan
Pindai lagi tidak dapat ditekan dalam sesi otomatis. Penyebab belum
terisolasi. [Percobaan berikutnya](evidence/m584/continuation/poco-camera-focus.json)
berhenti sebelum tombol kamera tersedia. Fixture diperbaiki untuk
melepas fokus pencarian dan mencoba kembali tombol bila perlu.
[Code 128](evidence/m584/continuation/poco-optical.json) membaca
`00058401` dan menampilkan Sabun ×1, tetapi pencarian tombol kembali
oleh tester gagal. [Verifikasi terakhir](evidence/m584/continuation/poco-confirm.json)
memakai Navigator dan lulus sampai baris Sabun tampil di keranjang,
tanpa baris Minyak Sania. Pemilik mengarahkan kamera ke layar PC.
Tidak menyimpan frame. Hasil ini terbatas pada Code 128 fisik,
tidak membuktikan keberhasilan QR atau interaksi manual Pindai lagi.

### Keputusan yang tersisa

Pemilik perlu menilai dua regresi scan secara terpisah. Anggaran
optimasi baru memerlukan instruksi baru. Jika Pemilik menerima kedua
selisih, tinjau kembali cakupan saran Gudang dan batas bukti kamera
sebelum keputusan penutupan. Jangan memasang kandidat dari branch ini
sebagai rilis mandiri selama status OPEN.

## Riwayat penerimaan sampai putaran 3

**Pembaruan 2 Januari 2027.** [Validasi Wi-Fi dan bukti terbaru](#validasi-wi-fi-dan-bukti-terbaru)
menggantikan status transport sebelumnya. Ketiga perangkat menyelesaikan
benchmark. Anggaran 3/3 habis dan gerbang kinerja masih gagal.

## Baseline dan lingkup

GitHub `main` saat mulai adalah `74dead2c4ab62bd29ff2607e89b6ea96d47bb03a`,
rilis `0.5.17+93 / V94`. Checkout awal berada pada `4684f6a` dan memuat
perubahan dokumentasi arsip lokal. Pekerjaan memakai worktree terpisah
`m584-adaptive-search` dari `main`, dengan worktree baseline detach pada
SHA yang sama. Perubahan lokal sebelumnya tetap tersimpan. Nomor M5.8.4
tersedia. Paket kandidat memakai `0.5.17+94 / V94`, dengan struktur
skema, versi migrasi dan kontrak backup yang sama.

Korpus dan pengukuran native memakai `m584_adaptive_search_benchmark.dart`
dengan SQLCipher, mode profile, latar fixture dijeda, 500 dan 10.002 SKU,
alias sintetis, campuran stok, 12 struk awal dengan frekuensi berbeda,
serta transaksi kontrol selama pengukuran. Setiap kondisi utama mengambil
30 sampel setelah satu pemanasan. Kueri `s` dan `z` mewakili awalan banyak
dan sedikit; `sa` adalah kontrol dua huruf, `xabun` typo QWERTY, dan
`sabun` kontrol normal. Quick diukur sejak pengisian hingga baris dapat
diketuk, Deep sejak aksi hingga hasil terlihat, scan sejak aksi HID
simulasi hingga baris ada di keranjang, dan commit di batas layanan.
Pengukuran merekam antrean/lease, RSS, frame lambat dan timeout. Cache
baseline dan kandidat disiapkan melalui Favorit di luar sampel.

## Kandidat dan batas keputusan

| Input atau kontrak | Baseline | Kandidat |
| --- | --- | --- |
| 0 huruf | Keadaan awal, filter dan Favorit | Sama. |
| 1 huruf manual ASCII | Kode, kelayakan, relevansi. Quick dapat menerbitkan pratinjau subset indeks. | Pada Kasir Quick/Deep, statistik sah menang sebelum tier relevansi dalam kelompok kode/kelayakan yang berlaku. Quick memakai satu halaman otoritatif. |
| 2–3 huruf | Matching normal dan singkatan. | Produk sama. Untuk Pengaturan, pertukaran tiga huruf yang tidak ambigu tetap tersedia. |
| 4–18 huruf | Substitusi GLOB `[a-z]`, serta tambah/hilang atau pertukaran. Token berbeda dapat memakai koreksi masing-masing. | Substitusi GLOB dibatasi tetangga. Satu operasi total. Token berulang harus cocok normal jika butuh lebih dari satu koreksi. Matching normal tetap memakai deduplikasi. |
| 19+ huruf | Produk tidak fuzzy. | Produk sama. Pengaturan memakai satu edit per kueri untuk panjang input 4–32, termasuk 8–32 yang sebelumnya mengizinkan dua. |
| Alias dan kode | Alias eksplisit, alias belajar dengan observasi, resolusi persis. | Bukti pembelajaran menggunakan tier 8 tersaring. Alias yang telah disimpan tetap merupakan kecocokan biasa. Jalur scanner memakai resolver lama. |
| Statistik | Cache 30 hari untuk Favorit dan sort Gudang. | Snapshot dengan epoch dan TTL sah; LEFT JOIN berdasarkan ID sebelum LIMIT. Quick dan Deep mengikat revisi pada cursor. Saat konflik, rute mulai dari halaman pertama. |

Geometri QWERTY logis memakai offset 0, ¼, ¾ tombol. Jarak satu tombol
pada baris sama dan maksimum 1¼ untuk baris bersebelahan. Tetangga S
adalah A, W, D, X, Z, E, Q. Insertion tetap mengizinkan huruf ASCII
arbitrer. Untuk compact prefix, bagian yang dikoreksi harus melewati
pemisah kata. Ini mempertahankan `leminral` → `Le Minerale` tanpa
menerima `xabn` → `Sabun` hanya dengan memotong akhiran.

Refresh dipanggil dari siklus Kasir saat idle, memakai gate yang tidak
mengantre di belakang kerja aktif dan jeda 60 detik antarpengisian.
Operasi Favorit dan sort popularitas yang sudah ada masih bisa melakukan
refresh. Kueri satu huruf membaca revisi cache. Kueri ≥2 huruf serta
resolver scan tetap memakai jalurnya. Sort eksplisit Gudang dan
cakupan LAN tetap. Saran Quick Gudang lokal diuji sebagai kandidat;
statistik tidak disalin ke DTO saran. Penggunaan final menunggu bukti.

## Riwayat gerbang, perangkat dan isolasi

| Perangkat | APK awal dan percobaan pertama | Benchmark sebanding | Status penerimaan |
| --- | --- | --- | --- |
| Poco F6 | Baseline pertama gagal sebelum ukur karena seed stok sintetis. UID dan sidik jari awal cocok, termasuk 6 file operasional dan 180 file mandiri. | Baseline dan kandidat awal selesai, 360 sampel masing-masing. Putaran 1 (72 sampel), putaran 2 dan 3 (masing-masing 360), serta probe rute akhir lulus sebagai eksekusi fixture. | OPEN |
| Realme C11 | Kegagalan seed yang sama; UID dan 8.290 fingerprint fixture cocok. Paket operasional dan mandiri absen. | Baseline terputus setelah 89 sampel pada 500 SKU. Transport menolak respons shell dan audit run itu belum lengkap. ADB pulih dan baseline ulang selesai 360 sampel tanpa timeout. Audit fixture, UID dan APK awal lulus. Kandidat selesai 360 sampel dan verifikasi isolasi lulus. Empat kondisi stress melampaui batas absolut. | FAIL kinerja |
| DV8910 (hardware) / AX810 (reported model) / DV8947-KIX (reported device) — Android 11 | `192.168.0.102:5555` terotorisasi saat pemeriksaan awal. Penarikan APK awal habis waktu sebelum instalasi. | Setelah reboot oleh Pemilik, ADB kembali merespons dan launcher CCTV aktif. Satu force-stop viewer lulus sesuai izin. ADB kembali timeout pada audit `run-as … ls` sebelum pemasangan baseline. Perintah membuka viewer habis waktu. Pada reboot kedua oleh Pemilik, uptime 37,46 detik dicatat, Onvier dihentikan segera, audit data fixture lulus. Seluruh 360 sampel baseline direkam, namun marker terminal dan integritas stress hilang saat ADB terputus. Putaran 3 terhambat oleh timeout hash APK awal sebelum pemasangan. | BLOCKED |

Build melalui `tools/test_android.ps1 -PrepareOnly` dan runner ADB dengan
pemeriksaan signer, package, SHA-256, UID dan sidik jari. Paket dan data
fixture dipertahankan in-place. Tidak ada perubahan skema. Bukti mekanisme
validasi cache pada restore terdahulu dapat digunakan kembali karena
validator memeriksa cache yang mengklaim epoch kini terhadap fakta
agregat untuk jendelanya. Pengujian fisik backup/Drive, printer dan
TalkBack berada di luar dampak atau sudah ditunda oleh Pemilik.

## Kepatuhan UI/UX

Selain isi dan urutan saran, perubahan menyentuh penerbitan hasil satu huruf
dan refresh halaman saat revisi cache berbeda. Komponen overlay, skeleton,
teks status, aksi pemilihan, warna semantik, typography dan skala sistem
tetap memakai sistem desain. Regresi usulan mencakup Kasir Quick/Deep,
Gudang lokal, Pengaturan ID/EN, hasil ada/kosong, pembatalan versi kueri,
fokus dan pemilihan SKU, 320 px pada skala teks 2×, serta bukti visual aktual
per perangkat. Tidak ada perubahan token global, sehingga kombinasi seluruh
lima palet tidak wajib diulang. TalkBack fisik tetap DEFERRED.

## Ledger optimasi

| Putaran | Bukti, perubahan dan hasil |
| --- | --- |
| 0 | Baseline dan kandidat awal dijalankan pada Poco. Korpus 500 SKU mempertahankan 13/13 target posisi satu dan menurunkan false positive `Jabun`/`Mabun` dari 2 menjadi 0. Pada stress 10.002 SKU kandidat awal masih melewatkan `Dabun` dan `Sabn`. P95 Quick `xabun` 1.318,9 ms, melewati batas Poco 1.000 ms. |
| 1 | Analisis shortlist menemukan pasangan huruf terbalik yang tidak perlu memasukkan baris katalog biasa, termasuk lintas pemisah. Pertahankan pasangan maju dan hanya pasangan tengah terbalik untuk token empat huruf. Pada Poco, target stress kembali 13/13 posisi satu dengan 0/4 false positive. Probe enam sampel masih mengukur Quick `xabun` di atas 1.000 ms. |
| 2 | Pada kandidat awal stress, median total lease Quick `xabun` 1.079,7 ms. Setelah jalur normal terbukti kosong, verifikasi hanya shortlist dalam lease dan otorisasi yang sama. Tambah regresi yang memeriksa jalur normal, satu lease dan cursor lanjutan. P95 Quick `xabun` turun ke 915,6 ms pada Poco stress (30 sampel), dengan 13/13 target tetap posisi satu. |
| 3 | P95 Deep `sabun` naik dari 330,2 ke 554,8 ms. Profil host sintetis menunjukkan shortlist yang lebih jarang perlu membaca sampai akhir cakupan. Untuk Global tanpa filter pada jalur materialisasi ranking, SQLite mengumpulkan ID alias yang memenuhi anchor sekali. Cakupan sempit/staged tetap memakai lookup alias per SKU. Pada Poco, median Deep `sabun` turun dari 517,1 menjadi 505,6 ms dibanding putaran 2, tetapi p95 berubah dari 554,8 menjadi 559,8 ms. Tidak terbukti ada perbaikan p95 terhadap baseline. Anggaran tiga putaran sudah terpakai. |

### Penilaian sementara

Penggantian substitusi jauh memperbaiki korpus yang diuji dan
mempertahankan alias yang sesuai melalui kecocokan normal. Tidak ada
pengujian tier far-key tambahan karena koreksi shortlist memulihkan dua
kasus positif yang terlewat. Ranking popularitas-then-relevance membawa
`Minyak Sania` dari luar lima hasil ke posisi pertama pada Quick dan
Deep untuk `s` pada kedua ukuran. Cache kosong tetap mendahulukan
`Sabun`. Data sintetis ini tidak memperkirakan frekuensi salah ketik
pengguna. Keputusan penerimaan menunggu pengujian kinerja dan integritas
yang berlaku. Rilis mandiri saat ini tetap M5.13.2 `0.5.17+93 / V94`.
## Pengukuran Poco F6

Build dasar, awal dan putaran 2 mengambil 30 sampel per kueri/operasi
untuk setiap ukuran. Putaran 1 mengambil enam sampel per kondisi,
sehingga hanya menjadi diagnosis. P95 memakai metode nearest-rank.
Angka di bawah milidetik. Perbedaan adalah p95 putaran 2 dikurangi baseline.
Poco memenuhi ambang absolut Quick/Deep putaran 2, tetapi kenaikan scan
stress melebihi target relatif 10%. Toleransi absolut tidak otomatis
berlaku. Waktu Deep `sabun` dan kesesuaian kondisi uji tetap dinilai.

| SKU | Kueri/operasi | Baseline median / p95 | Putaran 2 median / p95 | Δ p95 ms (%) |
| ---: | --- | ---: | ---: | ---: |
| 500 | scan | 110,2 / 128,5 | 102,4 / 126,7 | -1,7 (-1,4%) |
| 500 | commit | 138,9 / 178,6 | 145,6 / 172,0 | -6,6 (-3,7%) |
| 500 | Quick `s` | 422,1 / 487,6 | 448,4 / 508,5 | 20,9 (4,3%) |
| 500 | Deep `s` | 121,6 / 171,4 | 122,3 / 155,0 | -16,4 (-9,5%) |
| 500 | Quick `sa` | 404,9 / 447,6 | 417,0 / 460,8 | 13,2 (2,9%) |
| 500 | Deep `sa` | 115,1 / 154,4 | 102,5 / 156,6 | 2,2 (1,4%) |
| 500 | Quick `sabun` | 399,4 / 437,1 | 415,5 / 459,4 | 22,3 (5,1%) |
| 500 | Deep `sabun` | 200,0 / 243,8 | 172,0 / 241,2 | -2,6 (-1,1%) |
| 500 | Quick `xabun` | 606,8 / 716,0 | 572,2 / 645,6 | -70,4 (-9,8%) |
| 500 | Deep `xabun` | 183,2 / 222,3 | 180,5 / 210,9 | -11,4 (-5,1%) |
| 500 | Quick `z` | 397,0 / 453,0 | 447,8 / 505,6 | 52,6 (11,6%) |
| 500 | Deep `z` | 106,5 / 136,7 | 108,7 / 211,9 | 75,2 (55,0%) |
| 10.002 | scan | 118,2 / 140,7 | 122,7 / 173,5 | 32,8 (23,3%) |
| 10.002 | commit | 130,9 / 150,0 | 138,5 / 162,2 | 12,2 (8,1%) |
| 10.002 | Quick `s` | 462,4 / 481,4 | 528,8 / 553,1 | 71,7 (14,9%) |
| 10.002 | Deep `s` | 218,6 / 231,4 | 218,1 / 263,2 | 31,8 (13,7%) |
| 10.002 | Quick `sa` | 411,5 / 424,6 | 413,5 / 428,5 | 3,9 (0,9%) |
| 10.002 | Deep `sa` | 257,4 / 310,6 | 258,1 / 279,4 | -31,3 (-10,1%) |
| 10.002 | Quick `sabun` | 413,5 / 551,4 | 413,2 / 434,1 | -117,3 (-21,3%) |
| 10.002 | Deep `sabun` | 291,8 / 330,2 | 517,1 / 554,8 | 224,6 (68,0%) |
| 10.002 | Quick `xabun` | 1233,7 / 1420,5 | 890,6 / 915,6 | -504,9 (-35,5%) |
| 10.002 | Deep `xabun` | 516,6 / 564,8 | 525,5 / 558,3 | -6,5 (-1,1%) |
| 10.002 | Quick `z` | 414,9 / 424,4 | 502,9 / 523,8 | 99,5 (23,4%) |
| 10.002 | Deep `z` | 208,6 / 247,3 | 199,8 / 235,8 | -11,5 (-4,7%) |

Poco tanpa timeout pada baseline dan putaran 2. Pemeriksaan
`quick_check` dan foreign key lulus pada kedua ukuran. Puncak RSS
putaran 2 `371.5` MiB
mengukur proses fixture. Anak proses dan PSS tidak diukur.
Android tidak mencatat ANR untuk PID dari kedua run.
Pelacakan lease tersedia pada sampel mentah, termasuk biaya antrean,
wall time dan waktu lease. Probe SQLite host untuk shortlist `sabun`
menunjukkan kandidat 3 pada gerbang ketat dibanding batas 100 pada gerbang
lama yang belum mencapai SKU target. Pada SQL terarah yang sama, join
alias per-SKU mencatat median/p95 4,81/4,96 ms, sementara pengumpulan ID
alias 3,41/3,48 ms. Probe ini tidak menggantikan pengukuran UI Android.

[Bukti baseline](evidence/m584/poco-baseline.json) ·
[Kandidat awal](evidence/m584/poco-initial.json) ·
[Putaran 1](evidence/m584/poco-round1.json) ·
[Putaran 2](evidence/m584/poco-round2.json) ·
[Realme terputus](evidence/m584/realme-baseline-interrupted.json) ·
[Baseline Realme lengkap](evidence/m584/realme-baseline.json) ·
[Audit DV8910 dan CCTV](evidence/m584/dv-cctv-audit.json) ·
[Kromium](evidence/m584/chromium.json) ·
[Identitas APK](evidence/m584/builds.json).

## Cakupan yang sudah dan belum diukur

- Host Windows pada kandidat putaran 3 lulus 114 uji dengan satu skip. Seleksi berikutnya mencakup
  anggaran typo, shortlist, cache gagal, invalidasi, Global/Scoped,
  `EXPLAIN QUERY PLAN` untuk join berdasarkan ID, satuan, DB generation,
  checkout/retur, katalog staged, barcode, UI ID/EN skala 2×, dan LAN.
  Chromium menguji cache, scope lokal, cursor Deep, fallback Quick, kode
  persis dan aturan Pengaturan pada V94.
- Probe Android Poco menguji Gudang Quick, Kasir Global, kode persis,
  tap SKU hasil salah ketik, serta urutan UI. Bukti Emerald gelap berbahasa
  Indonesia tersimpan. Percobaan Pengaturan pertama memasukkan input
  sebelum field siap. Pengulangan menunggu field aktif dan lulus pengujian
  Pengaturan ID dengan alias EN.
  [Peringkat satu huruf aktual](evidence/m584/poco-kasir-satu-huruf.png) ·
  [Tampilan hasil mirip](evidence/m584/poco-kasir-kata-mirip.png) ·
  [Pengaturan aktual](evidence/m584/poco-pengaturan-koreksi.png) ·
  [Audit rute](evidence/m584/poco-routes.json).
- Fixture pembanding memakai riwayat minimal dua SKU terjual, tanpa foto,
  dan bukan pengganti kampanye riwayat padat atau foto terisi. Belum ada
  perbandingan benchmark 5.000 SKU, kamera fisik dengan kandidat, atau
  distribusi kinerja refresh konkuren pada tiga perangkat.
- APK operasional `0.5.17+94` berhasil dibangun. Pemeriksaan package,
  tanda tangan, tiga ABI dan alignment 16 KiB lulus untuk build putaran 2
  dan putaran 3. [Pemeriksaan APK](evidence/m584/ordinary-round3-check.json). Tahap instalasi
  mandiri masih menunggu status CLOSED.
## Hasil putaran 3 dan keputusan kandidat

Sumber kandidat `b1ad05e6d57807dfa1237901c5aba012662e0968`, versi
`0.5.17+94 / V94`. Putaran 3 mempertahankan kandidat ketat dan urutan
popularitas yang dinilai, dengan tiga putaran optimasi terpakai. Tidak
ada perubahan skema. Scan stress membaik terhadap putaran 2 dan berada
dalam target +10% pada putaran 3; pembacaan ini tidak membuktikan sebab
kausal antar perubahan. Deep normal `sabun` masih lebih lambat secara
material dari baseline. Putaran 3 disimpan sebagai kandidat terbaik yang terukur. Bukti
menunjukkan batas kinerja belum lulus, sehingga produksi tetap di
rilis `0.5.17+93 / V94`.

| SKU | Kueri/operasi | Baseline median / p95 | Putaran 3 median / p95 | Δ p95 ms (%) |
| ---: | --- | ---: | ---: | ---: |
| 500 | scan | 110,2 / 128,5 | 106,8 / 136,6 | 8,1 (6,3%) |
| 500 | commit | 138,9 / 178,6 | 137,4 / 163,2 | -15,3 (-8,6%) |
| 500 | Quick `s` | 422,1 / 487,6 | 446,1 / 499,0 | 11,3 (2,3%) |
| 500 | Deep `s` | 121,6 / 171,4 | 123,6 / 150,7 | -20,7 (-12,1%) |
| 500 | Quick `sa` | 404,9 / 447,6 | 423,2 / 489,0 | 41,4 (9,2%) |
| 500 | Deep `sa` | 115,1 / 154,4 | 104,0 / 151,0 | -3,3 (-2,1%) |
| 500 | Quick `sabun` | 399,4 / 437,1 | 425,9 / 453,0 | 15,8 (3,6%) |
| 500 | Deep `sabun` | 200,0 / 243,8 | 170,5 / 210,7 | -33,1 (-13,6%) |
| 500 | Quick `xabun` | 606,8 / 716,0 | 589,4 / 648,9 | -67,1 (-9,4%) |
| 500 | Deep `xabun` | 183,2 / 222,3 | 170,9 / 210,1 | -12,2 (-5,5%) |
| 500 | Quick `z` | 397,0 / 453,0 | 440,4 / 500,6 | 47,6 (10,5%) |
| 500 | Deep `z` | 106,5 / 136,7 | 109,6 / 183,7 | 47,0 (34,3%) |
| 10.002 | scan | 118,2 / 140,7 | 118,5 / 153,5 | 12,8 (9,1%) |
| 10.002 | commit | 130,9 / 150,0 | 135,1 / 165,2 | 15,2 (10,2%) |
| 10.002 | Quick `s` | 462,4 / 481,4 | 522,2 / 543,0 | 61,5 (12,8%) |
| 10.002 | Deep `s` | 218,6 / 231,4 | 216,0 / 257,3 | 25,9 (11,2%) |
| 10.002 | Quick `sa` | 411,5 / 424,6 | 412,7 / 428,2 | 3,6 (0,8%) |
| 10.002 | Deep `sa` | 257,4 / 310,6 | 261,1 / 294,4 | -16,2 (-5,2%) |
| 10.002 | Quick `sabun` | 413,5 / 551,4 | 410,3 / 434,7 | -116,7 (-21,2%) |
| 10.002 | Deep `sabun` | 291,8 / 330,2 | 505,6 / 559,8 | 229,6 (69,5%) |
| 10.002 | Quick `xabun` | 1233,7 / 1420,5 | 896,0 / 931,3 | -489,2 (-34,4%) |
| 10.002 | Deep `xabun` | 516,6 / 564,8 | 508,6 / 551,4 | -13,4 (-2,4%) |
| 10.002 | Quick `z` | 414,9 / 424,4 | 500,5 / 521,2 | 96,8 (22,8%) |
| 10.002 | Deep `z` | 208,6 / 247,3 | 195,9 / 245,2 | -2,1 (-0,9%) |

Putaran 3 kembali lulus integritas pada dua ukuran, tanpa timeout atau ANR
yang tercatat. Pada 10.002 SKU, puncak RSS kandidat 379,0 MiB dan baseline
389,1 MiB. Frame yang tercatat >32 ms 10/10.721 pada putaran 3 dan
5/10.946 pada baseline, termasuk fase persiapan dan render seluruh loop.
Metode tidak mengukur penyelesaian semua facet atau overlap yang teramati
antara idle refresh dan operasi transaksi.

Commit stress p95 baseline 149,990 ms dan putaran 3 165,217 ms
(+15,227 ms atau +10,152%). Ini masih di luar target relatif 10%, meski
kenaikan absolut di bawah 50 ms. Hanya Pemilik yang dapat menyetujui
toleransi. Perubahan Quick satu huruf `s` dan `z` pada stress masing-masing
+61,5 dan +96,8 ms memberi satu halaman yang urutannya sudah benar.
Tidak ada klaim bahwa jalur satu huruf lebih cepat. Deep `sabun` mencatat
+229,6 ms p95 dibanding baseline. Semua nilai Quick/Deep yang tersedia
di Poco berada dalam batas absolut. [Bukti putaran 3](evidence/m584/poco-round3.json).

Riwayat benchmark 500–10.002 menggunakan katalog sintetis terkontrol.
Benchmark refresh cold pada transaksi padat, performa Gudang Quick pada
ARM32, pengukuran penyelesaian facet, dan kamera fisik pada kandidat
belum diukur. Cakupan wajib yang terdampak tetap menjadi gerbang penutupan. Bukti historis M5.8,
M5.11 dan M5.13.2 dipakai sebagai cakupan regresi historis, tanpa
menggantikan pengukuran kandidat.

## Matriks penerimaan sementara

| Cakupan | Poco F6 | Realme C11 | DV8910 |
| --- | --- | --- | --- |
| Paket, UID dan sidik jari sebelum/sesudah | PASS, fixture dan dua paket terlindungi cocok. | PASS baseline dan kandidat lengkap. | PASS baseline dan kandidat Wi-Fi. |
| Korpus tipologi dan ranking sebelum LIMIT | PASS untuk skenario 500/10.002 dan probe UI. | PASS skenario Quick/Deep dan ranking pada dua ukuran. | PASS pada dua ukuran. |
| Ambang Quick/Deep absolut | PASS pada skenario terukur di putaran 3. | FAIL, empat kondisi stress. | FAIL, tiga kondisi stress. |
| Scan dan commit | PASS scan. FAIL target commit 10% pada stress; toleransi belum disetujui. | PASS scan dan commit pada fixture. | PASS kedua ukuran. |
| Integritas, baris yang dipilih, hasil UI dan setelan | PASS pada skenario yang terukur. | PASS integritas benchmark dan pengulangan UI. | PASS integritas kedua ukuran dan UI Wi-Fi. |
| Tap kamera fisik, skenario refresh berat dan penyelesaian facet | NOT RUN dalam fixture benchmark utama. | NOT RUN dalam fixture benchmark utama. | NOT RUN. |
| Rollout mandiri | BLOCKED karena milestone OPEN. | Tidak berlaku. | Tidak berlaku. |

Gerbang perangkat wajib tetap berlaku. Baseline ulang Realme
menghasilkan Quick `xabun` p95 6.053,6 ms pada 10.002 SKU
(median 6.015,5 ms) serta Deep `xabun` 4.790,7 ms p95. Kedua angka
melampaui kebijakan bertingkat. Angka dasar ini dipisahkan dari
hasil kandidat putaran 3 yang selesai.

## Riwayat percobaan Ethernet dan USB

Setelah reboot yang dikerjakan
Pemilik, DV8910 sempat merespons normal dan menampilkan viewer CCTV
sebagai aktivitas yang dilanjutkan. Satu force-stop berhasil. Pemeriksaan
direktori data fixture yang sudah ada mengalami timeout sebelum
pemasangan. Percobaan membuka kembali Onvier juga timeout. Keadaan feed
tidak dapat diverifikasi melalui ADB dan Pemilik diminta membuka viewer
secara lokal. Pemilik kemudian meminta agar Onvier tidak perlu dibuka
selama pengujian dan mengizinkan force-stop langsung setelah reboot
kedua. Uptime 37,46 detik dan penghentian terverifikasi; fixture baseline
mencapai eksekusi uji. [Audit CCTV awal](evidence/m584/dv-cctv-audit.json).
## Penerimaan Realme C11 dan DV8910

Baseline dan kandidat Realme adalah kombinasi fixture dan mode build yang
sama, masing-masing dengan 360 sampel. Tidak ada timeout pada kedua run
lengkap. UID dan 8.290 sidik jari awal paket integrasi cocok, dan paket
operasional maupun mandiri absen. Tidak ada ANR pada PID fixture benchmark yang tercatat. Quick check dan foreign key lulus pada kedua ukuran. Kandidat
mempertahankan 13/13 target di posisi satu, dan menolak keempat input
negatif. `Minyak Sania` berada di posisi pertama ketika cache siap.
[Bukti baseline](evidence/m584/realme-baseline.json) ·
[Bukti kandidat](evidence/m584/realme-round3.json).
Uji UI Realme terpisah berhasil memasang dan meluncurkan fixture. ADB
putus sebelum marker hasil dan audit akhir, sehingga uji UI **BLOCKED**.
[Audit uji UI Realme](evidence/m584/realme-routes.json).

| SKU | Kueri/operasi | Baseline median / p95 | Kandidat median / p95 | Δ p95 ms (%) |
| ---: | --- | ---: | ---: | ---: |
| 500 | scan | 297,2 / 416,6 | 303,9 / 378,1 | -38,6 (-9,3%) |
| 500 | commit | 377,6 / 401,4 | 323,5 / 350,1 | -51,4 (-12,8%) |
| 500 | Quick `s` | 446,4 / 457,9 | 496,8 / 509,4 | 51,4 (11,2%) |
| 500 | Deep `s` | 304,4 / 363,3 | 318,0 / 358,1 | -5,2 (-1,4%) |
| 500 | Quick `sa` | 414,2 / 428,5 | 414,5 / 434,3 | 5,9 (1,4%) |
| 500 | Deep `sa` | 285,9 / 314,5 | 282,7 / 319,5 | 5,0 (1,6%) |
| 500 | Quick `sabun` | 441,4 / 457,5 | 437,7 / 463,0 | 5,5 (1,2%) |
| 500 | Deep `sabun` | 727,4 / 815,9 | 541,6 / 587,9 | -228,0 (-27,9%) |
| 500 | Quick `xabun` | 1102,6 / 1136,5 | 968,5 / 981,5 | -155,0 (-13,6%) |
| 500 | Deep `xabun` | 558,0 / 623,9 | 522,8 / 540,0 | -83,8 (-13,4%) |
| 500 | Quick `z` | 415,0 / 430,5 | 479,6 / 498,0 | 67,5 (15,7%) |
| 500 | Deep `z` | 259,2 / 292,3 | 267,0 / 307,8 | 15,5 (5,3%) |
| 10.002 | scan | 328,0 / 378,8 | 326,5 / 363,6 | -15,2 (-4,0%) |
| 10.002 | commit | 342,6 / 393,6 | 340,5 / 389,8 | -3,8 (-1,0%) |
| 10.002 | Quick `s` | 1003,9 / 1056,7 | 1320,5 / 1432,5 | 375,9 (35,6%) |
| 10.002 | Deep `s` | 1072,0 / 1160,8 | 1116,7 / 1303,1 | 142,3 (12,3%) |
| 10.002 | Quick `sa` | 825,1 / 846,3 | 1420,6 / 1456,1 | 609,8 (72,0%) |
| 10.002 | Deep `sa` | 2087,3 / 2107,4 | 1178,7 / 2091,5 | -15,8 (-0,8%) |
| 10.002 | Quick `sabun` | 789,6 / 821,3 | 778,9 / 841,5 | 20,1 (2,4%) |
| 10.002 | Deep `sabun` | 3341,1 / 3628,4 | 4646,7 / 4954,2 | 1325,8 (36,5%) |
| 10.002 | Quick `xabun` | 6015,5 / 6053,6 | 3523,1 / 3570,7 | -2482,9 (-41,0%) |
| 10.002 | Deep `xabun` | 4752,6 / 4790,7 | 4672,1 / 4987,7 | 197,0 (4,1%) |
| 10.002 | Quick `z` | 1011,2 / 1079,3 | 2025,6 / 2115,3 | 1036,0 (96,0%) |
| 10.002 | Deep `z` | 854,4 / 1450,7 | 888,3 / 924,3 | -526,3 (-36,3%) |

Pada stress Realme, Quick `z` (2.115,3 ms) dan `xabun` (3.570,7 ms)
melampaui ambang 1.800 ms. Deep `sabun` (4.954,2 ms) dan `xabun`
(4.987,7 ms) melampaui ambang 3.000 ms. P95 scan dan commit tidak
melampaui baseline. Quick `sa` tetap di bawah batas absolut, namun naik
609,8 ms pada p95. Median juga naik dari 825,1 ke 1.420,6 ms.
Puncak RSS baseline 240,2 MiB dan kandidat 241,3 MiB. Pada stress,
frame >32 ms 797/37.488 dan 763/39.147.

DV8910 menyelesaikan 360 catatan timing baseline; integritas 500 SKU
tercatat lulus. Untuk stress, marker `quick_check` dan akhir uji tidak
terambil. P95 baseline Quick/Deep `xabun` masing-masing 5.858,6 dan
4.151,8 ms. Setelah koneksi pulih, UID, hash APK dan 10.323 fingerprint
awal cocok. Pada upaya kandidat berikutnya, ADB macet saat membaca SHA-256
APK yang terpasang dan tidak mencapai instalasi. Tanpa kandidat DV8910
tidak ada perbandingan performa yang sah. Baseline dicatat sebagai bukti
terukur parsial. [Baseline DV8910](evidence/m584/dv-baseline.json) ·
[Audit reboot kedua](evidence/m584/dv-reboot-retry.json) ·
[Audit pemulihan ADB baseline DV8910](evidence/m584/dv-baseline-reconnect.json) ·
[Audit upaya kandidat](evidence/m584/dv-candidate-audit.json).

Viewer CCTV aktif sebelum baseline dan berhasil dihentikan sesuai arahan.
Setelah baseline, aktivitas Onvier teramati aktif lagi. Pada uji kandidat
viewer dihentikan sekali saat aktif. ADB timeout pada permintaan membuka
kembali viewer, sehingga aktivitas/tayangan setelah upaya kandidat belum
terverifikasi. Tidak ada perubahan konfigurasi perangkat oleh Codex.

Tiga putaran optimasi telah terpakai. Kandidat Pengaturan dan ranking
menunjukkan hasil yang dimaksud untuk kasus terukur. Penerimaan kandidat
secara keseluruhan masih **OPEN** karena pelanggaran batas absolut Realme,
perlambatan Deep normal di Poco, ambang relatif commit Poco yang terlewati
tipis serta gerbang DV8910 yang belum lengkap. Toleransi commit saja
tidak menyelesaikan gerbang lain. APK mandiri `.skybee` belum diperbarui.

## Validasi Wi-Fi dan bukti terbaru

Pada 2 Januari 2027, Kinhank G1 / DV8910 menggunakan Wi-Fi Tenda
dengan eth0 tanpa carrier sesuai [kebijakan perangkat](../AGENTS.md).
Sebanyak 60/60 echo lulus, rerata 53,91 ms, p95 63,383 ms, tanpa timeout.
Shell kompleks, push dan pull 8 MiB dengan SHA-256 identik serta cleanup
lulus. Push pertama sukses tetapi harness mengharapkan stdout, sementara
ADB mengirim statistik ke stderr. Hanya transfer diulang setelah koreksi.
Tidak ada diagnosis Ethernet baru atau klaim stabilitas jangka panjang.

[Bukti baseline Wi-Fi](evidence/m584/dv-base-wifi-run.json) dan
[kandidat](evidence/m584/dv-final-wifi-run.json) memakai
[APK profile yang sama dengan dua perangkat lain](evidence/m584/builds.json),
+93 dan +94 skema V94. Instalasi in-place termasuk transfer memerlukan
202,68 dan 199,42 detik. Startup dingin Android 3.216 dan 3.353 ms.
UID dan 10.323 fingerprint awal tetap cocok. Paket mandiri dan operasional
tidak terdaftar pada DV8910. Masing-masing run menghasilkan 360 sampel unik,
tanpa timeout, tanpa ANR tercatat, dengan quick_check dan foreign_key_check
lulus pada kedua ukuran serta marker akhir sukses. RSS puncak stress
288,8 dan 287,4 MiB. Frame >32 ms tercatat 243/33.926 dan 264/34.844.

Pada kandidat, statistik kosong menempatkan Sabun pertama. Sesudah
pemanasan, Quick dan Deep menempatkan Minyak Sania pertama. Pada 10.002
SKU, tujuh substitusi tetangga S mengenai Sabun, sedangkan jabun, mabun,
xabn dan xqbun tidak. Quick xabun membaik namun melewati 1.800 ms.
Deep sabun memburuk 36,29%. Kedua Deep sabun dan xabun melewati 3.000 ms.
Quick z naik 101,88% dan sa naik 53,70% walau di bawah batas keras.
Penerimaan memerlukan keputusan anggaran Pemilik untuk menelusuri biaya
ranking, jalur hasil pertama dan Deep normal. Tidak ada optimasi baru.

Waktu pada perangkat dalam ms. B/K berarti baseline/kandidat.
PASS menilai batas absolut pencarian atau kenaikan scan/commit ≤10%.
Selisih kecil tidak membuktikan percepatan.

| SKU | Jalur | Baseline median / p95 | Kandidat median / p95 | Delta p95 | n dan timeout B/K | Gerbang |
|---:|---|---:|---:|---:|---|---|
| 500 | quick `s` | 446.0 / 450.8 | 495.3 / 518.2 | +67.3 (+14.93%) | 30/30, 0/0 | PASS |
| 500 | deep `s` | 236.9 / 296.1 | 262.5 / 293.1 | -3.0 (-1.01%) | 30/30, 0/0 | PASS |
| 500 | quick `z` | 419.8 / 440.7 | 466.6 / 495.2 | +54.5 (+12.36%) | 30/30, 0/0 | PASS |
| 500 | deep `z` | 195.4 / 247.6 | 234.8 / 296.6 | +48.9 (+19.77%) | 30/30, 0/0 | PASS |
| 500 | quick `sa` | 418.7 / 434.0 | 416.4 / 427.7 | -6.3 (-1.45%) | 30/30, 0/0 | PASS |
| 500 | deep `sa` | 219.6 / 271.8 | 227.5 / 258.8 | -13.0 (-4.78%) | 30/30, 0/0 | PASS |
| 500 | quick `sabun` | 411.1 / 433.0 | 410.6 / 436.6 | +3.6 (+0.83%) | 30/30, 0/0 | PASS |
| 500 | deep `sabun` | 713.8 / 761.0 | 577.9 / 609.4 | -151.6 (-19.92%) | 30/30, 0/0 | PASS |
| 500 | quick `xabun` | 1175.8 / 1205.8 | 1054.8 / 1089.4 | -116.4 (-9.65%) | 30/30, 0/0 | PASS |
| 500 | deep `xabun` | 626.2 / 657.9 | 561.8 / 595.4 | -62.5 (-9.50%) | 30/30, 0/0 | PASS |
| 500 | scan | 222.3 / 269.8 | 206.1 / 254.8 | -15.1 (-5.58%) | 30/30, 0/0 | PASS |
| 500 | commit | 318.4 / 344.6 | 293.6 / 312.3 | -32.2 (-9.36%) | 30/30, 0/0 | PASS |
| 10002 | quick `s` | 845.2 / 900.2 | 1098.7 / 1142.3 | +242.1 (+26.89%) | 30/30, 0/0 | PASS |
| 10002 | deep `s` | 655.9 / 1048.6 | 891.5 / 980.1 | -68.5 (-6.53%) | 30/30, 0/0 | PASS |
| 10002 | quick `z` | 746.6 / 794.3 | 1517.5 / 1603.6 | +809.3 (+101.88%) | 30/30, 0/0 | PASS |
| 10002 | deep `z` | 632.2 / 1039.7 | 658.5 / 713.7 | -326.0 (-31.36%) | 30/30, 0/0 | PASS |
| 10002 | quick `sa` | 661.9 / 724.9 | 1059.3 / 1114.1 | +389.2 (+53.70%) | 30/30, 0/0 | PASS |
| 10002 | deep `sa` | 792.4 / 1368.8 | 808.1 / 1410.7 | +41.9 (+3.06%) | 30/30, 0/0 | PASS |
| 10002 | quick `sabun` | 935.6 / 963.3 | 930.9 / 973.3 | +10.1 (+1.04%) | 30/30, 0/0 | PASS |
| 10002 | deep `sabun` | 2832.8 / 3127.9 | 3996.5 / 4263.1 | +1135.2 (+36.29%) | 30/30, 0/0 | FAIL |
| 10002 | quick `xabun` | 5095.9 / 5289.1 | 3086.3 / 3229.5 | -2059.5 (-38.94%) | 30/30, 0/0 | FAIL |
| 10002 | deep `xabun` | 4045.4 / 4147.2 | 4015.4 / 4127.2 | -20.0 (-0.48%) | 30/30, 0/0 | FAIL |
| 10002 | scan | 207.4 / 235.4 | 212.5 / 234.1 | -1.3 (-0.56%) | 30/30, 0/0 | PASS |
| 10002 | commit | 289.8 / 303.9 | 289.9 / 314.6 | +10.7 (+3.51%) | 30/30, 0/0 | PASS |

### Kepatuhan UI/UX pada pengulangan

[Realme C11 via USB](evidence/m584/realme-ui-usb.json) dan
[DV8910 via Wi-Fi](evidence/m584/dv-ui-wifi-run.json) lulus UI v2.
Bukti terdahulu Poco tetap berlaku pada SHA-256 UI yang sama.
Pada tema Emerald gelap ID, tampilan potret dan lanskap memperlihatkan
Minyak Sania di atas Sabun, koreksi xabun ke Sabun dengan penanda
Kata yang mirip, serta font szie ke Ukuran font. Tidak ada perubahan UI
pada run ini. Bukti ini terbatas pada skenario yang ditangkap.

| Perangkat | Satu huruf | Typo | Pengaturan |
|---|---|---|---|
| Realme | [Urutan](evidence/m584/realme-kasir-satu-huruf.png) | [Saran](evidence/m584/realme-kasir-kata-mirip.png) | [Koreksi](evidence/m584/realme-pengaturan-koreksi.png) |
| DV8910 | [Urutan](evidence/m584/dv-kasir-satu-huruf.png) | [Saran](evidence/m584/dv-kasir-kata-mirip.png) | [Koreksi](evidence/m584/dv-pengaturan-koreksi.png) |

Instalasi UI Realme dan DV8910 masing-masing 14,287 dan 198,987 detik,
startup dingin 8.246 dan 3.415 ms. Seluruh fingerprint awal (8.290 dan
10.323) serta UID cocok. Paket integrasi +94 dipertahankan dan dihentikan.
DV8910 semula Dreaming. Stay-awake sementara 0 → 7 → 0 terverifikasi.
Onvier tanpa PID di awal dan akhir, tidak dihentikan atau dibuka.
Isi tayangan tidak diperiksa. Status M5.8.4 tetap OPEN, rollout tidak
dijalankan dan versi mandiri Poco tetap +93.
