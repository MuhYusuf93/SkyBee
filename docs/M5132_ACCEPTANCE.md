# Penerimaan M5.13.2 · Foto produk Android · CLOSED

Rilis `0.5.17+93 / V94` memuat hotfix akses pengelolaan per
peran. [Laporan rekonsiliasi dan hasil terbaru](M5132_SCHEMA_RECONCILIATION.md).

## Gerbang final V94

| ID | Keputusan dan asal bukti |
| --- | --- |
| E01 | Lulus audit fixture V94 di Realme dan DV8910. Audit Poco V94 digunakan kembali. Pemilik menerima keterbatasan audit sidik jari run historis Realme yang terputus. Pemulihan historis memverifikasi UID/APK dan penghentian fixture. Paket operasional dan `.skybee` memang absen pada Realme saat itu. |
| E02 | Bukti historis diterima. Kamera, fokus, lampu, ambil ulang, pemilih dan batal lulus di Poco. DV8910 lulus pesan tanpa kamera. Probe Realme mendeteksi dua kamera. Tangkapan fisik Realme belum terverifikasi, dengan pengecualian cakupan yang disetujui Pemilik. |
| E03 | Lulus, bukti fisik Poco dan bukti mutu host digunakan kembali. Master 640/q75 dan thumbnail 160/q75 dipertahankan. |
| E04 | Lulus lifecycle, integritas dan rollback pada bukti historis, serta migrasi V94 di ketiga perangkat. |
| E05 | Lulus pada bukti historis untuk kewenangan, preset dan alur OFF. Tiga perangkat lulus default OFF pada V94. Penolakan aksi sensitif dan hak Gudang diperiksa langsung pada Realme dan DV8910, dengan bukti keamanan Poco yang digunakan kembali. |
| E06 | Lulus dengan bukti historis viewport, memori, placeholder, kontrol dan checkout tiga perangkat. |
| E07 | Diterima dengan bukti historis, toleransi overhead dan pengecualian cakupan eksplisit. Tidak ada benchmark V94. |
| E08 | Lulus restore kecil native V94 di tiga perangkat. Bukti historis arsip >100 MiB kedua mode, portabilitas, korupsi, kode salah, ruang, rollback dan checkout selama backup diterima. Pemilik menerima cuplikan PSS restore dengan puncak tidak terukur. |
| E09 | Regresi historis LAN/barcode/foto dan UI/UX digunakan kembali. Bukti rekonsiliasi menambah 42 uji host unik, Chromium V93→V94, dan APK biasa terverifikasi. Build fixture baru serta analisis terarah hanya menyentuh verifikasi. |
| E10 | Lulus verifikasi artefak, penutupan di `main`, satu pembaruan mandiri in-place dan audit startup/preservasi. [Bukti rollout Poco](evidence/m5132-lineage/poco-rollout.json). |

Realme C11 dan DV8910 masing-masing menjalankan satu kampanye fixture
kecil tanpa retry. Waktu fixture 565,3 dan 422,3 detik, dengan gerbang
runner 17 menit setelah peluncuran untuk setiap perangkat. Poco menggunakan
bukti rekonsiliasi yang sama. Ketiga perangkat menyelesaikan verifikasi
migrasi dan restore wajib tanpa penundaan perangkat.
[Bukti dan audit perangkat](M5132_SCHEMA_RECONCILIATION.md).

## Rollout mandiri Poco F6

Penutupan resmi diverifikasi pada `main`
`b2b5c7374e49b5ba0fad2fa2b032d70ab8c93ce0` sebelum pemasangan. APK mandiri
`0.5.17+93` memakai SHA-256
`f52f46302ba7c62b2660980860bbb687f2ee2e2e9ac3201eff82ba61c44dbe23`.
Identitas, sertifikat, UID 10384 dan 185 sidik jari file sebelum startup
cocok. Checkpoint basis data terenkripsi dan material akses terproteksi
Windows DPAPI diverifikasi sebelum pembaruan satu kali.

Startup Kasir lulus. Migrasi V93 resmi → V94 mencocokkan seluruh data awal
264 tabel, termasuk kebijakan akses tanpa PIN, kredensial dan identitas
pemasangan. V94 membuka 265 tabel dengan indeks foto kosong dan integritas
serta foreign key valid. Foto berawal Mati sesuai migrasi teruji. Preferensi
tampilan dan 11 file paket operasional cocok. Checkpoint dan APK tetap lokal.
[Bukti rollout](evidence/m5132-lineage/poco-rollout.json) ·
[Identitas APK](evidence/m5132-lineage/builds.json).

## Penilaian akhir kinerja E07

Pemilik menyetujui [kebijakan bertingkat v1](PERFORMANCE_POLICY.md) dan
penggunaan bukti historis lengkap. Finalisasi melakukan nol optimasi,
nol benchmark baru dan nol pengulangan arsip besar. Sumber V94 tetap
`a0b5c3ed2b4aa03fe0e601437a5162f632c38ddb` untuk perilaku aplikasi.
Perbandingan sumber terhadap kandidat historis `5fbcb7d` mengonfirmasi
repositori ranking/pencarian, debounce, loader, cache, checkout, paket
native dan lockfile tetap sama. Perubahan Kasir menyangkut pemilihan peran
Kelola. Rekonsiliasi mengubah skema, akses, jalur buka serta restore. Bukti
lama tidak mengukur biaya baru pembukaan atau migrasi V94, dan tidak
menghasilkan p95 untuk APK V94.

### Bukti historis stress 10.000 SKU

Angka p95 dalam ms dihitung ulang dari sampel mentah. Semua baris lengkap
memuat masing-masing 30 Quick dan Deep, 50 scan dan 50 commit layanan,
serta 24 pasangan thumbnail nyata tanpa timeout. Quick mencakup debounce
dan waktu hingga hasil bisa dipilih. Commit mengukur layanan saja.

| Perangkat dan sumber | Quick | Deep | Scan | Commit | Dingin / hangat | Ambang lama | Bertingkat v1 |
| --- | ---: | ---: | ---: | ---: | ---: | --- | --- |
| Poco F6 · D final | 529,0 | 431,6 | 297,0 | 161,2 | 359,4 / 145,7 | Lulus absolut | Lulus absolut |
| Realme C11 · D lengkap revisi sebelumnya | 1.472,5 | 2.434,7 | 951,1 | 413,9 | 1.961,4 / 140,4 | Quick, Deep dan dingin melampaui | Lulus absolut |
| DV8910 · D final | 1.283,0 | 2.217,8 | 744,6 | 315,0 | 1.203,8 / 145,1 | Quick dan Deep melampaui | Lulus absolut |

Stress perangkat terbatas memakai 1.800/3.000 ms untuk Quick/Deep dan
2.500 ms untuk thumbnail dingin dengan foto penuh. Poco memakai
1.000/2.000 ms dan 1.500 ms. Hangat tetap 500 ms. Ketiga D berada di bawah
batas referensi operasi 1.000 ms scan dan 1.200 ms submit layanan dari
[penerimaan M5.14](M514_ACCEPTANCE.md), dengan kontrak perjalanan masing-masing.
Pengamatan diagnostik 100 SKU pada Poco dan Realme tersedia (tiga sampel
per pencarian dan enam per transaksi pada masing-masing kondisi). D Poco
mencatat Quick/Deep 361,5/347,8 ms dan D Realme 532,7/719,1 ms. Tier 5.000
SKU dan tier normal DV8910 tidak diukur dalam kampanye ini. Bukti 100 SKU
tidak dijadikan pengganti sampel stress.

[Skor ulang, jumlah sampel, APK dan kondisi per tier](evidence/m5132-lineage/e07-tiered-v1.json).

### Overhead dengan pembanding dari revisi yang sama

Setiap sel menyajikan selisih absolut dan persentase p95 terhadap pembanding
yang disebut. A adalah V92 dengan koreksi pencarian bersama yang sama. B
berarti foto Mati dengan master tersimpan. D berarti foto Aktif. Hanya run
dengan pemeriksaan token pada revisi yang sepadan dipakai untuk tabel ini.

| Perangkat | Kondisi | Scan Δ | Commit Δ | Keputusan |
| --- | --- | ---: | ---: | --- |
| Poco F6 | B/A | +38,3 ms (+13,9%) | +8,5 ms (+5,0%) | Target scan 10% terlampaui, toleransi Pemilik |
| Poco F6 | D/A | +15,7 ms (+5,7%) | −7,9 ms (−4,6%) | Dalam 10% |
| Poco F6 | D/B | −22,7 ms (−7,2%) | −16,4 ms (−9,1%) | Dalam 10% |
| Realme C11 | B | — | — | Run terputus, tanpa p95 |
| Realme C11 | D/A | +56,0 ms (+6,3%) | +44,7 ms (+12,1%) | Target commit 10% terlampaui, toleransi Pemilik |
| DV8910 | B/A | −8,0 ms (−1,1%) | −2,4 ms (−0,8%) | Dalam 10% |
| DV8910 | D/A | −5,7 ms (−0,8%) | −2,7 ms (−0,8%) | Dalam 10% |
| DV8910 | D/B | +2,3 ms (+0,3%) | −0,3 ms (−0,1%) | Dalam 10% |

Deret lima kondisi lama mencatat kenaikan A→D pada ketiga perangkat. Run
Poco dengan viewport tetap juga pernah melampaui 10%. Perangkat, suhu awal,
antrean dan urutan proses berbeda. Cakupan aset serta rekonstruksi layar
berbeda antar metodologi. Peningkatan pada kontrol B dan hasil D/B yang
umumnya lebih kecil membatasi atribusi ke pemuatan foto saja. Run lengkap
terakhir tidak menunjukkan kenaikan persisten yang melampaui kedua kriteria
pada jalur yang diukur. Dua toleransi di tabel hanya berlaku pada pasangan
tersebut. Angka historis yang melampaui ambang tetap tercatat di bawah.

**E07 diterima dengan bukti historis dan pengecualian cakupan eksplisit.**
Pemilik menerima tidak mengulang kampanye A/B/D khusus V94 dan memakai D
Realme lengkap sebelumnya. D final Realme terputus setelah tiga sampel,
tanpa p95. B Realme tetap tidak lengkap. A/B revisi lalu tidak digabungkan
dengan D final untuk menyatakan kelulusan overhead baru. Tidak ada
pengecualian untuk regresi material, akurasi atau keamanan.

## Bukti kandidat foto historis

Kandidat foto historis `0.5.17+92 / V93 eksperimental` berasal dari `main`
`e597738b8e039cfa9a5125b0239135477f1049c1` (`0.5.17+91 / V92`).
Hasil di bawah ini terikat ke commit dan APK asal. Pekerjaan berada pada
cabang `codex/m5132-product-photos`. Produk Android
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
  berisi 205 master lulus tulis dan baca penuh. Uji Poco F6 dan DV8910 lulus untuk
  206 master dalam arsip Aman dan Sederhana yang masing-masing melebihi 100 MiB.

## Gerbang penerimaan kandidat historis sebelum kebijakan bertingkat

| ID | Status | Hasil atau pekerjaan tersisa |
| --- | --- | --- |
| E01 | Sebagian | Audit APK, UID dan file cocok pada run lengkap, termasuk setelah ADB Realme pulih. Audit akhir run B lama yang kehilangan transport belum terverifikasi. |
| E02 | Sebagian | Poco F6 lulus respons AF, pengambilan gelap dengan lampu, pengambilan ulang, pilih/simpan PNG dan batal. DV8910 lulus penanganan tanpa kamera. Probe Realme menemukan dua kamera. Verifikasi tangkapan fisik terbatas pada Poco sesuai arahan Pemilik. |
| E03 | Lulus | Foto fisik botol dan kemasan ringan pada Poco F6 dibandingkan dari frame identik. Profil 640/q75 dipertahankan, didukung tiga foto nyata host dan bukti sintetis. |
| E04 | Lulus | Migrasi, byte master, placeholder, checkout dan restart staging/promosi lulus pada tiga perangkat. Uji host lulus pada penggantian dengan cleanup gagal, arsip, reaktivasi, lepas, purge serta ruang kerja/generasi berbeda. Realme lulus rollback promosi dan penolakan ruang. |
| E05 | Lulus | Bawaan Mati V92→V93, retensi referensi, empat preset dan otorisasi lulus. Tiga perangkat lulus sakelar Pemilik dan Gudang tetap berjalan tanpa pembacaan referensi foto saat Mati. |
| E06 | Lulus | Viewport, tekanan memori, antrean, navigasi dan checkout dengan foto maupun placeholder lulus di host dan tiga perangkat. Ambang waktu dingin dan hangat berada di E07. |
| E07 | OPEN | Pada revisi terkini, D Poco memenuhi batas dan B melampaui scan. D DV8910 melampaui Quick, Deep dan thumbnail dingin. D Realme juga melampaui overhead submit. Bukti putaran sebelumnya dipertahankan. |
| E08 | Sebagian | Kedua mode dengan arsip >100 MiB dan checkout selama penyusunan lulus pada tiga perangkat. Poco → Realme lulus pemulihan lintas instalasi. Realme lulus penolakan ruang dan rollback promosi. Bukti PSS tersedia sebagai cuplikan dan belum membuktikan puncak sepanjang restore. |
| E09 | Lulus | Regresi host pencarian, barcode, LAN, aset dan layout, rute relevan pada tiga perangkat, build APK operasional, serta build dan round-trip Chromium lulus. |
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
memodelkan keadaan pada dua titik interupsi. Ketiga fixture perangkat
juga dihentikan dan dimulai ulang dengan master baru tanpa referensi dan
staging parsial. Setelah relaunch, cleanup menghapus keduanya, master lama
lolos validasi dan barang tetap bisa dijual.
[Audit Poco](evidence/m5132-production/poco-asset-restart.json) ·
[Audit DV8910](evidence/m5132-production/dv-asset-restart.json) ·
[Audit Realme](evidence/m5132-production/realme-asset-restart.json).
Regresi terarah kamera bersama menjaga ID view selama menunggu JPEG dan
memeriksa pause setelah frame diterima. Uji ulang otomatis membuka view
baru, mengosongkan hasil sebelumnya, dan mematikan keadaan sakelar lampu.
Suite foto,
barcode dan keamanan mencatat 43 PASS dan satu uji arsip host opt-in yang
dilewati pada run ini. Hasil arsip host opt-in tercatat pada bukti tersendiri.
Suite layout berikutnya lulus 21 kasus. Kasus baru memakai JPEG yang
benar-benar terdekode pada viewport lanskap 580 × 320 dp. Gulir melepas
foto awal, checkout menahan pemuatan foto baris terakhir, lalu pressure
menghapus foto dari tampilan sambil mempertahankan teks.
Uji layanan mengganti empat preset dengan preferensi foto Mati dan Aktif,
memastikan nilai dipertahankan, serta menolak perubahan oleh peran Gudang.
Suite ini lulus empat kasus, dengan uji payload besar opt-in sudah memiliki
bukti terpisah. Build APK mandiri `+92` telah diverifikasi paket, tiga ABI,
sertifikat dan alignment. Pemasangan akhir belum dilakukan.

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

Kontrol DV8910 dengan D saja menyelesaikan 50 scan/commit dan 20 pencarian
pada 10.000 SKU dengan master penuh. P95 Quick 1.031,2 ms, Deep 1.610,2 ms,
scan 587,9 ms, commit 330,4 ms, foto pertama 621,5 ms dan hangat 145,5 ms.
Scan −1,2% dan commit +4,0% dibanding baseline A, keduanya memenuhi batas
overhead pada kontrol ini. Quick masih melampaui 1.000 ms. PSS akhir 238.402
KiB dan peak RSS 327.495.680 B untuk proses kontrol.
[Sampel kontrol D DV8910](evidence/m5132-production/dv-benchmark-active-only-10000.json).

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

Kontrol diagnostik Poco menjalankan B sendirian pada 10.000 SKU tanpa master,
50 scan dan commit serta 20 Quick dan Deep. P95 masing-masing 488,0;
493,2; 282,8; dan 187,2 ms. Perubahan terhadap A sebesar +6,7% untuk scan
dan −0,4% untuk commit, dibanding +22,5% dan +42,2% ketika B dijalankan
bersama empat kondisi lain. Perbedaan kondisi run memengaruhi atribusi;
hasil terpisah ini tidak mengganti pembandingan penerimaan D dengan A.
[Sampel kontrol B terpisah](evidence/m5132-production/poco-benchmark-off-only-10000.json).

Kontrol terpisah D dengan 10.000 master juga selesai pada Poco F6. P95
Quick 485,5 ms, Deep 507,5 ms, scan 238,2 ms, commit 177,5 ms, foto
pertama 300,4 ms dan hangat 136,2 ms. Scan dan commit masing-masing
10,1% dan 5,6% lebih cepat terhadap A pada run terpisah ini. Hasil run
interleave tetap dicatat sebagai pembandingan E07 yang tidak lulus.
[Sampel kontrol D terpisah](evidence/m5132-production/poco-benchmark-active-only-10000.json).

Pemecahan sampel Quick ke kueri lengkap dan parsial menunjukkan pelampauan
terutama pada kueri parsial. P95 parsial Realme pada A/D adalah 1.223,4 /
1.832,8 ms dan DV8910 1.042,5 / 1.146,5 ms, masing-masing dari 10 sampel
parsial per kondisi. Eksperimen host 10.000 SKU dengan CTE materialized
mempertahankan peringkat dan hasil lima kueri, tetapi median kueri parsial
target berubah dari 12,95 menjadi 13,06 ms. Perubahan SQL itu tidak diterapkan.

Tracer kandidat dengan foto Mati pada Poco F6 memisahkan waktu debounce,
SQL, dan publikasi. Median debounce 221 ms untuk dua bentuk kueri. Pada
kueri parsial, median SQL berindeks 24,9 ms, SQL lengkap 104,9 ms dan
publikasi sesudah SQL 5,9 ms. Median hasil pertama 452,0 ms pada kueri
parsial dan 323,5 ms pada kueri lengkap. Tahap ini membantu melokalisasi
pekerjaan tambahan kueri parsial ketika pemuatan foto tidak berjalan.
[Tracer Poco](evidence/m5132-production/poco-quick-trace-10000.json).

Tracer DV8910 dengan foto Mati menghasilkan p95 Quick 1.028,1 ms dari 20
sampel, sebanding dengan 1.031,2 ms pada kontrol D. Pada kueri parsial,
median debounce 220,9 ms, antrean lease berindeks 117,5 ms, SQL berindeks
70,3 ms dan SQL lengkap 458,2 ms. Latensi Quick yang melampaui target
tetap teramati saat tidak ada pekerjaan foto.
[Tracer DV8910](evidence/m5132-production/dv-quick-trace-10000.json).

ADB Realme C11 masih mencantumkan perangkat saat shell tidak merespons.
Runner kandidat tidak memperoleh hasil akhir. Pemeriksaan sesi yang baru
juga timeout. Setelah Pemilik meminta cek ulang, shell kembali merespons
dan identitas RMX3231 / Android 11 terverifikasi. Retest menyelesaikan 250
sampel. Median / p95 dalam ms dicatat di bawah.

| Kondisi | Quick | Deep | Scan | Commit |
| --- | ---: | ---: | ---: | ---: |
| A | 985,7 / 1.217,9 | 1.454,0 / 1.729,4 | 579,3 / 767,1 | 360,2 / 453,5 |
| B | 956,7 / 1.237,2 | 1.725,2 / 1.869,2 | 658,8 / 873,1 | 447,7 / 637,9 |
| C | 934,4 / 1.319,8 | 1.665,1 / 1.948,6 | 657,7 / 765,7 | 451,5 / 627,2 |
| D | 973,8 / 1.288,0 | 1.506,0 / 1.852,4 | 673,9 / 879,0 | 447,1 / 609,5 |
| D-delayed | 949,3 / 1.300,1 | 1.607,6 / 1.879,3 | 681,8 / 988,7 | 451,6 / 602,2 |
| E | 987,9 / 1.283,9 | 1.545,5 / 1.824,9 | 672,8 / 779,0 | 452,6 / 592,3 |

P95 foto pertama 866,8 ms dan hangat 143,9 ms. P95 D terhadap A naik
14,6% untuk scan dan 34,4% untuk commit. B terhadap A naik 13,8% dan
40,7%. Peak RSS proses 372.822.016 B, PSS akhir 301.925 KiB dan ada
10.699 dari 69.697 frame lebih dari 32 ms tanpa ANR pada PID fixture.
Quick dan overhead E07 belum lulus.
[Seluruh sampel kandidat Realme](evidence/m5132-production/realme-benchmark-candidate-10000.json).

Kontrol D terpisah dengan tracer pada Realme dimulai pada fixture
`6e02982dd53e690f7d696f82ebdef349c5006507c8d6fedb748068ffb9e65990`.
Penyegelan sempat teramati pada 4.788 berkas. Dua pemeriksaan berikutnya
timeout walaupun transport masih berstatus `device`. Runner host dihentikan
tanpa hasil terminal. Kondisi proses di perangkat dan audit akhir run ini
belum terverifikasi. Hasil 250 sampel yang selesai pada run sebelumnya tetap
berlaku. Pemilik telah menyatakan perangkat tidak tersedia untuk bantuan
fisik saat ini.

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
fixture. Pemilik mengonfirmasi pembatalan pemilih kembali ke editor
tanpa foto baru atau tindakan buka berkas. Pada uji terakhir, Pemilik
melaporkan fokus bekerja dan pratinjau terbuka kembali setelah **Ambil ulang**.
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

Poco F6 menyelesaikan retest 206 master. Arsip Aman 109.686.444 B dibuat
dalam 75,08 detik dan dipulihkan dalam 108,74 detik. Arsip Sederhana
109.686.478 B dibuat dalam 74,74 detik dan dipulihkan dalam 131,69 detik.
Restore tanpa foto memerlukan 43,24 detik. Perubahan maksimum ruang bebas
yang teramati 670.683.136 B mencakup seluruh run dengan tiga tujuan,
arsip, staging, dan salinan penolakan. Kegagalan anggaran ruang yang
disimulasikan mempertahankan master lama. Kode salah dan arsip terpotong
ditolak. [Audit arsip besar Poco](evidence/m5132-production/poco-large-photo-backup.json).

DV8910 menyelesaikan retest yang sama dengan 206 master. Arsip Aman
109.686.446 B dibuat dalam 269,28 detik dan dipulihkan dalam 374,25 detik.
Arsip Sederhana 109.686.477 B dibuat dalam 268,12 detik dan dipulihkan
dalam 393,80 detik. Restore tanpa foto memerlukan 112,68 detik. Perubahan
maksimum ruang bebas yang teramati 668.405.760 B. Empat pembacaan PID ADB
timeout selama run, lalu runner menerima hasil akhir dan mengaudit fixture.
[Audit arsip besar DV8910](evidence/m5132-production/dv-large-photo-backup.json).

Uji portabilitas lintas perangkat lulus dari Poco F6 ke Realme C11. Poco
menyiapkan arsip Aman 4.021.674 B dan Sederhana 4.021.708 B. SHA-256
masing-masing cocok sebelum dan setelah transfer. Instalasi Realme memulihkan
keduanya dengan kunci perangkat tersendiri, memeriksa ID dan hash master,
nama, harga dan jumlah, lalu menjual barang hasil restore. Durasi 44,66 detik
untuk Aman dan 39,47 detik untuk Sederhana. Fixture pertama belum bisa
membuka direktori tujuan; perbaikan membuat direktori di dalam area fixture
yang sudah ada. Tidak ada perubahan pada kode pemulihan produksi.
[Ekspor Poco](evidence/m5132-production/poco-portable-export.json) ·
[Impor Realme](evidence/m5132-production/realme-portable-import.json).

Pada fixture aktif Realme, batas ruang yang diinjeksi menolak pemulihan
sebelum publikasi master. Uji berikutnya menginterupsi promosi saat
`newMoved`. Rollback mempertahankan referensi dan byte master sebelumnya,
stok tetap empat unit sebelum transaksi, pemeriksaan integritas lulus dan
barang bisa dijual. Fixture awal perlu membangun ulang layanan setelah
generasi database berubah, seperti yang dilakukan alur aplikasi.
[Audit rollback Realme](evidence/m5132-production/realme-photo-restore-rollback.json).

Run awal Poco juga mendapati fixture memakai service Kasir generasi lama
sesudah restore. Rerun merekonstruksi service sesuai alur aplikasi dan lulus.
APK Android rilis universal terverifikasi untuk tiga ABI. Build split per ABI
menemui konflik filter Gradle yang sudah ada; APK universal 124.759.480 B
lulus verifikasi paket dan sertifikat. Hash serta byte payload native per ABI ada pada [bukti rilis](evidence/m5132-production/android-release.json).
Pemilik membatasi bantuan langsung untuk uji fisik pada Poco F6 dan
mengizinkan pemeriksaan mandiri pada perangkat lain. Realme C11 dan DV8910
tetap perangkat wajib untuk pengujian otomatis yang relevan. Ambang E07
tetap berlaku tanpa pengecualian yang disetujui.
Paket mandiri tetap pada versi
terakhir yang terverifikasi di M5.6.1; artefak uji hanya menargetkan
`com.example.kasir_app.integration`.

## Penyempurnaan penutupan

### 9.1–9.2 · Metodologi E07 dan antrean Pencarian Cepat

Pembanding dikoreksi memakai satu proses fixture dan satu konteks database
per kondisi. A adalah V92 tanpa fitur foto, dengan perbaikan pencarian bersama
yang identik. B adalah V93 dengan preferensi Mati dan 10.000 master tetap ada.
D menyalakan foto pada 10.000 SKU. Setiap proses mulai dari fakta bisnis
sintetis yang setara, satu pemanasan, lalu 50 scan ke keranjang dan 50
submit layanan checkout. Submit tidak mencakup keseluruhan perjalanan layar
pembayaran. Pencarian mengukur 30 sampel Quick/Deep, masing-masing sepuluh
nama tepat, nama parsial dan alias tepat. Dua puluh empat produk lain untuk
pengukuran D belum pernah ditampilkan pada putaran transaksi. Pengukuran
dingin dimulai saat baris yang benar tampil dan berakhir ketika bitmap
benar-benar terlihat, kemudian pengukuran hangat memakai produk yang sama dari
cache terdekode. Gambar fixture mencakup empat rasio aspek dan variasi detail
sintetis. Semua putaran terdahulu, kegagalan dan data per kondisi tetap berlaku
sebagai pengamatan pada metodologinya masing-masing.

Jika pemindaian indeks tidak menemukan kandidat, layanan memakai kembali lease
dan pemeriksaan cakupan yang sudah berlangsung untuk perhitungan ranking
penuh. Hit yang dapat dipilih tetap muncul dari indeks terlebih dahulu.
Pekerjaan yang usang karena query atau generasi berubah berhenti sebelum SQL
berikutnya atau proyeksi, setelah pemeriksaan yang relevan. Peringkat, syarat
kelayakan, pagination, perilaku barcode dan fallback typo tetap mengikuti
kueri biasa. Regresi host memeriksa hasil dan kursor penuh, hit cepat, serta
satu lease saat miss. Suite pencarian, D-05/D-06, provider, Deep dan migrasi
terarah lulus 34 uji. Satu benchmark host historis opt-in dilewati.
Eksperimen SQL host terpisah membuang join ulang tabel produk dari query
ranking penuh. Hasil lima bentuk kueri cocok pada fixture 10.000 SKU, dengan
median contoh parsial 19,51 → 18,57 ms dan kueri luas 19,37 → 14,63 ms.
Percobaan lokal ini belum mempunyai pembandingan perangkat untuk seluruh
jalur ranking. Eksperimen kedua menghitung keanggotaan alias sekali per
kueri. Hasil cocok pada enam bentuk kueri Quick/Deep. Median Quick parsial
membaik, namun dua bentuk Deep melambat di fixture host, termasuk alias
tepat. Kedua eksperimen tetap diagnostik. SQL produksi pada putaran ini
tetap sama.
Nama fase tetap tidak berisi data toko. Array lease mendokumentasikan
jumlah, jumlah waktu antre proses, antre gate, dan waktu di dalam lease
dalam mikrodetik. Angka agregat tersebut dapat mencakup pekerjaan tumpang
tindih dan dipisahkan dari waktu dinding pada tiap aksi.

Sumber A yang dikoreksi `376158336d855f41fd19d8c7c61933287ec9e64c`,
APK profil SHA-256
`4ca98ddd5adeb536c749dbad7c1ffbf902716355f8874e7de15055f51d031b34`.
Sumber B/D `95519563874123f148096662a8e81cc1876a13d8`.
Ketiganya memakai paket integrasi +92 untuk pemasangan in-place fixture
dan mempertahankan perbedaan skema V92/V93. Instrumen memakai entrypoint
isolasi yang sama. Nilai `pass` runner berarti eksekusi dan audit memenuhi
kontrak runner. `tools/evaluate_m5132_benchmark.py` menilai sampel dan ambang
secara terpisah. Pada rangkaian ini, hitungan frame D mencakup pengukuran
gambar terpisah. Interpretasi jank harus mempertimbangkan cakupan tersebut.

Pada Poco F6, D menghasilkan p95 Quick 463,1 ms, Deep 657,8 ms, scan
239,6 ms dan submit 165,8 ms. Dingin 505,6 ms dan hangat 128,3 ms, masing-masing
24 sampel tanpa timeout. Pengisian daya AC terdeteksi saat awal dan akhir.
Temperatur baterai berubah dari 36,6 °C ke 39,6 °C.
Tidak ada ANR yang tercatat. Audit file paket mandiri 176/176 dan paket
operasional 6/6 cocok. [Raw Poco D](evidence/m5132-production/poco-benchmark-matched-d.json).
Poco B dengan master tetap ada mencatat Quick 502,8 ms, Deep 847,4 ms, scan
254,1 ms dan submit 165,3 ms. Seluruh sepuluh sampel parsial pada B dan D
menandai fallback memakai kembali lease. Median SQL ranking parsial adalah
142,3 ms pada B dan 104,1 ms pada D. Pengamatan ini terpisah dari nilai p95
dan tidak menunjukkan sebab dari selisih B/D. [Raw Poco B](evidence/m5132-production/poco-benchmark-matched-b.json).
Poco A yang dikoreksi mencatat 487,7 ms Quick, 846,6 ms Deep, 248,2 ms
scan dan 177,3 ms submit. D terhadap A turun 3,4% pada scan dan 6,5% pada
submit. B terhadap A naik 2,4% pada scan dan turun 6,8% pada submit.
Poco lulus seluruh ambang numerik pada pembandingan D/B/A ini. Peringkat
di dalam kelas dan median/p95 seluruh sampel dilaporkan terpisah.
Temperatur awal D/B/A masing-masing 36,6/39,6/40,5 °C; perbedaan antarproses
tetap tercatat sebagai keterbatasan pembandingan.
[Raw Poco A](evidence/m5132-production/poco-benchmark-matched-a.json) ·
[Rekap Poco A/B/D](evidence/m5132-production/poco-benchmark-matched-summary.json).
Kontrol A0 menjalankan kode produksi V92 asli dengan fixture baru, tanpa
koreksi lease, pada Poco. Sumber fixture
`651bf64ffa5d611d6b30b8d9af37f475206ebc1f`; cabang diagnostik ini
tidak mengubah commit `main` V92. P95 A0 Quick 471,5 ms, Deep 584,4 ms,
scan 209,2 ms dan submit 162,9 ms. D terhadap A0 lebih lambat 14,6%
untuk scan dan 1,8% untuk submit. Dengan A yang dikoreksi, kesepuluh kueri
parsial memakai lease awal, sementara A0 mengantre lease kedua pada
kesepuluh kueri. P95 parsial turun dari 500,0 menjadi 489,2 ms pada A
pertama, meskipun median dan p95 keseluruhan naik. Baterai A0 tercatat
38,2–38,6 °C dan A pertama 40,5–40,9 °C. Dibutuhkan pembacaan sebagai
pengamatan pada kondisi termal berbeda, bukan atribusi tunggal ke
perubahan lease. Pembandingan ini dipertahankan bersama semua run.
[Raw Poco A0](evidence/m5132-production/poco-benchmark-matched-original-a.json).

Pada pengulangan A yang dikoreksi, suhu baterai 38,8–39,1 °C. P95 Quick
441,5 ms, Deep 560,5 ms, scan 198,1 ms dan submit 158,7 ms. Terhadap A ini,
scan B naik 28,3% dan scan D naik 21,0%, keduanya melewati 10%. Submit
tetap di dalam batas masing-masing +4,2% dan +4,5%. Perbedaan scan
terbesar muncul pada 20 putaran terakhir yang langsung scan setelah
rekonstruksi Kasir. Pada 30 putaran yang mengikuti pencarian, p95 scan D
145,0 ms dan A ulang 182,0 ms. Pada 20 putaran terakhir, p95 D 253,2 ms
dan A ulang 198,1 ms. Nilai per bagian ini bersifat diagnostik; keputusan
E07 tetap memakai seluruh sampel. Perbandingan kedua A dipertahankan
dan E07 Poco ditinjau kembali tanpa memilih angka yang menguntungkan.
Metodologi berikut menahan satu layar Kasir selama seluruh pengukuran,
menyiapkan draf baru lewat provider setelah submit, serta memberi jeda
30 detik setelah persiapan dataset pada setiap kondisi. SQL produksi dan
ambang E07 tetap. Percobaan SQL host ketiga yang mengubah urutan token
mempertahankan hasil tetapi memperlambat kueri bernomor, sehingga tidak
diterapkan.
[Raw A ulang](evidence/m5132-production/poco-benchmark-matched-a-repeat.json) ·
[Rekap pengulangan](evidence/m5132-production/poco-benchmark-matched-a-repeat-summary.json).
Dalam putaran Kasir tetap terpasang, Poco A mencatat Quick 526,5 ms,
Deep 572,6 ms, scan 293,7 ms dan submit 153,1 ms. Poco D mencatat
564,7 ms, 837,1 ms, 327,5 ms dan 188,5 ms. Dingin 632,6 ms dan hangat
128,6 ms. Scan D/A +11,5% dan submit +23,1% melampaui batas, sehingga
selisih tetap ada pada putaran tanpa rekonstruksi layar. B mencatat Quick
558,0 ms, Deep 856,8 ms, scan 321,6 ms dan submit 174,0 ms. B terhadap A
+9,5% scan dan +13,6% submit. D terhadap B +1,9% scan dan +8,3% submit.
Perbandingan D/B sendiri belum cukup untuk menutup A/D. P95 kinerja
dibandingkan dari proses terpisah. B dan D menggunakan V93 dan master
yang sama, sedangkan A memakai V92. Seluruh run berisi masing-masing
50 scan/submit dan 30 Quick/Deep. A dimulai pada 38,7 °C, D pada 39,4 °C,
dan B pada 40,8 °C dengan pengisian AC.
[Raw Poco A viewport tetap](evidence/m5132-production/poco-benchmark-steady-a.json) ·
[Raw Poco B viewport tetap](evidence/m5132-production/poco-benchmark-steady-b.json) ·
[Raw Poco D viewport tetap](evidence/m5132-production/poco-benchmark-steady-d.json) ·
[Rekap Poco viewport tetap](evidence/m5132-production/poco-benchmark-steady-summary.json).
Status E07 keseluruhan tetap OPEN.

### 9.3 · Perangkat

Realme C11 kembali menjawab shell dengan serial dan model yang sesuai.
Paket integrasi ber-UID 10238 dan proses sebelumnya sudah berhenti. APK
sebelum uji ulang cocok dengan SHA-256 fixture D yang sempat terputus.
Audit sebelum/sesudah uji berikutnya mempertahankan UID, identitas paket
dan 1.594 file fixture sebelumnya. Paket biasa dan mandiri tidak terpasang
untuk user yang diuji. Putaran arsip besar pertama mempersiapkan 206 master
dan berhenti pada tahap backup saat otorisasi manajemen kedaluwarsa.
Percobaan tersebut memakai APK lama yang juga pernah mengalami kegagalan
sesi pada DV8910. Retest memakai APK terverifikasi yang mengulang otorisasi antara operasi
panjang dan lulus. Backup Aman 109.686.447 B memerlukan 310,17 detik dan
restore 462,39 detik. Backup Sederhana 109.686.479 B memerlukan 310,03 detik
dan restore 489,16 detik. Restore arsip tanpa foto memerlukan 141,24 detik.
Puncak pengurangan ruang bebas yang teramati 543.293.440 B. Sampel memori
saat restore bisnis adalah PSS 94.355 KiB, RSS 111.400 KiB dan swap PSS
41.774 KiB; ini pengamatan sesaat, bukan puncak. Tidak ada ANR, dan 1.596
file fixture yang sudah ada serta UID lolos audit. Ketiga perangkat kini
memiliki bukti arsip lebih dari 100 MiB pada dua mode.
[Percobaan Realme awal](evidence/m5132-production/realme-refinement-first-large-attempt.json) ·
[Audit arsip besar Realme](evidence/m5132-production/realme-large-photo-backup.json).

Pada pengukuran E07 berikutnya, Realme menyiapkan 10.000 master dan
mencatat 43 dari 50 sampel scan dan submit kondisi B sebelum shell ADB
berhenti menjawab. Seluruh 30 sampel pencarian sempat tercatat dengan
Quick p95 1.147,5 ms dan Deep 3.112,6 ms. Angka tersebut berasal dari run
terputus dan tidak menetapkan kelulusan E07. Runner juga gagal menghentikan fixture dalam batas
waktu, sehingga keadaan proses, cleanup dan audit akhir belum terverifikasi.
Satu reconnect yang dibatasi pada serial Realme menghilangkan transport dari
daftar ADB. Poco F6 dan DV8910 tetap terdeteksi. Run A/D dan pengujian rute
Realme tertahan sampai transport dan audit fixture kembali tersedia.
Pada pengecekan atas permintaan Pemilik, Realme muncul kembali dengan
transport baru, RMX3231, user 0 dan UID fixture 10238. APK B cocok dengan
SHA-256 yang diharapkan. Direktori benchmark sementara tidak terlihat
dan marker terminal lama tidak ditemukan. Bukti B lama tetap parsial.
Uji ulang dimulai dari A dengan koreksi SQL terbaru.
Pembanding terkoreksi selesai pada Realme dan audit paket cocok. P95 A
Quick 1.468,9 ms, Deep 2.024,6 ms, scan 895,1 ms dan submit 369,2 ms.
Quick dan Deep masih melampaui ambang absolut sebelum fitur foto.
Penelusuran parsial memperlihatkan antre lease dan SQL ranking penuh.
Suhu baterai naik dari 40,3 °C ke 41,5 °C. Tiga puluh pencarian dan
50 transaksi selesai, tanpa ANR tercatat.
[Raw Realme A dengan pemeriksaan token](evidence/m5132-production/realme-benchmark-literal-a.json).
Realme D selesai dan audit akhir lulus. P95 Quick 1.472,5 ms, Deep
2.434,7 ms, scan 951,1 ms dan submit 413,9 ms. P95 dingin 1.961,4 ms
dan hangat 140,4 ms. Terhadap A, overhead scan +6,3% dan submit
+12,1%. Empat ambang terlampaui, yaitu Quick, Deep, thumbnail dingin
dan overhead submit. Hasil menggunakan 30 pencarian, 50 transaksi,
24 pasangan pengukuran thumbnail dan tidak ada ANR tercatat.
[Raw Realme D](evidence/m5132-production/realme-benchmark-literal-d.json).
[Rekap Realme A/B/D](evidence/m5132-production/realme-benchmark-literal-summary.json).
[Log mentah Realme B terputus](evidence/m5132-production/realme-benchmark-matched-b-interrupted.json).
Realme B pada revisi pemeriksaan token juga berhenti saat memasang 10.000
foto sintetis, sebelum sampel kinerja pertama. Audit akhir memastikan APK
fixture, UID dan semua 1.602 file awal cocok. Setelah transport muncul
kembali, shell dan SHA-256 APK fixture berhasil dibaca.
[Audit interupsi B terbaru](evidence/m5132-production/realme-benchmark-literal-b-interrupted.json).

Pada DV8910 pencatatan awal menunjukkan Awake, mStayOn=false dan proses
Onvifer teramati. Transfer APK fixture awal berhenti setelah timeout ADB.
Percobaan terarah dengan salinan awal terverifikasi lokal mencapai timeout
verifikasi identitas shell sebelum pemasangan. Pengujian tidak mengubah
pengaturan daya dan tidak menjalankan tindakan terhadap Onvifer.
[Percobaan awal](evidence/m5132-production/dv-refinement-adb-interruption.json).
Shell kembali menjawab pada fase uji berikutnya. Dengan salinan APK awal
terverifikasi, DV8910 menyelesaikan A, tepat 50 scan/submit dan 30 Quick/Deep.
P95 Quick 1.047,8 ms, Deep 3.035,1 ms, scan 866,9 ms dan submit 329,2 ms.
Pada Deep, p95 kelas alias tepat adalah 3.105,6 ms. Beban kueri baru lebih
beragam daripada baseline awal. Pada pengukuran A ini, kedua batas pencarian
terlampaui sebelum penambahan foto. Proses Onvifer masih teramati dan
mStayOn tetap false setelah run. B dengan 10.000 master tersimpan
mencatat Quick 1.023,9 ms dan Deep 3.109,1 ms. P95 scan 830,6 ms dan
submit 330,1 ms, masing-masing −4,2% dan +0,3% terhadap A. Overhead
memenuhi batas pada B. Ambang Quick dan Deep belum terpenuhi di B
meskipun fitur foto Mati. Proses Onvifer dan pembacaan daya cocok dengan A.
[Raw DV8910 A](evidence/m5132-production/dv-benchmark-matched-a.json) ·
[Raw DV8910 B](evidence/m5132-production/dv-benchmark-matched-b.json).
D selesai dengan p95 Quick 1.029,8 ms, Deep 3.129,8 ms, scan 867,3 ms dan
submit 331,6 ms. Terhadap A, scan naik 0,1% dan submit 0,7%. Angka
thumbnail p95 dingin 2.084,4 ms dan hangat 144,8 ms. Quick, Deep dan
thumbnail dingin melampaui batas E07. Angka tersebut diperoleh dari 30
sampel masing-masing Quick dan Deep, 50 scan dan submit, dan 24 gambar
di kedua keadaan cache. Proses Onvifer masih teramati setelah D dan
mStayOn tetap false.
[Raw DV8910 D](evidence/m5132-production/dv-benchmark-matched-d.json) ·
[Rekap A/B/D DV8910](evidence/m5132-production/dv-benchmark-matched-summary.json).

Percobaan SQL berpasangan pada DV8910 memakai 10.000 SKU, satu database
SQLCipher, enam bentuk kueri dan delapan pengulangan terukur per versi.
Hasil urut Quick dan Deep cocok. Pemeriksaan token literal menghindari
normalisasi kolom pada baris yang pasti tidak cocok. Median nama dengan
nomor turun dari 1.165,3 menjadi 596,3 ms untuk Quick SQL dan dari
1.205,7 menjadi 650,9 ms untuk Deep SQL. Alias dengan nomor turun dari
1.009,8 menjadi 560,2 ms dan dari 1.718,2 menjadi 1.144,2 ms. Empat
bentuk kueri lain berubah paling banyak 2,1% pada percobaan tersebut.
Perubahan diterapkan pada aplikasi. Nama/alias berpungtuasi, typo yang
masih sah, pemisahan nomor, skema ukuran dan barcode diperiksa kembali.
Suite terarah lulus 32 uji dan satu benchmark host opt-in dilewati.
Angka SQL ini bukan waktu end-to-end. Rangkaian E07 sebelumnya tetap
bukti sebelum perubahan ini. Sumber pembanding V92 membawa koreksi
setara pada `30c13115eaab57e85cb25568633d168591fc282e`.
[Uji SQL berpasangan DV8910](evidence/m5132-production/dv-refinement-literal-token-probe.json).
Pembandingan Poco dengan koreksi terbaru mencatat A Quick 548,9 ms,
Deep 682,7 ms, scan 276,5 ms dan submit 171,2 ms. B mencatat 574,4 ms,
697,7 ms, 314,8 ms dan 179,6 ms. Overhead scan B +13,9% dan submit
+5,0%. Bukti tersebut tetap dihitung terpisah dari putaran sebelum
pemeriksaan token. [Raw Poco A](evidence/m5132-production/poco-benchmark-literal-a.json) ·
[Raw Poco B](evidence/m5132-production/poco-benchmark-literal-b.json).
D mencatat Quick 549,9 ms, Deep 693,0 ms, scan 292,2 ms dan submit 163,3 ms.
Thumbnail D p95 497,3 ms dingin dan 129,7 ms hangat. Overhead D/A
+5,7% untuk scan dan −4,6% untuk submit. Semua batas D terpenuhi pada
putaran ini. Scan kontrol B masih melewati batas dan kontras dua putaran
sebelumnya dipertahankan. Setiap kondisi memuat 30 pencarian dan 50
transaksi, serta 24 pasangan sampel thumbnail pada D.
[Raw Poco D](evidence/m5132-production/poco-benchmark-literal-d.json) ·
[Rekap Poco A/B/D](evidence/m5132-production/poco-benchmark-literal-summary.json).
DV8910 B dan D pada revisi ini memiliki p95 Quick 1.271,6/1.267,6 ms,
Deep 2.331,7/2.285,7 ms, scan 724,2/726,6 ms dan submit 313,9/313,6 ms.
P95 thumbnail D 1.682,5 ms dingin dan 145,1 ms hangat. Overhead D/B
sekitar +0,3% scan dan −0,1% submit. Ambang Quick, Deep dan thumbnail
dingin tetap terlampaui pada D. Nilai Quick parsial D didominasi kerja
ranking penuh (median SQL 471,7 ms), antre lease awal 288,6 ms dan
debounce 300,7 ms. Ketiganya adalah median tahap yang berbeda.
[Raw DV8910 B](evidence/m5132-production/dv-benchmark-literal-b.json) ·
[Raw DV8910 D](evidence/m5132-production/dv-benchmark-literal-d.json).
A yang memakai koreksi sama mencatat Quick 1.247,5 ms, Deep 2.308,7 ms,
scan 732,2 ms dan submit 316,3 ms. B/A turun 1,1% untuk scan dan 0,8%
untuk submit. D/A turun 0,8% untuk scan dan 0,9% untuk submit. Seluruh
kondisi selesai dengan 50 scan/submit dan 30 pencarian. D juga mengukur
24 thumbnail dingin dan hangat. Proses CCTV masih terlihat dan kebijakan
daya sama sebelum dan sesudah.
[Raw DV8910 A](evidence/m5132-production/dv-benchmark-literal-a.json) ·
[Rekap DV8910 A/B/D](evidence/m5132-production/dv-benchmark-literal-summary.json).
Regresi host LAN, manifest serta foto pada revisi koreksi lulus 28 uji,
dengan satu uji payload besar opt-in mengacu bukti sebelumnya. Fixture
Chromium pada revisi koreksi lulus migrasi serta restore workspace dengan
hasil Quick parsial identik. [Bukti Chromium setelah koreksi SQL](evidence/m5132-production/web-literal-search-regression.json).

#### Rekap E07 pada revisi pemeriksaan token

A memakai V92 tanpa foto dengan koreksi pencarian yang sama. B memakai
V93 dengan master tersimpan dan foto Mati. D memakai V93 dengan foto Aktif.
Angka adalah p95 dalam ms. Setiap baris lengkap memuat 30 Quick, 30 Deep,
50 scan dan 50 submit. Setiap D juga memuat 24 pasangan thumbnail dingin
dan hangat. Kolom overhead membandingkan scan dan submit terhadap A pada
perangkat yang sama. Rekap ini terpisah dari putaran interleave dan dari
baseline asli sebelum koreksi pencarian.

| Perangkat | Kondisi | Quick | Deep | Scan | Submit | Overhead scan / submit | Thumbnail dingin / hangat | Hasil numerik |
| --- | --- | ---: | ---: | ---: | ---: | --- | --- | --- |
| Poco F6 | A | 548,9 | 682,7 | 276,5 | 171,2 | Pembanding | — | Quick/Deep lulus |
| Poco F6 | B | 574,4 | 697,7 | 314,8 | 179,6 | +13,9% / +5,0% | — | Scan di atas batas |
| Poco F6 | D | 549,9 | 693,0 | 292,2 | 163,3 | +5,7% / −4,6% | 497,3 / 129,7 | Ambang D lulus |
| Realme C11 | A | 1.468,9 | 2.024,6 | 895,1 | 369,2 | Pembanding | — | Quick/Deep di atas batas |
| Realme C11 | B | — | — | — | — | — | — | ADB terputus sebelum pengukuran |
| Realme C11 | D | 1.472,5 | 2.434,7 | 951,1 | 413,9 | +6,3% / +12,1% | 1.961,4 / 140,4 | Quick, Deep, submit dan dingin di atas batas |
| DV8910 | A | 1.247,5 | 2.308,7 | 732,2 | 316,3 | Pembanding | — | Quick/Deep di atas batas |
| DV8910 | B | 1.271,6 | 2.331,7 | 724,2 | 313,9 | −1,1% / −0,8% | — | Quick/Deep di atas batas |
| DV8910 | D | 1.267,6 | 2.285,7 | 726,6 | 313,6 | −0,8% / −0,9% | 1.682,5 / 145,1 | Quick, Deep dan dingin di atas batas |

Poco D/B turun sekitar 7,2% pada scan dan 9,1% pada submit. DV8910 D/B
naik sekitar 0,3% pada scan dan turun 0,1% pada submit. Pada Realme dan
DV8910, Quick dan Deep telah melampaui ambang dalam A sebelum ada foto.
Hasil berpasangan mendukung pengurangan kerja SQL untuk kueri bertoken
angka. Variasi antrean, suhu dan waktu layanan antarproses masih membatasi
atribusi overhead end-to-end, terutama pada Poco, sehingga seluruh
putaran dan ambang asli dipertahankan.

#### Satu putaran optimasi tambahan atas arahan Pemilik

Pemilik membatasi penyempurnaan pada satu putaran tambahan berbasis
profiling. Bila ambang masih terlampaui, pengoptimalan dihentikan dan
milestone tetap OPEN. Profil perangkat memperlihatkan biaya ranking SQL
setelah Pencarian Cepat tidak menemukan kandidat indeks, serta p95 Deep
alias bernomor di atas dua detik pada Realme dan DV8910. Putaran ini
menguji batas token angka langsung pada kolom asli dan pencocokan literal
beberapa kata yang tidak membutuhkan penggantian tanda baca. Fallback typo,
urutan, aturan ketersediaan, barcode, seleksi unit dan ukuran tetap memakai
kontrak lama. Sumber produksi `57fbdf0cfcd8df089401f24056b4d245fc634da9`
memakai skema dan ambang E07 yang sama.

Uji host mencakup 3.388 pasangan batas angka dengan hasil identik. Suite
runtime host lulus 50 uji dan melewati satu uji historis opt-in. Pada Poco
F6, uji SQL berpasangan pada 10.000 SKU menegaskan hasil terurut identik
di 16 kombinasi kueri Quick/Deep. Median Quick untuk nama bernomor turun
dari 105,3 menjadi 80,5 ms, alias bernomor dari 101,7 menjadi 82,8 ms,
dan kueri angka dengan tanda baca dari 115,4 menjadi 88,1 ms. Ini ukuran
SQL pada database yang sama, terpisah dari latensi UI E07.
[Bukti SQL Poco F6](evidence/m5132-production/poco-final-query-probe.json).
DV8910 juga mempertahankan semua hasil terurut. Median Quick nama bernomor
turun dari 595,4 menjadi 459,8 ms, alias bernomor dari 571,6 menjadi 481,5
ms, dan kueri angka dengan tanda baca dari 682,8 menjadi 524,7 ms.
[Bukti SQL DV8910](evidence/m5132-production/dv-final-query-probe.json).
Realme C11 juga lulus keenam belas pembandingan urutan. Median Quick nama
bernomor turun dari 639,6 menjadi 522,2 ms, alias bernomor dari 623,1 menjadi
542,5 ms, dan kueri angka dengan tanda baca dari 859,0 menjadi 605,3 ms.
[Bukti SQL Realme](evidence/m5132-production/realme-final-query-probe.json).
Regresi LAN, barcode, foto dan layout lulus 47 uji, dengan satu uji opt-in
yang memakai bukti payload besar sebelumnya. Analisis Flutter bersih dan
build Web rilis berhasil. Fixture Chromium lulus migrasi, restore workspace
serta pencarian parsial.
[Bukti Chromium](evidence/m5132-production/web-final-boundaries-regression.json).

Retest D end-to-end memakai viewport yang sama, 10.000 SKU, 30 Quick,
30 Deep, 50 scan/submit dan 24 pasangan thumbnail. Tracer fase SQL rinci
dimatikan pada build pengukuran ini. Sampel A/B dari revisi sebelumnya
tetap berada di rekap sebelumnya dan tidak dipakai menghitung overhead
putaran baru. Poco F6 mencatat p95 Quick 529,0 ms, Deep 431,6 ms, scan
297,0 ms dan submit 161,2 ms. Thumbnail dingin 359,4 ms dan hangat 145,7 ms.
Keempat ambang absolut D lulus. Audit 176 file mandiri, enam file paket
operasional, UID dan APK fixture lulus.
[Raw Poco D](evidence/m5132-production/poco-benchmark-final-boundaries-d.json).
DV8910 mencatat p95 Quick 1.283,0 ms, Deep 2.217,8 ms, scan 744,6 ms,
dan submit 315,0 ms. Thumbnail dingin 1.203,8 ms dan hangat 145,1 ms.
Kedua ambang thumbnail lulus. Quick dan Deep masih melampaui ambang.
Audit fixture lulus. Proses Onvifer dan kebijakan daya tetap teramati.
[Raw DV8910 D](evidence/m5132-production/dv-benchmark-final-boundaries-d.json).
Realme menyiapkan 10.000 master dan memulai pengukuran. Runner menangkap
tiga sampel transaksi dan pencarian, lalu shell ADB tidak merespons.
Runner mencatat 24 timeout pembacaan PID dan tidak memperoleh hasil
terminal maupun audit akhir. Tiga sampel parsial disimpan sebagai
diagnostik dan tidak menghasilkan p95 penerimaan. D lengkap dari putaran
sebelumnya masih merupakan pembandingan terakhir Realme yang diaudit.
[Bukti interupsi Realme D](evidence/m5132-production/realme-benchmark-final-boundaries-d-interrupted.json).
Setelah USB kembali terdeteksi, shell Realme merespons, SHA-256 APK dan
UID fixture cocok, dan PID sebelumnya masih teramati. Log yang tersedia
tidak berisi sampel tambahan atau hasil terminal. Proses fixture
dihentikan dan keluarnya diverifikasi. Identitas paket yang terdaftar
tetap cocok saat pembersihan. Audit sidik jari lengkap dari benchmark
terputus tetap belum terverifikasi.
[Bukti pemulihan ADB Realme](evidence/m5132-production/realme-final-benchmark-adb-recovery.json).

### 9.4–9.5 · Integritas aset, tampilan dan regresi

Uji host baru menjalankan pembuatan, penggantian dan kegagalan memperoleh
lease cleanup setelah commit. Master pengganti tetap valid dan master lama
masih ada. Setelah pengaktifan kembali dan arsip/reactivasi, uji memeriksa
ruang kerja lain, kerusakan master, perbaikan dengan byte yang benar,
pelepasan foto, purge barang dengan otorisasi Pemilik, dan cleanup akhir.
Rangkaian host terkait foto, barcode, arsip, checkout dan LAN lulus 54 uji,
dengan uji payload besar opt-in menggunakan bukti sebelumnya. Regresi
LAN memeriksa hasil pencarian, filter, data publik, pairing dan retry
posting. Pada Poco F6, checkout melalui layanan selesai dalam 258 ms
saat penyusunan arsip foto sedang berlangsung. Stok toko aktif berkurang
dari 25 menjadi 24 dan snapshot tetap memulihkan stok 25. Migrasi, dua
mode penyertaan, kelengkapan, kesalahan kode, pemotongan dan data paket
terlindungi lulus pada fixture yang sama.
[Audit checkout dan backup Poco](evidence/m5132-production/poco-refinement-backup-checkout.json).
DV8910 juga lulus pemeriksaan yang sama. Checkout saat penyusunan arsip
selesai dalam 380 ms, diikuti verifikasi stok snapshot.
[Audit checkout dan backup DV8910](evidence/m5132-production/dv-refinement-backup-checkout.json).
Realme C11 menyelesaikan checkout dalam 443 ms saat penyusunan arsip,
memulihkan stok snapshot dan lulus pemeriksaan delapan jalur yang sama.
Kedua arsip kecil dibuat dalam 14,38 dan 14,24 detik. APK, UID dan
seluruh 8.271 file fixture yang sudah ada cocok setelah pengujian.
[Audit checkout dan backup Realme](evidence/m5132-production/realme-refinement-backup-checkout.json).
Pada Poco, restore Aman dan Sederhana memverifikasi master dahulu dan
thumbnail baru muncul setelah pembacaan pertama. Master yang sengaja
dirusak dengan panjang sama ditolak ketika disertakan, sedangkan cadangan
bisnis saja masih berhasil. Referensi sumber dan arsip yang sudah selesai
tetap ada. Paket terlindungi lulus audit.
[Bukti integritas cadangan](evidence/m5132-production/poco-refinement-backup-integrity.json). Build Web rilis dan fixture Chromium lulus. Uji Chromium menambah
perbandingan hasil parsial antara fallback dalam satu lease dan ranking penuh
setelah pemulihan workspace. Rute foto tetap tidak tersedia di Web.
[Bukti Chromium](evidence/m5132-production/web-refinement-regression.json).
APK operasional rilis V93 universal 124.759.480 B, sama ukuran dengan kandidat
terdahulu dan 2.261.044 B lebih besar dari V92 yang memakai koreksi pencarian
identik. Verifikasi paket dan sertifikat cocok pada keduanya, dengan 15
pustaka native dalam tiga ABI, ELF serta alignment ZIP 16 KiB. Selisih native
terkompresi adalah 720.896 B untuk arm64-v8a, 884.736 B untuk armeabi-v7a dan
655.360 B untuk x86_64. Keduanya di-build lokal tanpa pemasangan. Pemeriksaan ulang pada revisi
instrumen fixture menghasilkan ukuran rilis yang sama dengan SHA-256
`cf5719fe3eac88d7b0d0d2762b66138532201f5803bdfe54d8ded623c94582a1`.
Paket operasional dengan pemeriksaan token terbaru juga lulus verifikasi
tiga ABI dan alignment 16 KiB. SHA-256
`e2f70628b93cb01b2434518af51d7db64bb3f8fbe08e2fdadadde67d79a623cb`.
APK rilis pada revisi batas token angka berukuran 124.759.480 B dan memakai
sertifikat, tiga ABI, 15 pustaka dan alignment yang sama. SHA-256
`8d2ff5a7f3ab548d1a00a3c55070d69fb7396987cd787e568cf76ad33b180f77`.
Build tanpa pub sempat memakai registrasi plugin integrasi dari build
fixture. Build standar menyegarkan registrasi dan lulus verifikasi paket
operasional tanpa pemasangan.
[Bukti rilis](evidence/m5132-production/android-refinement-release.json).

Dua puluh kombinasi palet, mode dan ID/EN pada 320 dp serta skala 2×
menunjukkan foto sintetis yang benar-benar didekode, ukuran slot stabil dari
placeholder, semantik, kontras teks, aksi dan target sentuh. Bukti aktual host
[terang](evidence/m5132-production/host-photo-loaded-light-id.png) dan
[gelap](evidence/m5132-production/host-photo-loaded-dark-id.png).
Kasus viewport lanskap tetap memeriksa pelepasan offscreen, jeda checkout
dan pressure. Percobaan rute native awal memperlihatkan batas viewport nyata,
pemulihan struk asinkron, dan lebih dari satu scrollable pada detail.
Fixture kemudian menilai baris yang memang terlihat, menekan tombol
penjualan baru di struk, dan memilih scrollable rincian yang benar.
[Bukti percobaan awal](evidence/m5132-production/poco-refinement-ui-initial-attempts.json).
Pada Poco F6, fixture rute lulus Favorit, Quick, Deep, keranjang, checkout
dengan foto dan tanpa foto, gulir Gudang, rincian, editor, sakelar Pemilik
dan opsi penyertaan manual. Pencarian terbaru menggantikan dua kueri yang
berurutan. Foto Gudang OFF memunculkan teks tanpa pembacaan referensi loader.
Puncak cache terdekode 1.387.200 B, handle tampilan 777.600 B dan antrean
4 dari batas 18. Probe melihat dua kamera dan izin fixture telah tersedia.
Probe tidak mengukur hasil kamera fisik. Paket terlindungi lolos pemeriksaan.
[Bukti rute Poco](evidence/m5132-production/poco-refinement-ui-routes.json).
Pada revisi pemeriksaan token, sembilan pemeriksaan rute Poco lulus kembali.
Puncak cache 1.310.400 B, handle tampilan 777.600 B dan antrean 4/18.
[Bukti rute Poco pada revisi terkini](evidence/m5132-production/poco-current-source-ui-routes.json).
Pada DV8910, pengukuran rute awal membuktikan Favorit, Quick, Deep dan dua
checkout. Percobaan pertama berhenti pada pemilih baris ganda saat transisi
Deep. Percobaan kedua berhenti saat fixture menunggu foto Gudang sebelum
menggulir melewati kontrol filter. Audit identitas dan file fixture cocok.
[Bukti percobaan awal DV8910](evidence/m5132-production/dv-refinement-ui-initial-attempts.json).
Percobaan berikutnya lulus gulir dan pemeriksaan master Gudang. Posisi
tombol edit berada di luar viewport setelah gulir fixture. Uji berikutnya
memusatkan tombol di viewport dan memeriksa bahwa sentuhan dapat diterima.
[Audit percobaan rute DV8910](evidence/m5132-production/dv-current-source-ui-routes-v7-interrupted.json).
DV8910 lulus semua sembilan rute yang berlaku dan tambahan skenario
tanpa kamera setelah perbaikan fixture. Puncak cache terdekode 849.600 B,
handle tampilan 537.600 B dan antrean 3/12. Probe menemukan nol kamera.
Layar menampilkan pesan kamera tidak tersedia tanpa memasang pratinjau.
UID, APK dan semua 10.312 file fixture awal lolos audit. Proses Onvifer
tetap teramati dan `mStayOn` tetap false setelah run.
[Audit rute DV8910](evidence/m5132-production/dv-current-source-ui-routes.json).
Realme C11 lulus delapan pemeriksaan hingga sakelar Pemilik, termasuk
checkout dengan dan tanpa foto. Pencetangan opsi arsip manual belum
terbukti pada run pertama. Fixture sebelumnya hanya memeriksa target
sentuhan terlihat, sehingga pengulangan juga menunggu kontrol aktif.
Koneksi dan audit APK, UID serta file tetap lulus pada percobaan tersebut.
[Audit percobaan rute Realme](evidence/m5132-production/realme-current-source-ui-routes-v8-failed.json).
Retest Realme lulus kesembilan pemeriksaan, termasuk pencetangan dan
pembatalan opsi arsip manual. Puncak cache terdekode 772.800 B, handle
tampilan 777.600 B dan antrean 7/12. Probe menemukan dua kamera dengan
izin kamera fixture belum diberikan. APK, UID dan 8.279 file awal cocok.
[Audit rute Realme](evidence/m5132-production/realme-current-source-ui-routes.json).
Bukti fisik kamera dan pemilih Poco sebelumnya tetap berlaku
karena kedua jalur tidak berubah. Profil foto tetap 640/q75 dan 160/q75.
Pemilik kemudian menjalankan perbandingan fisik Poco F6 pada botol air
minum plastik dan kemasan makanan ringan. Kedua profil menggunakan
frame identik 960×1280 piksel dari jalur kamera yang sama. Pada botol,
640/q75 berukuran 42.567 B dan 800/q79 68.674 B, dengan thumbnail
5.200 B. Pemilik menilai keduanya cukup jernih. Pada makanan ringan,
640/q75 berukuran 50.164 B dan 800/q79 80.577 B, dengan thumbnail 6.388 B.
Pemilik melihat hasil 800 lebih jelas dan menilai 640 masih cukup.
Penghematan 38,0% dan 37,7% mendukung mempertahankan profil 640/q75 dan
turunan 160/q75 untuk identifikasi barang. Foto asli maupun hasil
perbandingan tidak disimpan; bukti berisi ukuran serta pengamatan.
Percobaan pertama gagal pada callback isolate fixture setelah foto diambil.
Perbandingan berhasil sesudah pemrosesan dipindah ke fungsi yang tidak
menangkap state widget. Bukti ini melengkapi pengambilan gelap dengan lampu
dan perbandingan foto nyata host yang sudah ada. E07 dan cakupan perangkat
tetap menghalangi penutupan resmi.
[Bukti kualitas fisik](evidence/m5132-production/poco-physical-photo-quality.json).

### 9.6 · Keputusan penutupan dan rilis

Kandidat V93 tetap OPEN. DV8910 masih melampaui ambang Quick dan Deep
setelah satu putaran tambahan. Pengejaran target dan perubahan kinerja
dihentikan sesuai arahan Pemilik. Sisa bukti tercantum pada gerbang
terkait. `main` berada pada `e597738b8e039cfa9a5125b0239135477f1049c1` saat
verifikasi remote. Paket mandiri Poco F6 tetap pada `0.5.17+91`, UID
10384. Audit terakhir membandingkan 176 file paket mandiri dan enam file
paket operasional tanpa perbedaan. Pemasangan final menunggu penutupan resmi.

## Reproduksi

Pengujian Android wajib mengikuti `tools/test_android.ps1 -PrepareOnly`,
flag `KASIR_FIXTURE_BACKGROUND_PAUSED=true` dan runner ADB in-place dengan
audit paket, ABIs, UID, sertifikat, hash awal dan akhir. Entry smoke
`integration_test/m5132_production_photo_test.dart`; kandidat kinerja
`integration_test/m5132_photo_benchmark_test.dart`. Kontrol A memakai
`integration_test/support/m5132_benchmark.dart` pada baseline V92 dengan
entrypoint yang memanggil `runM5132Benchmark()`, tanpa sumber foto.
`KASIR_M5132_PHOTO_RECOVERY=<namespace angka unik>` memakai marker
`M5132_PHOTO_RESTART_READY` untuk satu restart fixture melalui runner.
`KASIR_M5132_LARGE_BACKUP=true` menambah arsip skala besar pada entry smoke.
`KASIR_M5132_ASSET_INTEGRITY=true` memeriksa turunan yang baru dibuat
setelah restore dan penolakan master rusak pada penyertaan manual.
`KASIR_M5132_CAMERA_QUALITY=true` membuka perbandingan dua profil
dari satu frame fisik pada entry kamera manual.
Untuk E07 metodologi kedua, tambahkan `KASIR_M5132_MATCHED=true`,
`KASIR_M5132_SAMPLES=50`, `KASIR_M5132_SEARCH_SAMPLES=30` dan
`KASIR_M5132_THUMBNAIL_SAMPLES=24`. A memakai cabang pembanding V92
di atas. B memakai `KASIR_M5132_RETAINED_OFF=true`, D memakai
`KASIR_M5132_ACTIVE_ONLY=true`. Pasang setiap APK melalui runner dengan
marker `M5132_BENCH_RESULT` dan audit paket. Evaluasi laporan JSON dengan
`tools/evaluate_m5132_benchmark.py --A <A.json> --B <B.json> --D <D.json>`.
Skor numerik dipisahkan dari hasil runner dan checklist gerbang lain.
Tambahkan `KASIR_M5132_STEADY_VIEWPORT=true` untuk metodologi ketiga.
Retest D terakhir memakai flag ini dan tracer fase Quick dalam keadaan Mati.
Jalankan evaluator dengan `--D` saja untuk menghitung ambang absolut dan
jumlah sampel ketika tidak ada A/B dari revisi serta konfigurasi yang sama.
`KASIR_M5132_OFF_ONLY=true` menjalankan kontrol kandidat Mati sendiri pada
entry benchmark dengan jumlah SKU dan sampel yang sama.
`KASIR_M5132_ACTIVE_ONLY=true` menjalankan kontrol kandidat dengan foto
aktif sendiri dan cakupan master penuh. `KASIR_M511_SEARCH_TRACE=true`
mencatat waktu tahap internal Quick pada run diagnostik. Untuk uji lintas instalasi,
`KASIR_M5132_PHOTO_HANDOFF=<namespace angka unik>` menyiapkan dua arsip
sintetis. `tools/transfer_m5132_photo_fixture.py` menyalin hanya dua arsip
tersebut dan fakta uji, kemudian memverifikasi checksum pada perangkat
penerima. Fixture yang sama mengimpor arsip jika ada direktori `import`.
`KASIR_M5132_RESTORE_FAULT=true` dengan namespace handoff yang sama
menguji penolakan ruang dan rollback restore pada toko sintetis penerima.
Nomor build fixture dapat disamakan untuk menjaga larangan downgrade.
Flag `KASIR_M5132_LARGE_BACKUP=true` membuat fixture cadangan foto yang
melampaui 100 MiB. Aktifkan `KASIR_M5171_PROFILE_STAGES=true` untuk
pengukuran ruang pada tahap pembacaan balik. Fixture kamera manual
`integration_test/m5132_camera_manual.dart` membuka rincian produk
sintetis agar pengambilan foto dapat dilakukan dengan subjek nyata.
Bukti sampel menyertakan ukuran katalog, kondisi, waktu scan, submit,
Quick/Deep, serta durasi antrean/lease yang teramati. Ambang E07 wajib
dinilai dengan workload dan perangkat yang sepadan.
