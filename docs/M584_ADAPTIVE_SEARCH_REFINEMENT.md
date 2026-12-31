# M5.8.4 · Adaptive Search Refinement · OPEN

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

## Gerbang, perangkat dan isolasi

| Perangkat | APK awal dan percobaan pertama | Benchmark sebanding | Status penerimaan |
| --- | --- | --- | --- |
| Poco F6 | Baseline pertama gagal sebelum ukur karena seed stok sintetis. UID dan sidik jari awal cocok, termasuk 6 file operasional dan 180 file mandiri. | Baseline dan kandidat awal selesai, 360 sampel masing-masing. Putaran 1 (72 sampel), putaran 2 dan 3 (masing-masing 360), serta probe rute akhir lulus sebagai eksekusi fixture. | OPEN |
| Realme C11 | Kegagalan seed yang sama; UID dan 8.290 fingerprint fixture cocok. Paket operasional dan mandiri absen. | Baseline terputus setelah 89 sampel pada 500 SKU. Transport menolak respons shell dan audit run itu belum lengkap. ADB pulih dan baseline ulang selesai 360 sampel tanpa timeout. Audit fixture, UID dan APK awal lulus. Kandidat putaran 3 berjalan. | BERJALAN |
| DV8910 (hardware) / AX810 (reported model) / DV8947-KIX (reported device) — Android 11 | `192.168.0.102:5555` terotorisasi saat pemeriksaan awal. Penarikan APK awal habis waktu sebelum instalasi. | Setelah reboot oleh Pemilik, ADB kembali merespons dan launcher CCTV aktif. Satu force-stop viewer lulus sesuai izin. ADB kembali timeout pada audit `run-as … ls` sebelum pemasangan baseline. Perintah membuka viewer habis waktu. Pada reboot kedua oleh Pemilik, uptime 37,46 detik dicatat, Onvier dihentikan segera, audit data fixture lulus dan pengukuran baseline berjalan. | BERJALAN |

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
  dan putaran 3. Tahap instalasi
  mandiri masih menunggu status CLOSED.
## Hasil putaran 3 dan keputusan kandidat

Sumber kandidat `b1ad05e6d57807dfa1237901c5aba012662e0968`, versi
`0.5.17+94 / V94`. Putaran 3 mempertahankan kandidat ketat dan urutan
popularitas yang dinilai, dengan tiga putaran optimasi terpakai. Tidak
ada perubahan skema. Scan stress membaik terhadap putaran 2 dan berada
dalam target +10% pada putaran 3; pembacaan ini tidak membuktikan sebab
kausal antar perubahan. Deep normal `sabun` masih lebih lambat secara
material dari baseline. Putaran 3 dipilih sebagai kandidat terukur untuk
gerbang berikutnya, dan **belum merupakan rilis yang diterima**.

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
masih harus dicatat jika menjadi gerbang penutupan. Bukti historis M5.8,
M5.11 dan M5.13.2 dipakai sebagai cakupan regresi historis, tanpa
menggantikan pengukuran kandidat.

## Matriks penerimaan sementara

| Cakupan | Poco F6 | Realme C11 | DV8910 |
| --- | --- | --- | --- |
| Paket, UID dan sidik jari sebelum/sesudah | PASS, fixture dan dua paket terlindungi cocok. | PASS percobaan seed pertama; audit pada run yang terputus kemudian belum lengkap. | BLOCKED sebelum pemasangan baseline. |
| Korpus tipologi dan ranking sebelum LIMIT | PASS untuk skenario 500/10.002 dan probe UI. | BERJALAN pada firmware RMX3231. | NOT RUN karena ADB tidak stabil. |
| Ambang Quick/Deep absolut | PASS pada skenario terukur di putaran 3. | BERJALAN. | NOT RUN. |
| Scan dan commit | PASS scan. FAIL target commit 10% pada stress; toleransi belum disetujui. | BERJALAN. | NOT RUN. |
| Integritas, baris yang dipilih, hasil UI dan setelan | PASS pada skenario yang terukur. | BERJALAN. | NOT RUN. |
| Tap kamera fisik, skenario refresh berat dan penyelesaian facet | NOT RUN dalam fixture benchmark utama. | NOT RUN dalam fixture benchmark utama. | NOT RUN. |
| Rollout mandiri | BLOCKED karena milestone OPEN. | Tidak berlaku. | Tidak berlaku. |

Gerbang perangkat wajib tetap berlaku. Baseline ulang Realme
menghasilkan Quick `xabun` p95 6.053,6 ms pada 10.002 SKU
(median 6.015,5 ms) serta Deep `xabun` 4.790,7 ms p95. Kedua angka
melampaui kebijakan bertingkat. Angka dasar ini dipisahkan dari
hasil kandidat putaran 3 yang masih berjalan.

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
