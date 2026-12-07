# M5.8.1 · Kelompok produk — kandidat

Baseline `8ceee81274f5296ee3808898407959a281dde8bd`, 0.5.8+25,
skema 57. Kandidat menaikkan skema menjadi 58. Lihat
[kontrak dan peta keputusan](M581_582_583_DESIGN.md).

## Implementasi

- SKU mandiri tetap memakai form dan layanan lama. **Per Kelompok**
  menampilkan kelompok dan SKU mandiri. Penghitungan pada baris kelompok
  adalah jumlah SKU aktif. Kedua jenis baris memakai cursor nama/ID.
- Pemilik dapat mengaktifkan **Kelompok Produk**, **Atribut Varian** dan
  **Pendataan Banyak Ukuran** di pengaturan Fitur. Child preference tetap
  tersimpan saat parent dimatikan. Kelompok dan produk yang ada tetap terbaca.
- Editor kelompok menyimpan label atribut sebagai metadata. Tandai SKU
  kandidat yang akan disimpan. Pembuatan satu draft memanggil validasi SKU
  dan penerimaan stok awal dalam satu transaksi. ID draft mencegah
  pembuatan ganda sesudah commit. Gagal satu SKU membatalkan transaksi.
- Kaitkan, pindahkan, atau lepaskan SKU lama melalui Per Kelompok. ID,
  barcode, saldo, dan fakta lama dipertahankan. Duplikat diperiksa
  berdasarkan pilihan varian, dimensi dan ukuran canonical, serta pembeda.

## Verifikasi dan batas

Suite terarah Windows mencakup inventaris, database, settlement, dan retry
checkout. Hasilnya 31 lulus. Dua kasus M5.8.1 mencakup rollback batch,
ukuran yang setara, retry, halaman SKU, migrasi 57, dan kait/lepas SKU.
Dua uji widget tambahan lulus untuk peralihan utang → tunai dengan dan
tanpa pilihan member, termasuk pemeriksaan satu jalur Hutang semua. Total
33 kasus terarah. Analyzer bersih.

| Perangkat | SQLCipher terisolasi | Pemeriksaan sesudah uji |
| --- | --- | --- |
| Poco F6 | 2 lulus | APK fixture asal cocok, 1.612 sidik jari fixture dan 76 sidik jari SkyBee cocok. Sidik jari database operasional cocok. |
| Realme C11 | 2 lulus | APK fixture asal dan 622 sidik jari fixture cocok. Paket operasional dan SkyBee absen sebelum/sesudah uji. |
| DV8910 | 2 lulus | APK fixture asal dan 1.481 sidik jari fixture cocok. Paket operasional dan SkyBee absen sebelum/sesudah uji. |

Satu putar balik arsip portable Android juga lulus pada Poco F6 dalam
mode satu peran. Restore memakai key tujuan yang berbeda. Sidik jari
tabel bisnis cocok, termasuk kelompok, pilihan varian, dan kait SKU.
Paket fixture asal dipulihkan, 1.615 sidik jari fixture dan 76 sidik jari
SkyBee cocok. Database operasional kembali cocok. Putaran portable mode
peran terpisah dan perangkat ARM32 belum dijalankan pada kandidat ini.

Kampanye baseline Windows dimulai sebelum perubahan kode. Delapan kegagalan
yang sudah tercatat muncul lagi, termasuk fixture kredit yang tidak
memenuhi kebijakan telepon member dan widget Kasir. Runner melaporkan
235 lulus, 2 dilewati, dan 18 gagal sebelum dihentikan saat teardown
`cashier_layout_test.dart` masih tertahan. Klasifikasi lanjutan diperlukan
untuk kegagalan tambahan dan error skema fixture pada kampanye paralel.

Build Flutter Web kandidat dijalankan di origin loopback uji tersendiri.
Chrome membuka kembali data demo dari build +23 tanpa unduhan tambahan,
memilih saran Kasir, menampilkan SKU mandiri di **Per Kelompok**,
mengaktifkan pembuatan kelompok, dan menyimpan kelompok uji setelah
menguji tampil/sembunyi label atribut. Cadangan berisi kelompok tersebut
berhasil dipulihkan dengan autentikasi segar. Slot browser berpindah dan
kelompok muncul kembali setelah reload.
Build kandidat belum dipromosikan ke origin Web standar. APK `.skybee`
yang terpasang di Poco F6 juga belum berpindah ke skema 58.

APK pratinjau debug ARM64
`build/m58-followup/skybee-c1-v58-arm64-preview.apk` lulus pemeriksaan
paket `com.example.kasir_app.skybee`, build 26, tanda tangan, dan alignment
16 KiB. SHA-256
`e6dcfa1ee81fb87baa568b579e06263b3f321c5e06d11e8a32fd428eec201c8a`.
Kandidat ini hanya dibangun lokal. Entrypoint SkyBee memang dibatasi ke debug.

Yang masih membuka gate C1 mencakup saran grouping, pilihan dan perubahan
bulk lanjutan, label kelompok pada seluruh alur SKU, dan penerimaan pada
jalur transaksi, stok, dan cetak yang belum tercakup. C2, C3, dan
penerimaan akhir menunggu bukti gate terkait.
