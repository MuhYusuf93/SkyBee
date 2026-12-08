# Verifikasi integrasi M5.8 lanjutan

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
