# Penerimaan M5.13.2 · Foto produk Android · OPEN

Kandidat `0.5.17+92 / V93` berasal dari `main`
`e597738b8e039cfa9a5125b0239135477f1049c1` (`0.5.17+91 / V92`).
Pekerjaan berada pada cabang `codex/m5132-product-photos`. Produk Android
menggunakan foto opsional dengan bawaan Mati. Mode Katalog dan M5.18
berada di luar lingkup pekerjaan ini.

## Evaluasi eksperimen V71

Rujukan [laporan eksperimen](https://github.com/MuhYusuf93/SkyBee/blob/c69752a0c6be66454d27f3b8788dd7f07cbbbfb0/docs/M5132_PRODUCT_PHOTO_EXPERIMENT.md)
dan [JSON mentah E01–E10](https://github.com/MuhYusuf93/SkyBee/tree/c69752a0c6be66454d27f3b8788dd7f07cbbbfb0/docs/evidence/m5132)
dipertahankan pada commit asal. Atlas sintetis mendukung pemilihan awal
640 px q75. Pada 18 sumber sintetis, median 640/q75 adalah 20.177 B dan
800/q75 31.020 B. Foto toko nyata dan perbandingan 800/q79 tetap memerlukan
pengambilan pada beberapa subjek dan kondisi cahaya. Pemeriksaan kapabilitas
OS pada tiga perangkat tetap memerlukan pembuktian hasil kamera dan lampu melalui uji fisik.

Quick dan Deep historis lulus batas absolut untuk beban yang diukur. Pada
scan/commit, n=5 membuat p95 sama dengan maksimum. Kenaikan median scan
Poco pada sebagian set tetap penting meski ukuran sampel kecil. Penundaan
buatan 3 detik pada percobaan checkout bukan waktu baca normal. Batas cache
JPEG historis 2 MiB tidak mewakili bitmap terdekode, alokasi native atau PSS.
Bukti kinerja V71 hanya digunakan sebagai rujukan metodologi karena kueri,
UI, skema, pengelolaan aset dan proses restore telah berubah. Retest Realme
menunjukkan manfaat menghindari re-encode master; DV8910 masih memerlukan retest setara. Paket pendamping eksperimental terbatas 100 MiB,
serta belum membuktikan pemulihan foto portabel, disk penuh, crash dan
viewport lengkap.

## Implementasi dan keputusan

- Satu generasi aktif per ID produk. V93 menambah referensi SQLCipher
  dengan ID aset, SHA-256, panjang dan dimensi serta satu preferensi toko.
  Satuan memakai ID yang sama. Preset tidak mengubah preferensi. LAN
  mempertahankan DTO lama, dan workspace Web tidak menampilkan foto.
- Kandidat master 640 px sisi panjang, JPEG q75. Thumbnail 160 px q75
  diturunkan dari master. Pemilih dokumen JPEG atau PNG hanya membuka URI
  pilihan, dengan batas historis 10 MiB dan pemeriksaan 12 megapiksel sebelum decode.
  Kamera internal memakai adaptor kamera yang juga dipakai foto nota.
  Pratinjau dan pengolahan berada di memori, tanpa menyimpan foto ke galeri.
  Selama pengambilan, indikator proses berada di slot tetap agar pratinjau
  kamera tetap aktif sampai JPEG diterima. Retest gelap di Poco F6 lulus.
  Pemilih sistem dapat mengunci sesi sesuai kebijakan. Berkas pilihan yang
  valid dari aktivitas tersebut ditahan di memori maksimal dua menit dan
  baru diproses melalui **Buka berkas terpilih** setelah otorisasi inventaris.
  Batal, sesi baru, perubahan toko atau fitur dimatikan mempertahankan foto
  yang tersimpan.
- Master dan turunan privat memakai AES-GCM dengan kunci instalasi yang
  dikelola penyimpanan rahasia Android. Perlindungan mencakup berkas aset
  yang terlepas dari aplikasi, sedangkan proses aplikasi berwenang dapat
  membaca foto sesuai tujuan fitur. Staging di-flush dan dipromosikan
  sebelum referensi SQL di-commit. Pembersihan setelah commit atau startup
  memegang lease bersama backup, melindungi generasi aktif.
- Tampilan memakai satu pekerja read/decode. Antrean dibatasi menurut ABI
  dan permintaan digabung per produk dan ukuran; hasil lama dibuang saat
  target, rute, atau generasi berubah. Cache UI menyimpan hingga 3 MiB bitmap
  dengan anggaran 6 MiB untuk handle tampilan. Master terkompresi dibatasi
  1 MiB per aset, thumbnail privat 128 KiB, dan byte terkompresi bersifat
  sementara. Kerja gambar berhenti saat checkout, aplikasi di latar belakang,
  pressure, atau daftar sedang bergulir. Foto hilang tetap memakai placeholder.
- Backup manual Aman/Sederhana menyertakan foto hanya bila dipilih. Tink
  mengautentikasi arsip, manifest dan hash snapshot. `photos.bin` memuat satu
  master terenkripsi per rekaman (HKDF dengan konteks khusus foto dan AES-GCM).
  Pemulihan memvalidasi ukuran, dimensi, SHA-256 dan generasi. Master diterbitkan
  pada penyimpanan tujuan tanpa encoding ulang. Jadwal dan retry otomatis
  tetap memakai jalur data bisnis. Tidak ada batas 100 MiB khusus pendamping;
  anggaran mengikuti metadata/batas ruang. Payload host 105.360.369 B
  berisi 205 master lulus tulis dan baca penuh. Arsip ujung-ke-ujung di
  perangkat untuk koleksi sebesar itu masih terbuka.

## Gerbang penerimaan

| ID | Status | Hasil atau pekerjaan tersisa |
| --- | --- | --- |
| E01 | Sebagian | APK fixture terverifikasi. Audit Poco cocok. Lihat hasil perangkat. |
| E02 | OPEN | AF otomatis, pengambilan gelap dengan lampu, serta pilihan dan simpan PNG lulus di Poco F6. Pembatalan pemilih, AF tap, ulang, serta cakupan perangkat lain perlu dilengkapi. |
| E03 | OPEN | Profil dibandingkan pada tiga foto nyata dan bukti sintetis. Uji kamera toko melalui perangkat tetap terbuka. |
| E04 | Sebagian | Migrasi, byte master, placeholder dan checkout diuji pada ketiga perangkat. Restart staging/promosi lulus di Poco F6 dan DV8910. Disk penuh, kegagalan pembersihan dan cakupan restart Realme masih terbuka. |
| E05 | Sebagian | Bawaan Mati V92→V93 pada tiga perangkat, persistensi referensi saat sakelar Mati, serta registry bilingual pada host. Audit preset dan izin peran pada perangkat belum lengkap. |
| E06 | OPEN | Uji host melepas gambar di luar viewport, menahan decode selama checkout dan mengosongkan gambar pada pressure. Penerimaan UI lengkap dan beban perangkat tetap terbuka. |
| E07 | OPEN | Ambang Quick ≤1.000 ms, Deep ≤2.000 ms, foto hangat ≤500 ms dan dingin ≤1.500 ms serta overhead scan/commit ≤10% dipertahankan. Smoke transaksi berikut bukan pengukuran E07. |
| E08 | Sebagian | Ketiga perangkat memulihkan Aman dan Sederhana dengan kunci tujuan independen, serta arsip yang mengecualikan foto. Uji lintas instalasi fisik, arsip besar, disk puncak dan crash belum lengkap. |
| E09 | Sebagian | Host, build APK operasional, build Web rilis serta migrasi dan round-trip workspace pada Chromium lulus. |
| E10 | OPEN | Pemasangan final mandiri menunggu penutupan resmi dan bukti seluruh gerbang. |

## Uji baru dan regresi

Uji host mencakup orientasi, penolakan input, file privat, pembukaan ulang
asset, rekonsiliasi, round-trip serta penolakan payload cacat/terpotong.
Regresi terarah mencakup indeks pengaturan, purge arsip, metadata cadangan,
retry, retensi, penjadwalan, pencarian teks serta checkout idempotent. Run
awal mendapati fixture manifest V93 yang belum menyatakan exclusion foto;
fixture tersebut diperbarui sesuai kontrak dan rerun lulus. Total 68 uji terarah mencakup 20 kombinasi layout foto. Arsip
historis tetap memakai manifest legacy.

Pengujian eksperimen yang relevan dijadikan rujukan bentuk beban dan
pemilihan profil, tanpa mengklaim hasil penerimaan produksi. Bukti historis
struk/printer, aliran harga dan konfigurasi CCTV yang tidak diubah tidak
diulang hanya karena perubahan visual. Regresi terarah checkout mencakup
fakta dan dependensi yang dipakai bersama.

Uji terarah tambahan untuk lampiran nota, logo, serialisasi backup bisnis,
dan rute M5.6.1 lulus 11 uji. Timeout runner 30 detik pada uji nota teratasi
dengan memberi waktu 120 detik untuk suite host tanpa mengubah assertion.
Uji host payload 105.360.369 B lulus, dengan 205 master, waktu penulisan
29,91 detik dan validasi 11,52 detik. RSS maksimum proses host 282.329.088 B
mencakup seluruh interpreter uji. [Bukti](evidence/m5132-production/large-payload-host.json).

Chromium dengan profil dan origin sintetis menjalankan migrasi V92→V93,
ekspor dan restore workspace, lalu memeriksa ulang fakta produk setelah
reload. Pengaturan foto tetap tidak tersedia pada Web.
[Hasil runtime](evidence/m5132-production/web-regression.json).

Uji host pemulihan staging membuat file `.pending` parsial dan memaksa gagal
fsync direktori sesudah promosi. Rekonsiliasi setelah buka ulang mempertahankan
master yang masih direferensikan dan menghapus kedua calon artefak. Uji ini
memodelkan keadaan pada dua titik interupsi. Fixture Poco F6 dan DV8910
juga dihentikan dan dimulai ulang dengan master baru tanpa referensi dan
staging parsial. Setelah relaunch, cleanup menghapus keduanya, master lama
lolos validasi dan barang tetap bisa dijual.
[Audit Poco](evidence/m5132-production/poco-asset-restart.json) ·
[Audit DV8910](evidence/m5132-production/dv-asset-restart.json).
Regresi terarah kamera bersama menjaga ID view selama menunggu JPEG dan
memeriksa hanya satu perintah pause setelah frame diterima. Suite foto,
barcode dan keamanan mencatat 43 PASS dan satu uji arsip host opt-in yang
dilewati pada run ini. Hasil arsip host opt-in tercatat pada bukti tersendiri.
Suite layout berikutnya lulus 21 kasus. Kasus baru memakai JPEG yang
benar-benar terdekode pada viewport lanskap 580 × 320 dp. Gulir melepas
foto awal, checkout menahan pemuatan foto baris terakhir, lalu pressure
menghapus foto dari tampilan sambil mempertahankan teks.

## Kepatuhan UI/UX

Kontrol berasal dari komponen Material, `kasirTheme`, warna skema dan
lokalisasi SkyBee. Slot Kasir/Pencarian Cepat 38 dp, Deep dan Gudang 44 dp,
Favorit 40 dp serta pratinjau 160 dp. Slot noninteraktif dikeluarkan dari
pohon semantik supaya nama produk tetap dibaca oleh kontrol baris. Form,
pengaturan dan backup memakai label ID/EN dan status proses; target sentuh
kontrol tetap mengikuti komponen bersama. Bukti host mencakup overlay
Kasir ID/EN pada 320 px dan skala teks 2×, dari regresi alur lama. Dua puluh kombinasi slot placeholder lulus: lima palet × terang/gelap ×
ID/EN, pada 320 dp dan teks 2×. Semantik nama, aksi, target sentuh dan
dimensi stabil diukur. Tangkapan host Emerald
[terang](evidence/m5132-production/host-photo-slot-light-id.png) dan
[gelap](evidence/m5132-production/host-photo-slot-dark-id.png) memakai
font Roboto dan ikon Material. Rute lengkap dengan foto aktif, keyboard,
lanskap, fokus, serta cakupan perangkat masih wajib. Bukti aktual Poco F6
menunjukkan editor mode gelap ID saat PNG sintetis tampil setelah pemilih
dan PIN serta kembali ke rincian sesudah simpan.
[Tampilan editor](evidence/m5132-production/poco-picker-editor-dark-id.png) ·
[Rincian barang](evidence/m5132-production/poco-picker-saved-dark-id.png).
TalkBack fisik DEFERRED sesuai keputusan Pemilik.

## Perbandingan profil dari foto nyata

| Sampel CC0 | Master 640/q75 | Master 800/q79 | Thumbnail 160/q75 |
| --- | ---: | ---: | ---: |
| Kemasan, 12 MP, cahaya dalam ruang dan orientasi EXIF | 43.210 B | 75.489 B | 4.258 B |
| Pai, cahaya searah, masukan diperkecil setelah batas 12 MP bekerja | 52.081 B | 82.259 B | 6.483 B |
| Botol minuman dengan pantulan kaca dan label kecil | 28.022 B | 43.732 B | 3.529 B |

Pada panel pratinjau 160 px, tepi botol, warna label dan tekstur pai masih
terlihat pada kedua profil. Detail halus pada foil plastik dan teks kecil
tidak terbaca stabil di slot 44 px. Kandidat 640/q75 memakai 36–43% lebih
sedikit byte pada ketiga sampel. Sampel ponsel 12 MP masuk batas tanpa
penyesuaian dan orientasi menjadi tegak. Foto 17,9 MP ditolak sebelum
encoding. Bukti ini mendukung profil awal untuk identifikasi produk.
Uji fisik masih diperlukan untuk fokus, pantulan langsung, kondisi cahaya
toko dan preferensi Pemilik.

[Atlas hasil encode](evidence/m5132-production/host-photo-quality.png) ·
[Ukuran dan waktu host](evidence/m5132-production/host-photo-quality.json).
Sumber yang dikreditkan untuk reproduksi: [Pupujoy — Bag of chips from grocery store](https://commons.wikimedia.org/wiki/File:Bag_of_chips_from_grocery_store.jpg),
[Lisafern — Fruit Pie](https://commons.wikimedia.org/wiki/File:Fruit_Pie.jpg)
dan [DJ Mapping — A glass bottle of Coca-Cola](https://commons.wikimedia.org/wiki/File:A_glass_bottle_of_Coca-Cola.jpg).
Atlas memperkecil dan meng-encode ulang foto. Ketiganya tercatat berlisensi
[CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).
Gunakan `dart run tools/measure_m5132_photo_profiles.dart <masukan> <keluaran>`
dengan nama sumber `chips.jpg`, `pie-original.jpg` dan `glass.jpg`.

## Pembanding awal E07 · 100 SKU

Waktu di bawah p95 dalam ms. Tiap sel Quick/Deep memakai tiga pengukuran
dan tiap sel scan/commit enam. Pengamatan pertama D dapat menyertakan
pembuatan thumbnail dingin; kategori hangat diukur terpisah pada retest. `A` memakai sumber baseline V92 dan
`D` memuat foto normal pada V93. Batas relatif masih OPEN. Kondisi B
(fitur Mati) juga melambat pada Poco karena putaran awal A memiliki
histori penjualan lebih pendek. Retest memakai satu salinan dari fakta
awal yang sama per kondisi agar histori checkout sebanding.

| Perangkat | Quick A → D | Deep A → D | Scan A → D | Commit A → D | Thumbnail D p95 |
| --- | --- | --- | --- | --- | --- |
| Poco F6 | 320 → 362 | 214 → 348 | 119 → 165 | 119 → 162 | 178 |
| Realme C11 | 510 → 533 | 696 → 719 | 317 → 301 | 306 → 304 | 633 |
| DV8910 | Belum diukur pada putaran 100 SKU ini. | — | — | — | — |

Kondisi D-delayed memakai penundaan sintetis 3 detik. Pada Realme,
p95 scan D-delayed 355 ms dan commit 318 ms. Pada Poco, scan 202 ms dan
commit 202 ms. Hasil kecil dan beban awal berbeda, sehingga angka ini
dipertahankan sebagai diagnostik tanpa persetujuan E07.
[JSON ringkasan](evidence/m5132-production/benchmark-100-summary.json).

## Baseline A · 10.000 SKU

Baseline terverifikasi memakai sumber V92, 50 sampel scan/commit dan 20
sampel Quick/Deep pada tiap perangkat. Data kandidat diukur dari checkout
awal yang sama pada masing-masing kondisi. Urutan kondisi kandidat
diputar per putaran.

| Perangkat | Quick p95 ms | Deep p95 ms | Scan p95 ms | Commit p95 ms |
| --- | ---: | ---: | ---: | ---: |
| Poco F6 | 491,4 | 472,9 | 265,1 | 188,0 |
| Realme C11 | 1.217,9 | 1.729,4 | 767,1 | 453,5 |
| DV8910 | 1.042,5 | 1.612,0 | 595,1 | 317,7 |

Quick pada baseline Realme dan DV8910 melewati 1.000 ms pada kueri yang
diuji. Run skala awal gagal pada pemilih widget yang dapat mencocokkan
baris keranjang. Setelah pemilih dan pergantian draf diisolasi, baseline
lulus eksekusi. Kandidat pertama menyegel 10.000 master pada Poco tetapi
gagal mencapai pengukuran karena Android menolak hardlink fixture.
Fixture pengganti memakai tautan direktori terbatas di dalam sandbox
integrasi dan data SQL yang independen per kondisi.
[Baseline Poco](evidence/m5132-production/poco-benchmark-a-10000.json) ·
[Realme](evidence/m5132-production/realme-benchmark-a-10000.json) ·
[DV8910](evidence/m5132-production/dv-benchmark-a-10000.json).

DV8910 menyelesaikan 250 sampel kandidat yang diinterleave, 50 scan dan
commit serta 20 Quick dan Deep per kondisi. Tabel menunjukkan median / p95
nearest-rank dalam ms. Run A terpisah memakai sumber V92.

| Kondisi | Quick | Deep | Scan | Commit |
| --- | ---: | ---: | ---: | ---: |
| A | 751,3 / 1.042,5 | 1.249,5 / 1.612,0 | 486,7 / 595,1 | 297,0 / 317,7 |
| B | 846,8 / 1.104,1 | 1.435,3 / 1.733,9 | 552,3 / 717,1 | 389,2 / 512,7 |
| C | 820,6 / 1.086,1 | 1.444,7 / 1.741,2 | 564,1 / 751,2 | 393,8 / 565,0 |
| D | 876,6 / 1.145,9 | 1.329,6 / 1.752,5 | 562,4 / 777,2 | 384,5 / 537,0 |
| D-delayed | 779,9 / 1.085,6 | 1.425,2 / 1.791,6 | 578,7 / 658,3 | 390,4 / 544,3 |
| E | 837,1 / 1.094,5 | 1.380,1 / 1.732,6 | 560,5 / 759,9 | 381,8 / 492,7 |

D menghasilkan p95 foto pertama 674,1 ms dan hangat 145,1 ms. Quick
melewati 1.000 ms termasuk pada A, sedangkan Deep masih memenuhi 2.000 ms.
P95 D terhadap A naik 30,6% untuk scan dan 69,0% untuk commit. P95 D
terhadap B naik 8,4% dan 4,7%; B sendiri terhadap A naik 20,5% dan 61,4%.
Perubahan beban seluruh run dan perbandingan A terpisah membatasi atribusi
terhadap pipeline foto. Peak RSS 521.240.576 B dan PSS akhir 416.859 KiB
mencakup seluruh proses lima kondisi. Ada 7.342 dari 57.373 frame lebih
dari 32 ms pada run ini dan tidak ada ANR untuk PID yang diuji. E07 tidak
lulus. [Seluruh sampel kandidat DV8910](evidence/m5132-production/dv-benchmark-candidate-10000.json).

Poco F6 juga menyelesaikan 250 sampel, dengan median / p95 dalam ms.

| Kondisi | Quick | Deep | Scan | Commit |
| --- | ---: | ---: | ---: | ---: |
| A | 407,9 / 491,4 | 383,8 / 472,9 | 213,8 / 265,1 | 161,0 / 188,0 |
| B | 409,4 / 502,0 | 413,2 / 502,3 | 276,0 / 324,8 | 224,3 / 267,4 |
| C | 415,9 / 503,3 | 437,1 / 521,4 | 260,8 / 329,4 | 223,2 / 277,1 |
| D | 411,8 / 508,4 | 371,8 / 570,8 | 265,7 / 342,1 | 227,7 / 284,5 |
| D-delayed | 411,3 / 515,6 | 372,3 / 512,0 | 275,2 / 325,3 | 218,1 / 250,1 |
| E | 391,6 / 504,5 | 421,0 / 526,5 | 262,8 / 324,6 | 225,9 / 265,5 |

P95 D foto pertama 278,7 ms dan hangat 142,3 ms. P95 D terhadap A naik
29,0% untuk scan dan 51,3% untuk commit. P95 D terhadap B naik 5,3% dan
6,4%; B terhadap A naik 22,5% dan 42,2%. Peak RSS proses 609.124.352 B,
PSS akhir 406.787 KiB, 13 dari 36.674 frame lebih dari 32 ms dan nol ANR
untuk PID fixture. Ambang overhead E07 belum lulus.
[Seluruh sampel kandidat Poco](evidence/m5132-production/poco-benchmark-candidate-10000.json).

ADB Realme C11 masih mencantumkan perangkat saat shell tidak merespons.
Runner kandidat tidak memperoleh hasil akhir. Pemeriksaan sesi yang baru
juga timeout. Setelah Pemilik meminta cek ulang, shell kembali merespons
dan identitas RMX3231 / Android 11 terverifikasi sebelum retest kandidat.

## Perangkat dan pemasangan

| Perangkat | Smoke terisolasi | Hasil E07 |
| --- | --- | --- |
| Poco F6 | Run kedua lulus migrasi, Aman/Sederhana portabel antarkunci, kode salah, arsip terpotong, restore tanpa foto, dan checkout ketika foto hilang. Audit 6 file paket biasa dan 176 file mandiri identik, bersama UID dan identitas. [JSON](evidence/m5132-production/poco-smoke.json). | OPEN. |
| Realme C11 | Run awal gagal baca balik Foto Aman. Run kedua lulus migrasi, Aman/Sederhana portabel antarkunci, penolakan kode salah dan arsip terpotong, restore tanpa foto, serta checkout dengan foto hilang. Data fixture dan UID cocok. [JSON](evidence/m5132-production/realme-smoke.json). | OPEN. |
| DV8910 (hardware) / AX810 (reported model) / DV8947-KIX (reported device) — Android 11 | `192.168.0.102:5555`. Revalidasi sesudah koneksi pulih menemukan kondisi Awake dan nilai stay-awake 0 sebelum/sesudah. APK lama diverifikasi dari CAS lokal. Smoke lulus V92→V93, Aman/Sederhana, penolakan arsip rusak dan checkout. Proses CCTV teramati sebelum dan sesudah. Keadaan tayang belum terverifikasi. [Transport](evidence/m5132-production/dv-transport.json) · [Smoke](evidence/m5132-production/dv-smoke.json). | OPEN. |

Poco F6, uji fisik kamera. Pemilik melaporkan AF otomatis berfungsi dan
lampu menerangi produk pada pratinjau aktif. Hasil foto tetap gelap pada
APK awal dan percobaan salin tekstur. Indikator progres menggeser indeks
view Android saat pengambilan sehingga view dapat dibuat ulang dan lampu
padam. Kandidat akhir menempatkan progres pada slot tetap dan menggunakan
jalur frame yang sama dengan kamera sebelumnya. Pada APK terisolasi
`db404bc7a26397711266ad171492ada04f4c5afa4c7ccf6f71260f20e804d06a`,
Pemilik mengulang di tempat gelap, mengonfirmasi hasil terang, memilih
**Gunakan foto**, menyimpan dan melihat foto di rincian barang. Audit
pemasangan fixture mencocokkan UID dan berkas paket terproteksi.
[Audit Poco](evidence/m5132-production/poco-camera-stable-view.json).
Pemilik melaporkan autofocus kembali berfungsi. Pada uji pemilih awal,
Android mengembalikan pengguna ke gerbang PIN dan foto lama tetap tampil
sesudah masuk. Pada fixture koreksi, berkas PNG sintetis dipilih dari
Downloads, sesi dibuka kembali dengan PIN dan **Buka berkas terpilih**
menampilkan gambar pengganti di editor. Pemilik menekan **Simpan barang**
dan kembali ke rincian dengan foto pengganti, juga terlihat pada tangkapan
fixture. Pembatalan pemilih belum dikonfirmasi pada fixture koreksi.
[Audit peninjauan](evidence/m5132-production/poco-picker-review.json).

Waktu smoke untuk satu master, dalam detik. Nilai berlaku untuk APK fixture
dan tidak dipakai sebagai ambang performa rilis.

| Perangkat | Backup Aman | Backup Sederhana | Restore Aman | Restore Sederhana |
| --- | ---: | ---: | ---: | ---: |
| Poco F6 | 9,67 | 9,02 | 12,03 | 34,74 |
| Realme C11 | 15,34 | 15,16 | 27,67 | 52,51 |
| DV8910 | 12,87 | 12,95 | 22,42 | 41,13 |

Uji besar awal pada DV8910 menyegel 206 master dan menyelesaikan Backup
Aman beserta pemeriksaan internal dalam 268,86 detik. Sesi fixture kedaluwarsa
sebelum beralih ke Backup Sederhana. Retest memasukkan autentikasi fixture
terpisah sebelum masing-masing operasi sesuai alur aplikasi. Kebijakan sesi
produksi tetap berlaku.

Run awal Poco juga mendapati fixture memakai service Kasir generasi lama
sesudah restore. Rerun merekonstruksi service sesuai alur aplikasi dan lulus.
APK Android rilis universal terverifikasi untuk tiga ABI. Build split per ABI
menemui konflik filter Gradle yang sudah ada; APK universal 124.759.480 B
lulus verifikasi paket dan sertifikat. Hash serta byte payload native per ABI ada pada [bukti rilis](evidence/m5132-production/android-release.json).
Tidak ada pengecualian baru yang disetujui. Paket mandiri tetap pada versi
terakhir yang terverifikasi di M5.6.1; artefak uji hanya menargetkan
`com.example.kasir_app.integration`.

## Reproduksi

Pengujian Android wajib mengikuti `tools/test_android.ps1 -PrepareOnly`,
flag `KASIR_FIXTURE_BACKGROUND_PAUSED=true` dan runner ADB in-place dengan
audit paket, ABIs, UID, sertifikat, hash awal dan akhir. Entry smoke
`integration_test/m5132_production_photo_test.dart`; kandidat kinerja
`integration_test/m5132_photo_benchmark_test.dart`. Kontrol A memakai
`integration_test/support/m5132_benchmark.dart` pada baseline V92 dengan
entrypoint yang memanggil `runM5132Benchmark()`, tanpa sumber foto.
Nomor build fixture dapat disamakan untuk menjaga larangan downgrade.
Flag `KASIR_M5132_LARGE_BACKUP=true` membuat fixture cadangan foto yang
melampaui 100 MiB. Aktifkan `KASIR_M5171_PROFILE_STAGES=true` untuk
pengukuran ruang pada tahap pembacaan balik. Fixture kamera manual
`integration_test/m5132_camera_manual.dart` membuka rincian produk
sintetis agar pengambilan foto dapat dilakukan dengan subjek nyata.
Bukti sampel menyertakan ukuran katalog, kondisi, waktu scan, submit,
Quick/Deep, serta durasi antrean/lease yang teramati. Ambang E07 wajib
dinilai dengan workload dan perangkat yang sepadan.
