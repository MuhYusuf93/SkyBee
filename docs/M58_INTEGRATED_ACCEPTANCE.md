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
- Cashcow Poco F6 · EAN-13 berulang menghasilkan dua unit dan QR resmi
  `ProductLabelCode` menghasilkan satu unit SKU yang lain. Bukti
  berasal dari pembacaan optik dan perhitungan SQL di fixture.
- Chrome 158.0.8127.108 dan Edge 158.0.4370.61 · Fixture demo berpindah
  dari +23 ke pratinjau +29 dalam origin dan profil yang sama. Tidak
  ada unduhan ulang, dua tab untuk ruang yang sama ditolak, ruang
  standar tetap terpisah, browser Back mengembalikan Kasir dan
  katalog masih berfungsi offline setelah dimuat. Pratinjau tidak
  meminta CDN. Pengujian arsip Chrome +27 memakai dua profil terisolasi
  dan memeriksa frasa salah, frasa benar serta data yang dipulihkan.
- APK SkyBee debug ARM64 `f37b270` · Identitas paket
  `com.example.kasir_app.skybee`, versionCode 29, sertifikat dan
  alignment 16 KiB diperiksa pada artefak pratinjau. SHA-256
  `7dba8f7ac6c942d03140d419de092b9db7fac7f9c9c4147dcf1260d54737831e`.
  Build ini tidak dipasang.
- Pembandingan fakta SQLite 57→60 · Uji Windows membandingkan kolom
  lama per baris untuk SKU bernol awal, supplier, stok dan expiry,
  member, penjualan kredit, pembayaran sebagian, retur, alokasi
  batch dan draf aktif. PIN lama tetap menjadi mode awal setelah
  migrasi dan FK lulus. Bukti ini memakai fixture sintetis.

## FAIL

- Windows `7c82072` selesai dengan 1.059 PASS, 6 skip bawaan dan 3 FAIL.
  Ketiga kasus lulus uji ulang terarah. Putaran `9a54335` berikutnya
  berhenti tanpa penutup suite dengan 877 PASS, 6 skip dan 4 FAIL
  terkait timeout. Regresi panel sempit pada kandidat integrasi telah
  lulus ulang. [Klasifikasi Windows](M58_WINDOWS_REGRESSION.md).
- Benchmark Poco F6 menyelesaikan sampel sampai 25.000 SKU, kemudian
  kasus kumulatif melewati timeout sebelum ada angka 50.000 SKU.
  APK dan 1.658 hash fixture serta 76 hash SkyBee cocok setelah uji.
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

- Wi-Fi Direct C3 dan Chrome Android untuk upgrade
  Web terintegrasi, Google Drive nyata, serta pengukuran peak RAM/jank
  dan antrean checkout atau restock dalam beban bersamaan.
- Pemasangan, startup, dan migrasi pada data SkyBee yang dipakai
  pengguna. Promosi Flutter Web standar pada origin yang digunakan
  pengguna. Kedua aksi menunggu gate.

[Rancangan dan peta 36 keputusan](M581_582_583_DESIGN.md) ·
[Laporan C1](M581_VARIANTS.md) · [Laporan C2](M582_ADAPTIVE_PROFILE.md) ·
[Laporan C3](M583_DEEP_SEARCH.md).
