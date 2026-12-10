# M5.8.1 · Kelompok produk — kandidat

## Edit massal kandidat penutupan

Layanan memperluas pratinjau perubahan harga ke atribut master, kemasan dan garansi pada SKU terpilih. Edit pemasok utama menjaga pemasok alternatif. Revisi pratinjau, stok dan nilai HPP diperiksa di fixture. Chrome menguji pratinjau serta konfirmasi kategori. [Ledger penerimaan](M58_FINAL_ACCEPTANCE.md).

## Rekonsiliasi penerimaan akhir

Generator membawa kategori, rak, pemasok, harga, kemasan dan garansi dari draft awal. SKU terpilih dapat diedit sebelum disimpan. Uji pratinjau massal yang tersedia mencakup perubahan harga dengan persetujuan. [Ledger 36 keputusan](M58_FINAL_ACCEPTANCE.md).

## Status integrasi terkini

Pengujian C4 mencakup perubahan SKU C1, preflight V57→V60, pemulihan
fixture, serta pemasangan +29 di Poco F6 dan Web standar. Audit startup
Poco membandingkan kolom lama pada 128 tabel. Batas penerimaan dan
hasil aktual dicatat pada [laporan integrasi](M58_INTEGRATED_ACCEPTANCE.md).

## Lanjutan dari b3afc41

Editor dapat membentuk kandidat dari nilai varian dan ukuran eksplisit.
Ukuran setara digabungkan secara canonical. Kandidat baru mulai tanpa
pilihan, dan SKU hasil generator perlu ditinjau melalui form barang sebelum
disimpan. Nilai awal kategori, pemasok, rak, harga, kemasan, dan garansi
dapat diedit pada setiap SKU. SKU/barcode dan nilai stok atau biaya awal
dimasukkan untuk tiap SKU.

Daftar kelompok menawarkan saran SKU mandiri dari pencarian Gudang.
Pemilik atau petugas dengan hak inventaris memilih saran dan mengisi
atributnya secara eksplisit. Perubahan harga eceran/grosir massal memakai
pilihan SKU, pratinjau, validasi biaya dan revisi, serta konfirmasi sebelum
satu transaksi menyimpan perubahan dan riwayat.

Label kelompok, varian, ukuran, dan pembeda dipakai untuk katalog aktif,
keranjang, promo, laporan potensi per barang, snapshot penjualan dan
penerimaan baru, serta daftar opname.
Nama master dan snapshot transaksi sebelum perubahan dipertahankan.

Per Produk dan Per Kelompok memakai filter Gudang yang sama. Jumlah SKU
pada grup mengikuti filter. Jika pengurutan memakai stok, perubahan,
atau popularitas, grup mengambil posisi SKU terbaik menurut urutan itu.
Daftar barang dalam grup menerima filter dari daftar induk.

- **PASS** · Windows, lima kasus M5.8.1, termasuk rollback migrasi 58 dan
  percobaan ulang. Uji transaksi menggunakan SKU yang sama untuk checkout,
  penerimaan dan opname, serta memeriksa HPP retur dan snapshot struk
  setelah grup berganti nama. Android, lima kasus SQLCipher masing-masing
  di Poco F6, Realme C11, dan DV8910, termasuk arsip dan pemulihan grup.
  Chrome, peningkatan fixture +23, pembuatan empat kandidat dengan satu
  SKU terpilih, pratinjau harga, arsip dan pemulihan grup, serta pencarian
  yang membatasi grup dan daftar SKU pada kandidat +26.
- **FAIL** · Kampanye regresi luas memiliki kasus yang belum terselesaikan.
  Klasifikasi dan perbaikan infrastruktur ada pada
  [laporan regresi Windows](M58_WINDOWS_REGRESSION.md).
- **BLOCKED** · Gate lanjut dan rollout menunggu syarat penerimaan C1.
- **NOT RUN** · C2, C3, penerimaan terintegrasi C4, dan rollout kandidat
  ke database pengujian mandiri yang digunakan pengguna.

Regresi PIN tambahan lulus di Windows dan pada fixture Poco F6. APK
fixture sebelum pengujian dipulihkan. Pemeriksaan terakhir Poco F6
mempertahankan hash database operasional dan mencocokkan 76 berkas SkyBee.
Putaran lima kasus mencocokkan 1.630 sidik jari berkas fixture Poco F6,
630 Realme C11, dan 1.489 DV8910. Paket operasional dan SkyBee absen pada
kedua perangkat ARM32 sebelum dan sesudah putaran tersebut.

Artefak lokal dari putaran pratinjau awal lanjutan C1:

| Artefak | Lokasi dan SHA-256 |
| --- | --- |
| APK debug ARM64, kode build 26 | `build/m58-followup/skybee-c1-resumed-v58-preview.apk` · `aac5e1d08537ffdaa0095f48ae465f3aae07329f570c13efa89ef30a6c6588586` |
| Web | `build/m58-followup/skybee-web-c1-resumed-v58-preview.zip` · `83851b1f3fe07b4c9e89aa6cf3deca3046d2b6cf9cdccf5eea183adec1e2920d` |

Artefak Web +26 yang memuat filter Per Kelompok:
`build/m58-followup/skybee-web-c1-filtered-v58-preview.zip`.
SHA-256 `23ebba4956a49a774da8639b08f56935f361df102876dfb08bb743df97cef4f3`.
Chrome memeriksa kembali fixture pada origin loopback yang sama. Origin
lokal standar terverifikasi masih +23.

APK pratinjau +26 dengan filter Per Kelompok tersedia di
`build/m58-followup/skybee-c1-filtered-v58-preview.apk`.
SHA-256 `a5bf6535df8ecbd9f00d1cf4230b1f1b1bc7a053c8dcd3585dfdcabaf57572ac`.
Nama paket, sertifikat debug, dan alignment 16 KiB terverifikasi.

APK pratinjau lulus verifikasi paket, tanda tangan, dan alignment 16 KiB.
Upgrade in-place `.skybee` dan promosi Web ke origin standar belum dijalankan.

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

Pemulihan arsip portable mode peran terpisah lulus pada fixture Poco F6.
APK fixture asal, 1.638 berkas fixture, 76 berkas SkyBee, dan sidik jari
database operasional cocok sesudah pengujian. Regresi suite penuh dan
penerimaan C4 masih terbuka. C2 dilanjutkan pada worktree terpisah.
