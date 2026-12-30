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
| E02 | OPEN | Putaran kamera AF otomatis/tap, lampu, pratinjau, pakai/ulang, pemilih pilih/batal dengan masukan fisik belum lengkap. |
| E03 | OPEN | Profil dibandingkan pada tiga foto nyata dan bukti sintetis. Uji kamera toko melalui perangkat tetap terbuka. |
| E04 | Sebagian | Migrasi SQLCipher V92→V93, hash produk, byte master, placeholder dan checkout dibuktikan pada ketiga perangkat. Masih perlu crash pada batas staging/promosi, disk penuh dan kegagalan pembersihan. |
| E05 | Sebagian | Bawaan Mati V92→V93 pada tiga perangkat, persistensi referensi saat sakelar Mati, serta registry bilingual pada host. Audit preset dan izin peran pada perangkat belum lengkap. |
| E06 | OPEN | Pemuatan teks lebih dahulu, viewport, decode berbatas dan penghentian kerja telah diterapkan. Matriks UI dan perilaku viewport penuh belum lulus. |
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
lanskap, fokus, serta tampilan fisik masih wajib. TalkBack fisik
DEFERRED sesuai keputusan Pemilik.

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

## Perangkat dan pemasangan

| Perangkat | Smoke terisolasi | Hasil E07 |
| --- | --- | --- |
| Poco F6 | Run kedua lulus migrasi, Aman/Sederhana portabel antarkunci, kode salah, arsip terpotong, restore tanpa foto, dan checkout ketika foto hilang. Audit 6 file paket biasa dan 176 file mandiri identik, bersama UID dan identitas. [JSON](evidence/m5132-production/poco-smoke.json). | OPEN. |
| Realme C11 | Run awal gagal baca balik Foto Aman. Run kedua lulus migrasi, Aman/Sederhana portabel antarkunci, penolakan kode salah dan arsip terpotong, restore tanpa foto, serta checkout dengan foto hilang. Data fixture dan UID cocok. [JSON](evidence/m5132-production/realme-smoke.json). | OPEN. |
| DV8910 (hardware) / AX810 (reported model) / DV8947-KIX (reported device) — Android 11 | `192.168.0.102:5555`. Revalidasi sesudah koneksi pulih menemukan kondisi Awake dan nilai stay-awake 0 sebelum/sesudah. APK lama diverifikasi dari CAS lokal. Smoke lulus V92→V93, Aman/Sederhana, penolakan arsip rusak dan checkout. Proses CCTV teramati sebelum dan sesudah. Keadaan tayang belum terverifikasi. [Transport](evidence/m5132-production/dv-transport.json) · [Smoke](evidence/m5132-production/dv-smoke.json). | OPEN. |

Waktu smoke untuk satu master, dalam detik. Nilai berlaku untuk APK fixture
dan tidak dipakai sebagai ambang performa rilis.

| Perangkat | Backup Aman | Backup Sederhana | Restore Aman | Restore Sederhana |
| --- | ---: | ---: | ---: | ---: |
| Poco F6 | 9,67 | 9,02 | 12,03 | 34,74 |
| Realme C11 | 15,34 | 15,16 | 27,67 | 52,51 |
| DV8910 | 12,87 | 12,95 | 22,42 | 41,13 |

Run awal Poco juga mendapati fixture memakai service Kasir generasi lama
sesudah restore. Rerun merekonstruksi service sesuai alur aplikasi dan lulus.
APK Android rilis universal terverifikasi untuk tiga ABI. Build split per ABI
menemui konflik filter Gradle yang sudah ada; APK universal 124.677.560 B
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
