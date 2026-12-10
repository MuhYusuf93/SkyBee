# Verifikasi integrasi M5.8 lanjutan

## Kandidat penutupan terbaru

Sumber baru `1cab943` memiliki hasil analisis dan uji terarah. Rollout +29 terdahulu tetap sebagai baseline. [Ledger penutupan](M58_FINAL_ACCEPTANCE.md).

## Rekonsiliasi penerimaan akhir

Status tiap platform, baseline hasil Windows dan gate kandidat terbaru disatukan pada [ledger penerimaan akhir](M58_FINAL_ACCEPTANCE.md).

## Versi dan lingkup

Baseline yang diminta `b3afc419013813b49ae270db97745d8bc601d60d`.
Kandidat menggabungkan metadata SKU skema 58, profil dan identitas
skema 59, serta alias dan pencarian skema 60. Uji pengembangan memakai
versi 0.5.8+29. SHA implementasi yang diuji ditulis per bukti karena
pengujian terarah dan build menggunakan kandidat berbeda.

Soak penuh M5.5 tetap dijeda. Data toko tidak dimasukkan ke artefak
atau fixture.

## PASS

- `738eea5` · Tiga kasus Windows terarah meliputi TLS loopback, penyiapan
  sampai transaksi pertama, dan suffix ganda pada Deep Search. Dua
  kasus tambahan pada `f37b270` memeriksa kamera dan fallback manual
  Kasir dalam ID/EN pada 320 px, skala teks 2×.
- Realme C11 · Dua kasus native terisolasi meliputi penjualan pertama
  dalam 27,321 detik sejak mulai mengisi identitas dan scanner sintetis.
  Setelah uji, APK fixture dan 650 hash lama cocok. Paket biasa dan
  SkyBee tidak terpasang pada Realme.
- Router fisik Poco F6–Realme C11 · Negosiasi, batas Global 400 g,
  dua SKU Scoped, jumlah facet dan resolver kode persis lulus.
  Respons Quick 303 ms dan Global 675 ms pada satu sampel.
- Wi-Fi Direct · Realme C11 sebagai host dan Poco F6 sebagai klien
  memeriksa pencarian setelah reconnect, respons penerimaan yang
  hilang sesudah commit dan retry lewat satu permintaan status.
  Stok akhir 6 dengan satu penerimaan dan satu penjualan. APK awal
  dan 1.761/658 hash terverifikasi setelah sesi ditutup.
- Cashcow Poco F6 · EAN-13 berulang menghasilkan dua unit dan QR resmi
  `ProductLabelCode` menghasilkan satu unit SKU yang lain. Bukti
  berasal dari pembacaan optik dan perhitungan SQL di fixture. APK
  fixture awal, 1.673 sidik jari lama, 76 sidik jari SkyBee, dan hash
  database biasa cocok setelah pengujian.
- Chrome 158.0.8127.108 dan Edge 158.0.4370.61 · Fixture demo berpindah
  dari +23 ke pratinjau +29 dalam origin dan profil yang sama. Tidak
  ada unduhan ulang, dua tab untuk ruang yang sama ditolak, ruang
  standar tetap terpisah, browser Back mengembalikan Kasir dan
  katalog masih berfungsi offline setelah dimuat. Pratinjau tidak
  meminta CDN. Chrome Android Realme C11 versi 158.0.8127.107 pada
  viewport 360 px lulus upgrade +23→+29, checkout satu SKU, pemulihan
  struk setelah reload, lalu kembali ke Kasir. Chrome Android pada
  Poco F6 mengulangi pemeriksaan pada viewport 406 px dan lulus.
- Chrome +29 · Arsip Web sintetis menolak frasa salah, memulihkan toko,
  dan menemukan kembali SKU. Waktu penyiapan 3.656 ms dengan satu
  kunjungan simulasi pada harness Playwright.
- Build Android terintegrasi dari implementasi `917380b` · APK
  SkyBee debug ARM64 +29 memakai paket `com.example.kasir_app.skybee`,
  sertifikat sama dengan SkyBee +25 terpasang, dan alignment 16 KiB.
  APK ordinary release +29 memakai paket `com.example.kasir_app` dan
  ABI ARM64. Keduanya berupa artefak pratinjau.
- Poco F6 · Benchmark isolasi satu ukuran menyelesaikan 50.000 SKU
  dengan delapan pengukuran per operasi. P95 Quick berindeks 463 ms,
  Global 5.007 ms, Scoped 283 ms dan facet ukuran Scoped 216 ms.
  APK fixture, 1.675 sidik jari fixture, 76 sidik jari SkyBee dan
  database biasa cocok setelah pengujian.
- Windows · Satu sampel paralel dengan kueri Scoped, facet, penerimaan
  dan checkout menjaga ID SKU, nilai stok/biaya dan integritas FK.
  Durasi selesai dari awal sampel masing-masing 9, 16, 28 dan 60 ms.
- Formatter dan analyzer kandidat integrasi selesai tanpa temuan
  setelah tiga peringatan lint diperbaiki.
- Pembandingan fakta SQLite 57→60 · Uji Windows membandingkan kolom
  lama per baris untuk SKU bernol awal, supplier, stok dan expiry,
  member, penjualan kredit, pembayaran sebagian, retur, alokasi
  batch dan draf aktif. PIN lama tetap menjadi mode awal setelah
  migrasi dan FK lulus. Realme C11 lulus pengujian fakta yang sama
  melalui SQLCipher, serta rollback dan retry pada V58. Fixture Windows
  juga menyebabkan kegagalan setelah V59, saat DDL V60 dimulai, lalu
  membuktikan rollback dan retry. APK fixture
  awal dan 654 hash lama cocok. Paket biasa dan SkyBee tidak dipasang
  pada Realme.

## FAIL

- Windows `7c82072` selesai dengan 1.059 PASS, 6 skip bawaan dan 3 FAIL.
  Ketiga kasus lulus uji ulang terarah. Putaran `9a54335` berikutnya
  berhenti tanpa penutup suite dengan 877 PASS, 6 skip dan 4 FAIL
  terkait timeout. Regresi panel sempit pada kandidat integrasi telah
  lulus ulang. [Klasifikasi Windows](M58_WINDOWS_REGRESSION.md).
- Benchmark Poco F6 menyelesaikan sampel sampai 25.000 SKU, kemudian
  kasus kumulatif melewati timeout sebelum ada angka 50.000 SKU.
  APK dan 1.658 hash fixture serta 76 hash SkyBee cocok setelah uji.
  Putaran 50.000 terpisah kemudian selesai. P95 Global pada 50.000
  melampaui sasaran awal respons 300–500 ms.
  [Angka Windows dan Android](M583_DEEP_SEARCH.md).

## BLOCKED

- DV8910 terotorisasi ADB. Tiga upaya tes C2 berhenti pada transport
  Flutter VM sebelum kasus dijalankan. APK lama serta 1.496 hash
  diverifikasi setiap kali. Fixture LAN fisik dapat berjalan tanpa
  transport Flutter VM. Dua putaran DV8910 berhenti saat pairing
  socket dan menyisakan DV8910 sebagai klien belum terverifikasi.
- Rollout SkyBee dan promosi Web standar menunggu bukti penerimaan
  integrasi dan jalur recovery yang dapat digunakan. Build operasional
  standar tercatat +25 pada Poco F6 dan +23 pada Web lokal.

## NOT RUN

- Google Drive nyata, pengukuran puncak RAM dan jank, serta
  distribusi waktu antrean checkout atau restock di bawah beban berulang.
  Wi-Fi Direct C3 dengan router mati belum dijalankan.
- Pemasangan, startup, dan migrasi pada data SkyBee yang dipakai
  pengguna. Promosi Flutter Web standar pada origin yang digunakan
  pengguna. Kedua aksi menunggu gate.

## Hasil integrasi dan rollout lokal · 9 Desember 2026

### PASS

- Windows menemukan seluruh 170 file tes. Setelah mengganti hasil file
  `m56_redesign_test.dart` dan `m5_settings_ui_test.dart` dengan hasil
  uji ulang final serta memverifikasi satu kegagalan fixture Gudang,
  gabungan mencatat **1.075 PASS dan 6 skip bawaan** tanpa kegagalan
  tersisa dalam kasus yang dihitung. Ini gabungan beberapa proses.
  Di luar dua file tersebut, 1.033 kasus lulus pada putaran luas dan
  satu kasus gagal lulus ulang. M56 lulus 6 dengan 3 skip. Pengaturan
  backup lulus 35. Penjelasan reproduksi dan log ada pada
  [laporan regresi Windows](M58_WINDOWS_REGRESSION.md).
- Poco F6 · SkyBee +25→+29 terpasang in-place pada pukul 07.58 WIB.
  Pengguna melaporkan pemulihan cadangan terbaru berhasil sebelum
  pemasangan. Paket, UID 10384, sertifikat, ABI ARM64, alignment 16 KiB,
  versi naik, dan hash APK terpasang terverifikasi. Seluruh 81 sidik
  jari terlindungi sebelum startup cocok. Kasir terbuka setelah migrasi.
  Audit V57→V60 mencocokkan kolom lama pada 128 tabel dan lulus FK serta
  `quick_check`. Bukti menyatakan kesetaraan fakta setelah migrasi.
  Paket biasa, database biasa, paket fixture, dan pembungkus kunci DB
  SkyBee cocok sebelum dan sesudah startup. Tidak ada transaksi uji di
  database SkyBee yang digunakan pengguna.
- Flutter Web standar +29 aktif pada origin semula. Migrasi sintetis,
  penjualan dan CSV Chrome/Edge, serta startup loopback telah diperiksa.
  [Panduan Web](M56_WEB.md).
- Poco F6 · Putaran 50.000 SKU pada kandidat baru lulus. P95 Global
  2.233 ms dari 5.007 ms. P95 Quick berindeks 465 ms, Scoped 282 ms,
  facet ukuran 215 ms, dan facet kelompok Global 2.160 ms. APK fixture
  serta 1.680/81 sidik jari fixture dan SkyBee cocok.
- DV8910 · Fixture mandiri V60 juga lulus kueri 600 ml dari nama lama
  `0,6-l`. APK fixture lama serta 1.502 sidik jari cocok.

### FAIL

- Putaran luas Windows `1d0fcf8` dihentikan tanpa acara `done` pada
  1.034 PASS, 5 skip dan 4 FAIL. Dua kasus masih tanpa hasil terminal.
  Hasil awal dipertahankan. Koreksi yang lulus dicatat sebagai uji ulang.
- P95 Global di Android tetap melewati sasaran awal 300–500 ms. Quick
  berindeks tetap di sekitar 465 ms pada Poco 50.000 SKU dan 283 ms pada
  Realme 10.000 SKU. Pengukuran memakai fixture debug, delapan sampel.

### BLOCKED

- Rangkaian Flutter VM native lengkap DV8910 terhambat transport.
  DV8910 sebagai klien router juga masih terhambat pairing socket.
  Bukti router dan Wi-Fi Direct lintas Poco F6–Realme C11 berlaku pada
  peran dan cakupan yang sudah diuji.

### NOT RUN

- Akun Google Drive nyata, Wi-Fi Direct C3 dengan router dimatikan,
  distribusi latensi antrean transaksi berulang, puncak RAM dan jank.
  Soak penuh M5.5 tetap dijeda.

### Artefak yang diverifikasi

Berkas Android tersimpan di `build/m58-followup` pada worktree
`m58-c2-device`. ZIP Web tersedia pada `build/m58-followup` checkout utama.
Artefak berasal dari sumber aplikasi `1d0fcf8`. Commit sesudahnya
menambah bukti, dokumentasi, dan perbaikan fixture.

| Berkas | SHA-256 |
| --- | --- |
| `skybee-0.5.8+29-resumed.apk` | `5ce1a4a599fb0856fdfdc312548fb037fd8c42a4aae30451d8d5d611d097958a` |
| `ordinary-0.5.8+29-resumed.apk` | `14dec0496ab21fdbfec58119c3e0e0de5b46c1403fdd85361a0cd75f3c591d17` |
| `skybee-kasir-web-0.5.8+29-resumed-preview.zip` | `5281122bc351329d01224ced88231438c8ee8174df17858d0614cc85f8253109` |

APK ordinary diperiksa identitas dan alignment, tanpa dipasang. Bukti
pemasangan SkyBee yang telah diringkas tersimpan di
`build/m58-followup/poco-skybee-v29-rollout-evidence.json`.

## Verifikasi dilanjutkan · 9 Desember 2026

- **PASS** · Basis `23ee45a` telah diperiksa ulang. Tiga suite tracking
  dan widget Gudang lulus 33 kasus, termasuk mode biaya tersembunyi,
  dua replika dalam suite tracking dan konfirmasi opname nol. Uji
  pencarian dan transaksi paralel sesudah `1d0fcf8` lulus 17 kasus
  dan satu skip opt-in. Uji preflight SkyBee Windows lulus lima kasus,
  termasuk V57→V60 dengan interupsi setelah bukti disiapkan dan retry.
- **PASS** · Realme C11, 10.000 SKU, delapan sampel per operasi. P95
  Global turun dari 3.531 menjadi 1.928 ms, Quick berindeks dari 300
  menjadi 283 ms, Scoped tetap sekitar 267 ms. Aset lama fixture cocok
  dengan 663 sidik jari. Hasil pengukuran layanan debug ini terpisah
  dari UX typing, RAM puncak, dan jank.
- **PASS** · Chrome membuka ruang standar sintetis +23 pada +29.
  Chrome dan Edge menguji checkout dan CSV dengan satu baris barang dan
  satu penjualan yang mempunyai ID serta nilai Rp5.000 yang cocok.
  47 aset kandidat `1d0fcf8` cocok sesudah disalin ke `build/web` pada
  checkout utama. Origin standar yang sama menyajikan +29 dan HTTP 200.
  Chrome membuka penyiapan pada profil sementara tanpa permintaan
  eksternal. Profil browser pengguna tidak ikut dibuka. Build +23 lama
  disimpan di `build/m58-followup/web-standard-retained-0.5.8+23`.
- **FAIL** · Putaran `23ee45a` berakhir tanpa `done` dengan 794 PASS,
  5 skip bawaan dan 8 hasil gagal. Kegagalan ganda berasal dari fixture
  Gudang yang dipanggil dari beberapa suite. Suite penuh baru memakai
  `1d0fcf8`. P95 Global pada Realme masih melampaui sasaran 300–500 ms.
- **PASS** · Realme C11 lulus preflight SQLCipher V57→V60 serta dua kasus
  Deep Search dan konkurensi pada fixture yang sama. Ketiga kasus
  memulihkan APK fixture awal dan 664 sidik jari. Analyzer tanpa temuan.
- **PASS dilaporkan pengguna** · Pengguna mengekspor cadangan terkini di
  Poco F6 dan melaporkan pemulihan arsip selesai. Codex melakukan
  pemeriksaan baca-saja sesudahnya. ADB mengonfirmasi paket +25, UID
  10384, berkas database aktif, bukti V57 selesai, dan aplikasi terbuka.
- **BLOCKED** · Pemasangan Android menunggu penyelesaian gate regresi
  integrasi dan verifikasi akhir artefak. Web lokal sudah diperbarui.
- **NOT RUN** · Startup/migrasi pada data SkyBee pengguna, akun Drive
  nyata, dan uji Wi-Fi Direct C3 dengan router mati.

ZIP Web `build/m58-followup/skybee-kasir-web-0.5.8+29-resumed-preview.zip`
tersedia pada checkout utama. SHA-256
`5281122bc351329d01224ced88231438c8ee8174df17858d0614cc85f8253109`.

## Checkpoint aman · 9 Desember 2026

### PASS

- Poco F6 · EAN-13 `2100000005833` menambah `barang uji coba cashcow`
  dua kali melalui dua scan. QR produk menambah `barang uji kode QR`
  satu kali. Jumlah tetap 2 dan 1 setelah empat detik. APK lama,
  1.673 sidik jari fixture, 76 sidik jari SkyBee, dan DB biasa cocok.
- DV8910 · Fixture mandiri yang dibangun melalui `tools/test_android.ps1`
  membuka SQLCipher V60, menyelesaikan penyiapan Sederhana tanpa PIN,
  memeriksa identitas member dan facet, serta mencatat checkout kredit
  beserta HPP. APK lama serta 1.500 sidik jari cocok.
- Realme C11 · SQLCipher menjaga FK, ID SKU, HPP, jumlah dan nilai stok
  ketika Scoped, facet, penerimaan, dan checkout mulai bersamaan. Waktu
  selesai dari satu sampel masing-masing 267, 450, 949 dan 2.048 ms.
  APK lama serta 661 sidik jari cocok setelah uji.
- Realme C11 · Benchmark terpisah 10.000 SKU lulus. P95 Quick berindeks
  300 ms, Global 3.531 ms, Scoped 267 ms, facet ukuran 200 ms dan facet
  kelompok Global 2.249 ms. APK lama serta 662 sidik jari cocok.
- Chrome desktop · Ruang standar sintetis +23 dibuka kembali di +29
  dengan profil dan origin yang sama. PIN lama tetap membuka Pengelolaan.
  SKU, nomor struk, dan nilai Rp4.200 tetap sama. Demo tetap terpisah.
- `411fff0` · Dua kasus allowlist onboarding, dua kasus dokumen Kasir
  ID/EN, dan delapan kasus widget terkait lulus pada pengujian terarah.

### FAIL

- Snapshot putaran Windows `23ee45a` mencatat 792 PASS, 3 skip bawaan,
  dan 5 FAIL. Putaran masih berjalan saat snapshot. Dua kasus memakai
  allowlist onboarding V58, satu dokumen Kasir memeriksa UI terlalu dini,
  dan dua fixture Gudang menunggu IO di dalam clock widget. PASS uji
  ulang di `411fff0` dicatat terpisah dari kegagalan putaran penuh.
- P95 Global 5.007 ms pada Poco F6 (50.000 SKU) dan 3.531 ms pada Realme
  C11 (10.000 SKU) melampaui sasaran awal hasil pencarian 300–500 ms.

### BLOCKED

- Suite native lengkap DV8910 masih terhambat transport Flutter VM.
  Dua percobaan DV8910 sebagai klien router berhenti pada pairing socket.
  Uji SQLCipher mandiri dan uji router dengan Realme memberi bukti
  terpisah pada ruang lingkup yang dicatat.
- Realisasi pemasangan SkyBee +29 tertahan oleh gate integrasi dan bukti
  cadangan +25 yang masih dapat dipulihkan. SkyBee di Poco F6 tetap +25.
  Promosi Web standar juga dijeda di +23 pada checkpoint ini.

### NOT RUN

- Startup dan migrasi pada SkyBee pengguna, promosi Flutter Web standar,
  Google Drive nyata, Wi-Fi Direct C3 dengan router mati, distribusi
  antrean checkout atau penerimaan, puncak RAM, dan jank.

## Lanjutkan dari checkpoint

1. Baca peristiwa terminal `done` pada
   `build/m58-followup/windows-integrated-c4-rerun.jsonl` di worktree
   `m58-c2`. Hitung `testDone` nonhidden dan pisahkan skip. Uji ulang
   kegagalan tambahan secara mandiri. Tunggu putaran ini selesai sebelum
   memulai suite penuh akhir.
2. Gabungkan `codex/m58-c4-verification` (`8e9f7c2`) ke `codex/m58-c3`.
   Cabang verifikasi mencakup rollback V60 (`377e318`), uji konkurensi
   (`2d38551`), perbaikan fixture Windows (`411fff0`), dan SQLCipher
   mandiri DV8910. Gunakan bukti yang sudah tersimpan di
   `build/m58-followup` pada worktree `m58-c2-device`:
   `windows-onboarding-allowlist-corrected.log`,
   `windows-receipt-policy-ready.log`, `windows-m53-feature-drain.log`,
   `dv-c4-smoke.log`, `realme-c4-concurrent.log`,
   `cashcow-poco-dual-physical.log`, dan
   `web-standard-synthetic-upgrade-stored-sale.log`. Bukti benchmark
   `realme-c4-10k-repeat.log` dan `poco-c4-bench-50k.log` ada di `m58-c2`.
3. Bandingkan latensi Global dengan baseline sebanding, diagnosis dan
   ukur ulang setelah koreksi. Selesaikan gate regresi dan penerimaan
   yang masih terbuka. Gunakan kembali bukti optik dan Wi-Fi Direct
   selama jalur aplikasi terkait masih sama. Soak penuh M5.5 tetap dijeda.
4. Siapkan cadangan terkini SkyBee +25 yang sah dan dapat dipulihkan
   sebelum pemasangan. Bukti pemulihan fixture dan cadangan lama belum
   membuktikan pemulihan toko aktif. APK +29 hanya pratinjau. Untuk Web,
   47 berkas statis +29 telah diverifikasi dan disiapkan di checkout utama
   pada `build/m58-followup/web-standard-v29-staged`. `build/web` masih
   +23. Setelah gate terkait lulus, sajikan pada origin sebelumnya
   `http://127.0.0.1:8765/`, verifikasi HTTP, dan pertahankan state browser.
   Jangan promosikan ke `main` sebelum penerimaan dan pemulihan siap.

## Artefak pratinjau

Artefak lokal disimpan di `build/m58-followup` pada worktree pengujian.
Hash SHA-256 berikut berasal dari berkas yang diperiksa.

| Artefak | SHA-256 |
| --- | --- |
| `skybee-0.5.8+29-integrated-preview.apk` | `6cdeae7c813e2cc2eeb545e0d89b55bfe2f650b180b6e200221949123a71d3a4` |
| `ordinary-0.5.8+29-integrated-preview.apk` | `aaf6ca77e7e1c1fe004683ee96fce68e17f4c21812e7cea3e0a9561300252312` |
| `skybee-kasir-web-0.5.8+29-integrated-preview.zip` | `e7cc0ef6ce8f67a00b7ce7ddc1a8280e1ea7dd761c05e260b70b42606dd96d3a` |

[Rancangan dan peta 36 keputusan](M581_582_583_DESIGN.md) ·
[Laporan C1](M581_VARIANTS.md) · [Laporan C2](M582_ADAPTIVE_PROFILE.md) ·
[Laporan C3](M583_DEEP_SEARCH.md).
