# M5.11 · Multisatuan adaptif

**Status CLOSED.** Versi 0.5.11+52 memakai skema 68. APK final terverifikasi
dan paket `.skybee` lulus pembaruan in-place pada Poco F6.
Baseline GitHub `ed7af12` memakai 0.5.10+51 dan skema 67. M5.10 dan
M5.10.1 tetap CLOSED. Payment & Loyalty ditunda tanpa nomor baru. Fondasi
Advanced Reporting & Analytics tetap pada M5.10.

## Implementasi dan keputusan

- Satu baris keranjang per SKU menyimpan total dasar dan pilihan satuan.
  Pemilihan satuan langsung memakai faktor snapshot. Barcode dasar tetap
  menambah satu unit dasar. Harga khusus bersaing dengan kandidat mesin
  M5.10, termasuk ketika satu SKU memuat beberapa satuan.
- Baris penjualan tetap satu per SKU. Struk membaca rincian dari snapshot.
  Retur satuan hanya mengambil alokasi pada satuan transaksi tersebut.
  Retur pecahan fisik memakai saldo bagian yang tersedia. Rentang retur
  disimpan untuk memeriksa batas kumulatif, nominal dan HPP saat restore.
- Penerimaan dan stok awal memakai perkalian biaya per baris sebelum
  menghitung HPP dasar. Opname menyimpan rincian hitung dan memosting
  penyesuaian dalam unit dasar. Faktor dan revisi diperiksa kembali.
- CSV/XLSX produk V2 menambah sel `Multisatuan (JSON)` atau
  `Multiple units (JSON)`. Contoh satu isi sel ialah
  `[{"label":"Dus","factor":24,"priceMinor":60000,"barcode":"00001234","purchase":true,"sale":true}]`.
  `priceMinor` mengikuti mata uang toko. Barcode harus berupa teks. Sel
  kosong mempertahankan satuan yang sudah ada. Header resmi V1 tetap dibaca.
- Gudang LAN meminta kemampuan `unitsVersion=1`. Host mengirim label,
  faktor, identitas dan revisi satuan pembelian. Host memeriksa fakta itu
  saat posting. Klien memeriksa kemampuan host sebelum mengirim muatan
  satuan yang disimpan. Jalur LAN yang sudah ada berfokus pada penerimaan.

## Matriks keputusan MU

| ID | Penerimaan dan bukti |
| --- | --- |
| MU01 | PASS fixture. SKU menggunakan satu saldo dasar dengan relasi `product_units`. |
| MU02 | PASS fixture kelompok. Varian dan ukuran tetap menjadi metadata SKU, termasuk 125 ml dan 250 ml. |
| MU03 | PASS fixture. Faktor bulat, label, harga nullable, barcode teks dan konflik kode diperiksa. |
| MU04 | PASS fixture. Flag beli/jual, unit nonaktif dan snapshot historis diperiksa. |
| MU05 | PASS widget Windows. Form barang menambah dus jual dengan konversi dan barcode, mempertahankan saldo, serta dapat dibaca lewat scan persis. |
| MU06 | PASS fixture. Stok awal, penerimaan, draft dan opname memakai jumlah dasar gabungan. |
| MU07 | PASS fixture. Saldo, HPP, batch, expiry dan ledger bekerja dalam unit dasar. |
| MU08 | PASS fixture. Default kandidat, preview massal, penjagaan revisi, barcode dan SKU di luar pilihan diperiksa. |
| MU09 | PASS layanan dan widget. Satu hasil per SKU, aksi eceran, pemilih ambigu dan perubahan ke dus tanpa pindai kode dus. |
| MU10 | PASS resolver persis dan simulasi input IME/kamera. Pemindai dan kamera fisik M5.11 **NOT RUN**, jalur perangkat lama memakai bukti milestone asal. |
| MU11 | PASS layanan. Alias, ambiguitas, unit nonaktif/khusus pembelian, pagination Global/Scoped dan penolakan cursor lintas scope diperiksa. |
| MU12 | PASS harga adaptif. Eceran, tier, dus dan gabungan diperiksa. Kandidat promo, kategori dan hak menimpa menggunakan regresi M5.10 yang sudah diterima. |
| MU13 | PASS fixture. Draf campuran 39 dasar Rp101.000 dan proteksi faktor usang. |
| MU14 | PASS fixture. Struk teks/PDF/thermal dan retur memakai snapshot. Ekspor mencocokkan jumlah dasar, biaya, label historis dan rekonsiliasi. |
| MU15 | PASS fixture dan rollout V67→V68. Faktor pembelian, draf dan jumlah dasar manual V67 dipertahankan. Seluruh fakta pada 139 tabel lama cocok. |
| MU16 | PASS layanan. Keempat preset menjaga identitas, harga, faktor dan saldo, dengan eligibility mengikuti sakelar. |
| MU17 | PASS CSV/XLSX V2 dan kolom eksternal ID/EN terarah, restore Android/Web dan negosiasi penerimaan LAN. Opname LAN tetap di host. |
| MU18 | PASS diterima pengguna. Retest ARM32 10.002 SKU memenuhi ambang Quick/Global, fixture inti tiga perangkat. |
| MU19 | PASS terarah atas izin ekspor, snapshot, integritas dan retry. Regresi Windows dan rerun asersi dicatat terpisah. |
| MU20 | PASS cakupan. Faktor diskret langsung ke dasar. Saldo kemasan tersegel dan berat pecahan di luar cakupan. |

## Matriks pengujian

| ID | Status dan batas bukti |
| --- | --- |
| T01 | PASS bukti dipakai ulang. Migrasi V67→V68 SQLCipher lulus di tiga perangkat, dan restore Aman V67→V68 lulus di Poco. |
| T02 | PASS kode dan identitas, flag, konflik dan snapshot. Empat preset serta form penambahan satuan diuji terarah. |
| T03 | PASS bukti dipakai ulang. Batch kandidat, ukuran terpilih, ID unik dan penolakan preview usang. |
| T04 | PASS bukti dipakai ulang. Stok awal 145 dasar, rollback faktor usang serta biaya gratis dan belum diketahui. |
| T05 | PASS fixture inti 257 dasar Rp517.500. Windows juga lulus koreksi penerimaan dan retry retur pemasok memakai faktor asal. |
| T06 | PASS bukti dipakai ulang. Hitung 140 dibanding 145, penyesuaian −5, kamera sintetis serta lebar 320 px dan skala teks 2×. |
| T07 | PASS layanan dan IME untuk dasar, unit, dan eligibility. Pemindai/kamera fisik M5.11 **NOT RUN**. |
| T08 | PASS Quick alias, kecocokan nama persis dan pemilih ambigu. Uji widget menggunakan scan dasar dan pilihan nama. |
| T09 | PASS pagination Global dan Scoped pada fixture multisatuan, termasuk batas cursor serta unit nonaktif/khusus pembelian. Gerbang katalog besar Global memakai bukti Android. |
| T10 | PASS fixture 39 dasar Rp101.000, draf bertahan dan perubahan faktor meminta tinjauan sebelum checkout. |
| T11 | PASS Windows. 24 eceran Rp67.200, dus Rp60.000, gabungan Rp68.400 dan penolakan stacking promo yang lebih mahal. Kategori/tier/promo lainnya memakai bukti M5.10. |
| T12 | PASS commit/retry dan retur dengan faktor asal, serta struk teks/PDF/raster thermal. Ekspor terarah memeriksa 27 dasar terjual, 118 dasar tersisa dan HPP. |
| T13 | PASS CSV/XLSX V2, awalan nol, saldo tujuan nol dan status satuan. Uji kolom eksternal ID/EN serta kemasan legacy lulus Windows. CSV resmi juga lulus Chrome dalam putaran terdahulu. |
| T14 | PASS bukti dipakai ulang. Loopback TLS, unit barcode, host lama, revision, putus sambung dan retry. |
| T15 | PASS bukti dipakai ulang. Restore Aman/Sederhana V68 pada tiga perangkat, Aman V67→V68 dan restore Web dengan pembukaan ulang. |
| T16 | PASS diterima pengguna setelah retest. Putaran sebelum optimasi **FAIL** pada ambang pencarian hangat. |
| T17 | PASS alur inti Chrome terdahulu dan UI ID/EN, startup build final Chrome, validasi APK, dan rollout Poco beserta audit migrasi. |

## Bukti Android inti

APK debug `com.example.kasir_app.integration` +52, skema 68, SHA-256
`3cb9a6bc265a12c176a6b56a095e8f150e6cc33260df6ca2abf93f5650026fd9`.
Ini checkpoint inti sebelum penerimaan lengkap. Hasil ketiga perangkat sama:
24 dasar pada kemasan lama, penerimaan 257 dasar senilai Rp517.500, saldo
setelah penerimaan 402 dasar, penjualan 39 dasar senilai Rp101.000.

| Perangkat | Fixture SQLCipher | Sidik jari awal paket fixture cocok | ANR tercatat |
| --- | --- | --- | --- |
| Poco F6 | PASS | 1.976 | 0 |
| Realme C11 | PASS | 277 | 0 |
| DV8910 | PASS | 1.793 | 0 |

Runner memasang fixture in-place, memeriksa signer dan UID, kemudian
memulihkan APK fixture awal. Pada Poco, enam berkas paket operasional dan
122 berkas `.skybee` cocok. Paket terlindungi absen dari Realme dan DV8910.
Putaran pertama gagal pada nama namespace kunci sintetis pada Realme dan DV.
Setelah namespace diperbaiki, hasil inti lulus seluruh perangkat. Paket
`.skybee` tetap pada versi terverifikasi M5.10.1 selama pemeriksaan ini.

## Gerbang penutupan

Pengguna menerima hasil Quick dan Global Deep terbaru serta selisih sekitar 10 ms untuk barcode dasar Realme pada beban terukur. Gerbang akhir memakai pengujian terarah, build kandidat dan audit startup in-place Poco. Bukti fisik printer, SAF, biometrik, dan akun Drive dirujuk dari milestone asal.

## Checkpoint jeda · 18 Desember 2026

Pengguna meminta jeda sekitar 04.00 WIB untuk mematikan PC. Cabang kerja
`codex/m511-multi-unit` tetap OPEN. Tidak ada rollout `.skybee` dan belum
ada integrasi ke `main`. Simpan bukti yang sudah ada, lalu kerjakan hanya
celah yang belum lulus saat sesi dilanjutkan.

APK fixture kedua +52 `05aa5ed1bbd92575d65a8ab10f5789ba4dc4b0c78c64b126c632fbb09ee14881`
PASS di ketiga perangkat, termasuk stok awal 145, penerimaan 257 dasar
Rp517.500, penjualan 39 dasar Rp101.000, retur satuan setelah perubahan
faktor, opname 140, serta restore Aman dan Sederhana. Runner memulihkan
semua APK fixture awal dan cocok dengan seluruh sidik jari awal paket
fixture. Enam berkas operasional dan 122 berkas `.skybee` Poco cocok.
[Bukti terstruktur](evidence/m511/fixture-summary.json).

| Perangkat | V67 dasar | V68 dasar SKU lama | V68 dasar SKU multisatuan | V68 pack |
| --- | --- | --- | --- | --- |
| DV8910 | 119,570 ms | 97,542 ms | 90,355 ms | 99,047 ms |
| Realme C11 | 515,434 ms | 482,939 ms | 566,633 ms | 570,202 ms |
| Poco F6 | 499,196 ms | 498,458 ms | 484,114 ms | 565,392 ms |

Angka p95 berasal dari 20 sampel hangat pemanggilan resolver lalu penambahan
draf pada katalog kecil dalam APK debug yang sama. Jalur V67 memakai
koordinator berskema V67. Angka ini berbeda definisi dan beban dari gerbang UI
M5.10. Uji A/B UI dan katalog sekitar 10.000 SKU tetap terbuka.

Windows menjalankan 40 tes terarah katalog, pencarian, LAN dan multisatuan
sebelum perubahan retur terakhir. Sebelas tes terarah harga dan multisatuan
lulus setelah perubahan retur. APK operasional AOT +52 beridentitas
`com.example.kasir_app`, dengan tiga ABI, signer terverifikasi dan alignment
16 KiB. SHA-256 `0d212f2cb5108095b259669f2e54b16e5eeb4f6956c87d5b8076eede1f60ca7f`.
Artefak itu mendahului perubahan terakhir pada pembulatan persen dan indeks
keluarga nama satuan. Simpan sebagai bukti build checkpoint.

Regresi luas dihentikan saat sekitar 425 lulus, dua skip dan lima kasus
gagal atau timeout. Perbaiki dua regresi yang teridentifikasi sebelum retest:
ketukan jumlah eceran kini menunggu pembacaan unit yang perlu dibundel pada
snapshot keranjang, dan DTO detail menaruh objek unit di peta mentah sehingga
perbandingan metadata tersembunyi gagal. Ulang kasus timeout KDF/otorisasi
secara terarah tanpa beban build paralel. Analyzer awal mencatat delapan
temuan lint, termasuk fallback null pada label ukuran. Build Web dijeda dan
smoke browser belum dijalankan. Jalankan pemeriksaan perubahan terakhir dan
build kandidat baru sebelum meneruskan gerbang perangkat dan rollout.

## Penerimaan setelah sesi dilanjutkan

Perbaikan Windows memasukkan pilihan satuan dalam pembacaan keranjang
terbatas yang sudah ada dan menjaga daftar satuan bertipe di luar peta
metadata produk. Label unit dasar bebas ikut round-trip pada header resmi
V2. Parser legacy tetap meminta interpretasi eksplisit untuk nilai ambigu.
Editor stok awal menangani satuan konfigurasi pada baris pertama, serta
menampilkan konversi dan total jumlah dasar sebelum simpan. Editor opname
meneruskan barcode satuan dari kamera dengan guard rute dan izin yang sama.

Chrome pada profil sementara dan server loopback membuka aplikasi Web
standar sampai layar penyiapan. JavaScript build standar dengan indeks
Quick Search memakai SHA-256
`fd3520e04573780f55c94c91a12d77977a3e5903aeab47f5a7111d8704305429`.
Smoke standar mencatat permintaan fallback
Noto Sans Symbols lokal dengan respons 404. Uji alur layanan browser
terpisah selesai tanpa error JavaScript, kegagalan permintaan lokal atau
permintaan eksternal. Fixture membuat SKU dua satuan, menerima 24 dasar,
menjual 33 dasar seharga Rp85.000, menyalin katalog CSV ke saldo tujuan nol,
lalu membuka kembali hasil restore dengan saldo 115 dasar dan integritas
SQL lulus. [Bukti Web](evidence/m511/web-flow.json).

Fixture profil ARM64 terpisah memulihkan arsip Backup Aman yang dibuat
oleh koordinator V67 ke target V68 pada Poco F6. Saldo 24 dasar, satuan
kemasan 12, riwayat stok dan penerimaan lama serta pemeriksaan integritas
cocok. APK awal fixture, UID dan 2.013 berkas fixture awal cocok. Enam
berkas operasional dan 122 berkas `.skybee` cocok. Putaran debug gabungan
sebelumnya mencapai batas tunggu. Putaran profil hanya menjalankan kasus
restore legacy yang tertunda. [Bukti restore V67](evidence/m511/legacy-restore.json).

Windows mencatat 25 tes lulus pada pemeriksaan form, kamera dan multisatuan.
Putaran terarah terpisah mencatat 22 tes lulus pada stok opname, kamera dan
LAN. Perender peramban diuji dari `integration_test/m511_web_flow.dart`
dengan `--dart-define=KASIR_M511_WEB_FIXTURE=true` pada origin sementara.

APK release operasional +52 `com.example.kasir_app` lolos verifikasi
sertifikat, launcher `MainActivity`, tiga ABI dan alignment ELF/ZIP 16 KiB
untuk 15 pustaka native. SHA-256
`beb28a56cc99a1b58322d9f380671dd4d81111907ed89abd6bc9260c10c0d4bd`.
Artefak `build/m511/skybee-0.5.11+52-operational-indexed.apk` memuat perbaikan
Quick Search dan belum dipasang.

APK mandiri `build/m511/skybee-0.5.11+52-standalone.apk`, paket
`com.example.kasir_app.skybee`, lulus verifikasi build dan identitas.
SHA-256 `571ac1f27ff6fc145cd7c903575260892459f178e6134d31e091eda9d9f6d067`.
Poco F6 masih memakai +51 sambil menunggu hasil gerbang penerimaan.

### A/B barcode dan stres katalog

Fixture profil ARM32 memakai basis data SQLCipher dengan 10.002 SKU,
tanpa aturan promosi tambahan. Kontrol V67 dan V68 memakai SKU serta
barcode yang sama. V68 menambahkan 20.002 definisi satuan, termasuk dua
satuan SKU uji. Setiap sel memuat p95 20 sampel hangat setelah satu
pemanasan. Waktu berjalan dari aksi pencarian IME hingga frame dengan
baris dan jumlah berharga benar. Semua penambahan persis selesai tanpa
dialog. Tes menggunakan input IME sintetis pada perangkat fisik.

| Perangkat | V67 dasar | V68 dasar SKU polos | V68 dasar SKU multisatuan | V68 pack | V68 dus |
| --- | ---: | ---: | ---: | ---: | ---: |
| DV8910 | 214,556 ms | 207,534 ms | 203,690 ms | 204,060 ms | 203,222 ms |
| Realme C11 | 238,362 ms | 230,355 ms | 269,209 ms | 251,618 ms | 252,182 ms |

Checkout layanan tercatat 209,035 ms pada DV8910 dan 249,433 ms pada
Realme untuk satu transaksi setelah pencarian. Quick dan Global Deep
masing-masing 1.391,846 dan 1.176,462 ms pada DV8910 serta 1.629,937 dan
1.460,489 ms pada Realme. Setiap angka pencarian merupakan satu sampel
UI untuk kueri yang menyebut nama barang dan satuan. Quick menunggu
hasil pencocokan lengkap karena tahap terindeks saat itu hanya
memuat kode atau nama persis. Retest memakai tahap pertama terindeks
untuk nama persis dengan sufiks satuan. Pencocokan lengkap dan paging
tetap memakai jalur yang sama.

Retest setara DV8910 lulus. Quick turun dari 1.391,846 ke 427,208 ms.
P95 kontrol V67 201,647 ms lalu V68 193,432 ms. P95 dasar multisatuan,
pack dan dus berturut-turut 213,271, 203,733 dan 215,037 ms. Checkout
layanan membutuhkan 217,167 ms pada satu sampel. Global Deep pertama
tercatat 2.067,121 ms dengan finder yang dibatasi ke rute Deep. Satu sampel
belum menetapkan p95. Runner mengembalikan APK semula, memvalidasi 1.811
berkas fixture awal, dan mencatat nol ANR.

Runner DV8910 memulihkan APK asli dan 1.810 sidik jari awal pada A/B sebelum
perbaikan Quick. Realme
menyelesaikan seluruh asersi fixture dan mencatat nol ANR. Android
menolak pengembalian APK fixture awal dengan `INSTALL_FAILED_INSUFFICIENT_STORAGE`.
Setelah ruang bebas menjadi 3,0 GB dan USB tersambung kembali, SHA-256 APK
terpasang cocok dengan APK fixture awal
`a29202331d0c342d2726ca3c819f68199150801218b7a0a6d517dae3ec9241a7`.
Pembandingan seluruh sidik jari awal sesi tersebut belum tersedia karena
runner berhenti saat rollback. Setelah USB stabil, retest Quick Realme
lulus dan mengembalikan APK asli, UID serta seluruh 295 berkas fixture
awal. Retest mencatat p95 dasar V67 290,556 ms, dasar V68 300,820 ms,
dasar pada SKU multisatuan 344,269 ms, pack 310,357 ms, dan dus 313,378 ms.
Quick turun ke 475,133 ms. Global Deep awal 2.548,808 ms, dan checkout
layanan 288,046 ms. Kedua angka terakhir masing-masing satu sampel.
[Data pengukuran](evidence/m511/ui-benchmark.json).

### Gerbang pencarian hangat

Retest profil ARM32 memakai 10.002 SKU dan 20.002 satuan, satu pemanasan
dan 20 pembukaan berulang Quick → Global Deep untuk kueri yang sama.
Pencarian Quick diukur sampai hasil dan tombol Global dapat diketuk.
Global diukur sampai hasil pada rute Deep. Pada DV8910, Quick median/p95/
maksimum 459,250/1.236,096/1.236,960 ms. Global Deep median/p95/maksimum
2.086,355/2.176,930/2.185,767 ms. P95 Quick melampaui batas ARM32 1.000 ms
dan Global melampaui batas 2.000 ms untuk katalog sekitar 10.000 SKU.
Seluruh asersi fungsi lulus, tidak tercatat ANR, dan APK serta 1.813
sidik jari fixture awal kembali. Realme mencatat Quick median/p95/maksimum
1.406,538/1.445,580/1.448,012 ms dan Global Deep median/p95/maksimum
2.563,110/2.676,994/2.716,068 ms. Seluruh asersi fungsi Realme lulus,
nol ANR tercatat, dan APK serta 296 sidik jari fixture awal kembali.
Rollout tetap tertahan. Kontrak menerima satu retest terarah, lalu meminta
keputusan pengguna sebelum siklus optimasi lanjutan atau perubahan ambang.
Langkah berikutnya ialah mengukur fase pencarian yang menunda hasil hangat
dan membuktikan perbaikannya, atau menerima pengecualian eksplisit untuk
beban ini. [Distribusi pencarian hangat](evidence/m511/warm-search.json).

### Keputusan pengguna dan regresi Windows

Pengguna menerima selisih p95 barcode dasar Realme sekitar 10 ms untuk
fixture 10.002 SKU yang terukur, dari 290,556 ke 300,820 ms. Ambang
Quick dan Global tetap berlaku. Pengguna mengotorisasi satu siklus
diagnosis dan perbaikan pencarian dengan instrumentasi sebelum perubahan.

Regresi Windows selesai dengan 1.215 lulus, 11 skip bawaan, dan satu
kegagalan uji riwayat penerimaan M5.4. Asersi lama membandingkan proyeksi
seluruh kolom pra/pascamigrasi, sehingga mendeteksi dua kolom V68 yang
baru. Pengujian yang diperbaiki tetap mencocokkan semua kolom historis
dan memverifikasi kedua referensi satuan baru bernilai null pada fakta
legacy. Rerun terarah lulus tanpa mengubah perilaku produksi.

### Diagnosis fase Quick dan Global Deep

Fixture profil Android mengukur fase dari input, mulai scheduler, antrean
koordinator, SQL terindeks, SQL kecocokan lengkap, proyeksi dan publikasi
hasil. Pencatatan hanya hidup pada APK integrasi dengan flag fixture dan
memuat nama fase serta waktu mikrodetik. Pencarian teks yang sama
`synthetic spring water` diukur di V67 dan V68 pada katalog 10.002 SKU.
Enam sampel hangat per skema dipakai sebagai kontrol deskriptif. Kueri
`synthetic spring water carton` di V68 memakai 20 sampel setelah pemanasan.
`carton` memang belum menjadi satuan SKU pada V67.

| Perangkat | Kontrol V67 Quick / Global median | Kontrol V68 Quick / Global median | Kueri satuan V68 Quick median / p95 | Kueri satuan V68 Global median / p95 |
| --- | ---: | ---: | ---: | ---: |
| DV8910 | 477 / 1.426 ms | 457 / 1.595 ms | 450 / 1.158 ms | 2.054 / 2.125 ms |
| Realme C11 | 465 / 1.547 ms | 465 / 1.685 ms | 532 / 1.645 ms | 2.686 / 3.157 ms |

Median SQL lengkap Quick untuk kueri satuan mencapai sekitar 1.020 ms pada
DV8910 dan 1.330 ms pada Realme. Pembacaan terindeks menunggu median di
bawah 1 ms setelah dijadwalkan. Pada sampel Quick paling lambat,
jeda dari input sampai scheduler mulai mencapai 1.013 ms pada DV8910
dan 1.423 ms pada Realme. SQL lengkap yang sudah mulai masih berjalan
saat Quick ditutup untuk membuka Deep. Global menunggu median 972 ms
atau 1.304 ms sejak ketukan sampai lease masuk, lalu SQL Global sendiri
membutuhkan median 1.027 ms atau 1.310 ms. Saat kembali ke Quick,
refocus dapat memulai pembacaan untuk isi lama sebelum input selanjutnya,
sehingga scheduler masih menunggu kerja sebelumnya. Realme mengulang
ekor lambat yang tercatat sebelumnya. Median hangat pada run instrumentasi
lebih rendah dari run awal.

Satu perubahan menargetkan predikat unit yang dipakai Quick dan Global.
Untuk sufiks dengan nama SKU, pemeriksaan indeks menolak label/alias
yang tidak tersedia. Kandidat yang cocok dengan teks SKU memakai indeks
unit per SKU, sehingga kueri tidak perlu membentuk himpunan SKU dari
seluruh kemasan populer. Pencarian unit saja tetap memakai seleksi
berbasis indeks label dan alias. Urutan peringkat, status jual, kebijakan
kemasan, pencarian berbasis grup, serta jalur barcode persis tetap
menggunakan kontrak yang sama. Uji terarah mencocokkan judul persis,
alias, ambiguitas dua kemasan, status nonaktif dan khusus pembelian,
sakelar global, serta basis eceran tanpa pemilih wajib.

### Retest fase setelah optimasi

Fixture yang sama dipakai pada kedua perangkat. Ukuran, kueri, mode
profil, pola pembukaan rute, dan jumlah sampel hangat sama. Tolok ukur
Quick p95 tetap 1.000 ms dan Global Deep p95 tetap 2.000 ms pada katalog
sekitar 10.000 SKU.

| Perangkat | Quick p95 sebelum → sesudah | Global Deep p95 sebelum → sesudah | Median SQL Quick lengkap sebelum → sesudah | Median SQL Global sebelum → sesudah |
| --- | ---: | ---: | ---: | ---: |
| DV8910 | 1.158 → 634 ms | 2.125 → 1.015 ms | 1.017 → 448 ms | 1.027 → 474 ms |
| Realme C11 | 1.645 → 678 ms | 3.157 → 1.115 ms | 1.331 → 515 ms | 1.310 → 519 ms |

Median Quick pada DV8910 naik dari 450 ke 581 ms, sementara p95 turun
dan maksimum retest 671 ms. Median Realme turun dari 532 ke 472 ms.
Median waktu Global dari ketukan ke lease turun dari 972 ke 410 ms pada
DV8910 dan dari 1.304 ke 466 ms pada Realme. Fungsi lulus, nol ANR
tercatat, dan runner mengembalikan APK, UID, serta 1.815 dan 298 berkas
fixture awal. Bukti A/B barcode menggunakan run terdahulu karena jalur
resolver barcode persis tidak berubah.

Pada katalog tambahan, DV8910 dengan 1.002 SKU mencatat Quick/Global
Deep p95 450/379 ms. Realme dengan 5.002 SKU mencatat 490/559 ms.
Masing-masing memakai 20 sampel hangat untuk kueri satuan yang sama.
Runner mengembalikan APK dan mencocokkan 1.816 berkas fixture DV8910
serta 299 berkas fixture Realme. Tidak ada ANR tercatat.

Analyzer bersih. Sembilan belas tes terarah pada empat suite pencarian
dan multisatuan lulus, termasuk urutan judul persis, label/alias,
eligibility, pemilih unit ambigu, dan kontrol grup/ukuran M5.8. Pemeriksaan
tambahan untuk draf usang setelah perubahan faktor dan stok awal
campuran lulus. Status M5.11
tetap OPEN sesuai arahan pengguna. APK `.skybee` Poco F6 masih +51,
dan pemasangan kandidat baru belum dijalankan.
[Bukti fase dan distribusi](evidence/m511/search-phase-diagnosis.json).

Build hasil optimasi terverifikasi untuk paket operasional dan mandiri
0.5.11+52 dengan tiga ABI dan alignment 16 KiB. SHA-256 APK operasional
`04edf31d976fd609b0565fd303bf17d883f884166275f029681a7dbfed2ea9cd`,
APK mandiri `2ea884307ab2e5230ed29946a83eb06565b1ada8e498b9d43a87428609db443b`.
Keduanya berada di `build/m511` dengan akhiran `-search.apk`. JavaScript
Web `d002df50f3d3e827b65c6f4ecfb8083131eb403451ca810a232e7847f2ff130d`
lulus startup Chrome tanpa error runtime. Permintaan fallback fon lokal
tetap tercatat seperti pada build sebelumnya.

Fixture dapat disiapkan melalui `tools/test_android.ps1 -PrepareOnly`
untuk `integration_test/m511_cashier_ui_test.dart`, mode profil ARM32.
Gunakan `KASIR_FIXTURE_BACKGROUND_PAUSED=true`,
`KASIR_M511_SEARCH_ONLY=true`, `KASIR_M511_SEARCH_TRACE=true` dan
`KASIR_M511_CATALOG_SIZE` bernilai 10000, 1000 atau 5000. Runner
memverifikasi marker akhir `M511_UI_RESULT`. Marker `M511_TRACE_SAMPLE`
dan `M511_TRACE_PHASE` menyimpan durasi per percobaan. Kontrol skema lama
dan baru menggunakan kueri teks yang sama dan enam sampel hangat.

## Penerimaan terarah untuk penutupan

Kasir menguji dua jalur Retail First dengan widget Windows. Barcode dasar
menambah 1 botol Rp3.000. **Ubah satuan** menggantinya dengan 1 dus berisi
24 botol seharga Rp60.000. Ketukan nama barang menambah 1 botol tanpa dialog.
Setelah jumlah dus dinaikkan menjadi dua, checkout mencatat 49 botol dan
Rp123.000. Struk menampilkan kedua komponen, snapshot mencatat satuan
dasar `Bottle`, dan saldo turun dari 145 menjadi 96. SKU biasa dan SKU
dengan fitur multisatuan nonaktif tetap menambah eceran langsung.

CSV/XLSX eksternal dapat memakai `Satuan tambahan` / `Additional unit`
dan `Faktor konversi` / `Conversion factor`. Harga jual kemasan, barcode
kemasan serta flag beli/jual dapat dipetakan dalam pratinjau. Barcode
dengan nol awal dipertahankan sebagai teks. Pemetaan label/isi kemasan
lama tetap berlaku. Jika file menggunakan label/isi kemasan bersama harga
atau barcode satuan, pasangan tersebut mendefinisikan satuan tambahan.
Ekspor resmi V2 dan pemulihan definisi lengkap tetap memakai JSON.

Perbandingan dengan kode kasir V67 pada `ed7af12` dan fixture lintas skema
menunjukkan kasir memasukkan jumlah dasar secara manual. Draf 12 dasar
tetap Rp36.000 setelah migrasi. Gudang tetap dapat menerima dua kemasan
lama berisi 12 dasar. Kemasan legacy tidak mendapat harga khusus atau
kelayakan jual otomatis. Empat preset mengubah kelayakan tanpa mengubah
konfigurasi dan saldo.

Windows memeriksa paginasi unit di Global/Scoped, koreksi penerimaan dan
retur supplier menurut snapshot semula, serta ekspor dengan rekonsiliasi
unit dasar dan penolakan akses ketika sesi Pemilik terkunci. Benchmark
perangkat, kampanye migrasi fixture dan backup/restore dipakai ulang.
Regresi luas dan rerun asersi M5.4 tetap dilaporkan terpisah.

Regresi terarah akhir lulus 40 tes pada lima suite Windows. Analyzer lulus
tanpa temuan. APK operasional dan mandiri 0.5.11+52 lulus verifikasi
identitas paket, penanda launcher, sertifikat, ABI ARM64/ARM32/x86_64 dan
alignment 16 KiB. Sertifikat mandiri cocok dengan APK +51 pada Poco.
Startup Chrome lulus tanpa error runtime. Permintaan fallback fon lokal
masih menghasilkan 404, sama dengan baseline Web.

| Artefak akhir | SHA-256 |
| --- | --- |
| APK operasional | `78cd8133f3970435411e7dcce460f521207595ce85d4b16e627de551f36f4ae7` |
| APK `.skybee` | `9a3b60e871efb7119375b5b2f1bccddf564bb3846eb604d3dcaf32b21d034b45` |
| `build/web/main.dart.js` | `edc4e6c8263036710d9761d8d07b49b24e60f04f7f1f346e7794145a24ac1f71` |

## Rollout final Poco F6

Pada 18 Desember 2026, kandidat pada `31b6377` diverifikasi di GitHub
`main`, lalu APK `.skybee` +52 dipasang in-place di Poco F6 Owner dari
versi +51. Sertifikat, identitas paket dan UID tetap cocok. SHA-256 APK
terpasang cocok dengan kandidat. Sebelum startup, 123 berkas yang dicakup
dalam folder database, data aplikasi, preferensi dan `no_backup` cocok.
Cache sementara, basis data WorkManager dan berkas gate runtime berada
di luar perbandingan berkas.

Startup normal mencapai layar dengan navigasi Kasir dan Kelola. Audit
SQLCipher memverifikasi V67→V68, jumlah baris serta sidik jari semua
kolom historis pada 139 tabel, foreign key, dan `PRAGMA quick_check`.
Bukti V67 tetap cocok setelah startup. Smoke memakai startup dan
pembacaan layar tanpa penjualan atau perubahan data toko.
[Bukti rollout](evidence/m511/poco-rollout-52.json).
