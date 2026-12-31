# Kontrak backup/restore untuk M5

## Penambahan skema 94 · Foto produk

Dua mode arsip tetap berlaku. Opsi manual **Sertakan foto produk** berawal
Mati. Jadwal tetap membuat cadangan data bisnis. Manifest terautentikasi
menyatakan `productPhotos=excluded` atau `included`. Status included memerlukan
anggota `photos.bin` dan seluruh versi dari indeks SQLCipher. Status excluded
memulihkan barang dan fakta bisnis serta menghapus referensi eksternal dari
database staging. Pratinjau pemulihan menampilkan apakah foto disertakan.
V93 resmi dan versi yang lebih lama bermigrasi dengan indeks kosong. Restore
mempertahankan PIN dan mengosongkan pilihan akses per pemasangan. V93 foto
eksperimental atau skema campuran ditolak sebelum promosi.
[Kontrak lineage](M5132_SCHEMA_RECONCILIATION.md).

Master diproses di luar lease database. Checkout sesudah ekspor snapshot
tetap dapat commit pada toko aktif dan hasilnya masuk cadangan berikutnya.
Cadangan manual memeriksa kembali otorisasi sebelum publikasi arsip. Bila
sesi berakhir sebelum pemeriksaan tersebut, arsip parsial dibuang.
Saat akan mengganti toko aktif dengan
foto, layanan menghasilkan salinan pengaman yang mencakup foto. Snapshot
pengaman bisnis biasa tetap dibuat dalam lease promosi untuk menangkap commit
terakhir. Master tujuan diverifikasi dan dibuat persisten sebelum DB baru dapat
menjadi aktif. Pembersihan aset hanya berjalan saat memegang lease kerja
backup yang sama. [Format dan pemulihan](BACKUP_RESTORE.md).

## Penambahan skema 92

Pemeriksaan Finance pada Restore Aman memvalidasi rantai tautan dan
pelepasan pengeluaran historis, keunikan tautan aktif, urutan waktu,
status slip, nominal dan mata uang sumber. Pelepasan harus mendahului
tautan berikutnya. Arsip legacy mempertahankan tautan lama beserta
faktanya ketika naik dari V91 ke V92. Pengujian perubahan ini hanya
mencakup Backup Aman dan Restore Aman.
[Matriks penyempurnaan](M5173_FINAL_REFINEMENT.md).

## Penambahan skema 91

Restore Aman memeriksa arsip sebelum promosi, dengan kontrak sesuai versi
sumber. Untuk V91, validasi Keuangan merekonstruksi posisi awal dan
mencocokkan sumber payroll, klasifikasi, tanggal, kaki jurnal, event laci
dan identitas pembayaran kolektif. Kesalahan bisnis dapat menggagalkan
restore meskipun enkripsi arsip, `quick_check` dan foreign key valid.
Pembukaan dan restore arsip V90 tidak otomatis mengaktifkan integrasi
atau membukukan histori. Pemeriksaan tambahan payroll V90 menggunakan
keputusan administratif yang terbukti tersedia ketika sumber dihitung.
[Matriks bukti Backup Aman dan Restore Aman](M5173_ACCEPTANCE.md).

## Penambahan skema 90

Restore Aman memeriksa replay payroll sebelum promosi. Input komponen dan
lembur wajib memiliki representasi yang konsisten pada snapshot, baris
hitung dan klaim. Koreksi alokasi wajib memiliki asal, revisi, audit, dan
delta yang konsisten. Arsip V89 mempertahankan snapshot historis dan tidak
diberi tanggal komponen atau batas revisi yang belum pernah direkam.
[Matriks penyempurnaan](M5172_FINAL_REFINEMENT.md).

## Penambahan skema 81

Snapshot V81 menyertakan pilihan analitik pada kebijakan toko dan target
bulanan per identitas toko, mata uang, bulan, dan metrik. Arsip V80
menyimpan pilihan laporan yang ada. Migrasi V80→V81 membiarkan opsi
analitik mengikuti profil dan tabel target baru kosong. Restore V81
mempertahankan target yang disimpan tanpa membuat fakta keuangan baru.
[Matriks penerimaan V81](M5154_ACCEPTANCE.md).

## Penambahan skema 72

Arsip utuh membawa profil, penetapan, fakta transaksi dan retur pajak.
Restore bertahap memeriksa revisi, foreign key, nominal terhadap dokumen
induk, kalkulasi snapshot, serta batas dan selisih kumulatif retur. V71
bermigrasi tanpa klasifikasi retroaktif. Arsip +59 V72 tanpa asal mode
tambahan tetap memakai snapshot asli. Arsip +60 dapat membawa asal mode
yang terpisah. Kedua format Android, restore Web, amplop kode-a/kode-b,
SQLCipher serta transport dan otorisasi Drive tetap mengikuti kontrak asal. Lihat
[matriks penerimaan M5.14](M514_ACCEPTANCE.md).

## Penambahan skema 70

Snapshot skema 70 membawa master dan arsip metode, aturan/revisi dan audit
Pemilik, pilihan draft, gambar QRIS, kejadian pembayaran, biaya admin serta
tautan pengembalian. Validasi staging mencocokkan nominal dan snapshot
dengan dokumen sumber sebelum swap. Restore dari skema 69 mempertahankan
gambar bawaan serta riwayat asli, dan Biaya admin berawal nonaktif.
[Kontrak dan hasil M5.13](M513_ACCEPTANCE.md).



V71 membawa snapshot instrumen payout dan observasi biaya penyedia
secara terpisah dari sumber asal. Status revisi dan audit Pemilik ikut
divalidasi pada basis data staging. Arsip skema lama mempertahankan
deklarasi refund historis ketika dimigrasikan ke V71.

## M5.7.2-E.1a · Backup Sederhana portabel

A-05 direvisi untuk arsip Android baru. Backup Aman tetap menjadi bawaan.
Format V2 Aman (`2/A`) memerlukan Kode-A yang benar melalui frasa,
HEX64 yang didukung atau QR pemulihan. Format V2 Sederhana (`2/B`) membawa
bahan acak 256 bit per arsip. Pemulihan dapat berjalan luring tanpa
Kode-A pada instalasi lain. Pemilik harus menyetujui risiko dan membuat
arsip baru bila sebelumnya memilih Sederhana V1. Pemegang berkas Sederhana
V2 dapat membaca isinya maupun membuat ulang arsip.

Pengaturan menandai mode pembuatan aktif yang tersimpan dengan nama, ikon
dan penjelasan singkat. Pada Sederhana, bilah atas dan kartu mode memakai
rona merah lembut sesuai tema. Peringatan dan pengakuan risiko tetap
diperlukan saat memilih Sederhana. Pencadangan berikutnya mengikuti pilihan
tersimpan. Pemilihan arsip masuk berdiri terpisah dari indikator mode.
Saat memasuki menu dengan Sederhana aktif atau setelah peralihan berhasil
ke Sederhana, preferensi getaran mengizinkan satu pulsa pendek. Android 13
ke atas dengan kontrol amplitudo meminta pulsa 72 ms berintensitas rendah
sebagai getaran sentuh. Android lain memakai pulsa ringan bawaan. Web
meminta pulsa 24 ms bila browser mendukung. Pulsa mengikuti preferensi
perangkat dan aplikasi serta tidak terhubung ke pencadangan rutin.

Penanda luar menentukan alur input. Tink mengautentikasi seluruh header
sebagai AAD. Setelah AEAD berhasil, manifest terenkripsi harus berisi
Kode-B dan identitas amplop yang sesuai. Format, keanggotaan arsip, hash,
skema, SQLCipher, dan data bisnis diperiksa sebelum pratinjau. Penyiapan
memeriksa ulang workspace kosong. Pengaturan mempertahankan autentikasi
Pemilik baru-baru ini dan konfirmasi penggantian. Database tujuan dikunci
dengan kunci operasional tujuan. Cadangan pengaman dibuat dengan Kode-A
yang sesuai atau dengan format khusus `2/L` dan kunci Keystore lokal
terpisah. Bahan Sederhana V2 tidak ikut menentukan kunci pengaman.

Lokal, ekspor, Drive, penjadwalan dan retry menggunakan format arsip yang
dibuat. Arsip historis melewati jalur pembacaan semula dan dilindungi dari
pembersihan otomatis lokal dan Drive. Arsip tanpa header dan Aman V1
tetap meminta Kode-A. Sederhana V1 meminta kunci asal dan menampilkan pesan
jika kunci hilang. Workspace Web mempertahankan format dan frasa sandi
yang sudah didukung. Rincian byte dan model ancaman tercatat dalam
[kontrak teknis pemulihan](BACKUP_RESTORE.md).

Penerimaan E.2 membuktikan pemulihan melalui Android DocumentsUI pada
emulator 16 KiB untuk demo Aman V1 asli, Aman V2 dan Sederhana V2.
Pemulihan Pengaturan dengan Sederhana V2 pada toko aktif menghasilkan
salinan pengaman L2. Bukti picker perangkat fisik dan OAuth nyata
dilacak pada [checkpoint E.2](M572.md#checkpoint-e2--penerimaan-perangkat-dan-layanan-nyata).

Pada E.3, APK eksternal AOT +41 memverifikasi penolakan Kode-A salah,
restore A2 dan B2 pada instalasi bersih serta demo Aman V1 asli setelah
pengosongan data pada emulator terisolasi. Retry jadwal diuji melalui
`BackupScheduler`, termasuk keberhasilan pada identitas target yang sama
dan penjadwalan hari berikutnya. Jadwal dan retry dengan akun Drive nyata
tetap tercatat sebagai pengecualian penerimaan.

## M5.7.2-D.2 · Pintasan Kasir

Arsip membawa pilihan pintasan langsung yang tersimpan pada
`store_feature_policy.store_ui_flags` serta pilihan pembayaran yang
tersimpan pada `checkout_flags`. Pemulihan mempertahankan keduanya dan
tidak menerapkan ulang bawaan mode. D.2 menggunakan skema 64 beserta
format arsip yang sama. Registrasi printer tetap merupakan pengaturan
perangkat yang dibersihkan oleh pemulihan. Status koneksi hidup tidak
menjadi isi arsip.

## M5.7.2-D.1 · Preferensi isi struk

Arsip V64 membawa `store_settings.receipt_content_flags` dan hasil
komposisi yang sudah tersimpan di `print_receipts.snapshot_json`.
Migrasi staging dari V63 atau versi lebih lama memberi nilai awal 15.
Validasi native menolak nilai di luar kontrak bilangan bulat 0–15.
Pemulihan tetap memakai jalur SQLCipher dan workspace Web yang sudah
ada. Snapshot transaksi lama dipertahankan saat arsip dan cetak ulang
dengan preferensi baru.

## M5.7.2-C · Pemulihan toko dan lembar akses Pemilik

Pada penyiapan, **Lanjutkan Toko Lama** membuka sumber pemulihan yang
didukung platform. Kontrak identifikasi arsip, validasi, konfirmasi, dan
penggantian workspace kosong tetap mengikuti Paket A. Setelah aktivasi,
aplikasi membuka Kasir dan mengikuti konfigurasi keamanan hasil pemulihan.

Lembar **Kode Pemulihan PIN** berisi kode akses Pemilik, terpisah dari
Backup Aman dan tanpa QR backup. Lembar ini dibuat untuk ekspor sadar,
tanpa memasukkannya ke arsip toko, log, atau draf penyiapan. Email membuka
draf berisi metadata dan petunjuk. Pengguna memilih lampiran sendiri.

## M5.7.2-B · Alamat toko

Snapshot V63 mempertahankan alamat siap tampil serta metadata alamat
aktual. Validasi membaca struktur hanya bila kolom metadata terisi dan
mencocokkannya dengan alamat siap tampil. Arsip lama memperoleh metadata
NULL melalui migrasi staging yang sama. SQLite referensi wilayah dan
kode pos merupakan aset aplikasi terpisah. Snapshot dan Drive memuat data
toko sesuai kontrak yang ada.

## M5.7.2-A · Kontrak historis pemulihan sebelum penyiapan

Pilih dan identifikasi arsip terlebih dahulu. Marker A dan arsip portabel lama
memerlukan kode Backup Aman. Marker B memakai kunci Backup Sederhana dari
pemasangan asal. Tidak tersedia kunci berarti arsip tersebut tidak dapat
dipulihkan, termasuk setelah memasang aplikasi baru. Sumber lokal dan Drive
menggunakan pemeriksaan yang sama. Marker hanya menentukan prompt. AEAD,
integritas isi dan keuangan, pratinjau serta konfirmasi tetap wajib. Izin
prapenyiapan hanya berlaku bagi workspace kosong dan diperiksa kembali sebelum
promosi. Akses toko yang sudah berjalan tetap memerlukan autentikasi resmi.

Web menerima arsip .skybee-web yang didukung. Setelah memilih arsip, masukkan
frasa sandi Web. Pratinjau memakai salinan sementara yang divalidasi, lalu
konfirmasi mengaktifkan slot pemulihan di bawah otorisasi yang berlaku.
Lihat [checklist M5.7.2](M572.md).

## Kandidat 59–60 · Profil dan pencarian

Arsip berisi kebijakan profil, identitas member dan alias kelompok dalam
snapshot. Migrasi staging mempertahankan owner PIN dan fakta lama serta
memeriksa relasi sebelum aktivasi. Profil Web menggunakan slot terpisah.
Otorisasi Drive sebelum penyiapan hanya mengambil arsip yang dipilih.
Akses setelah pulih mengikuti keamanan yang tersimpan pada arsip.
[Hasil uji terisolasi](M58_INTEGRATED_ACCEPTANCE.md).

## Kandidat V58 · Metadata kelompok

Arsip kandidat membawa kelompok, pilihan varian, kait SKU, dan flag
pembuatan melalui snapshot database. Kontrak wadah native dan Web
dipertahankan. Validasi arsip memeriksa pilihan varian terhadap kelompok
SKU dan konsistensi pembeda. Migrasi arsip lama menambahkan metadata
kosong pada SKU yang ada. Jejak uji tercatat pada
[laporan M5.8.1](M581_VARIANTS.md).

Addendum M5.1 schema13,20 Oktober2026: arsip mempertahankan checkout_tenders,
raw/mode/minor draft serta cash_quick_amounts per currency, selain metadata A.
Import staging dimigrasikan dahulu lalu divalidasi type/currency/raw/minor,
relasi tender/header/payment dan rekonsiliasi. Legacy tanpa tender tetap null,
bukan dihitung dari master. Restore mengosongkan space_maintenance selain
consent/binding/profil peripheral lokal. SQLCipher native portable lintas key
Poco dan DV masing-masing1PASS pada suite terbaru; bukan klaim transfer fisik
antar kedua perangkat. Maintenance hanya kandidat setelah arsip tervalidasi,
tidak mengubah keberhasilan arsip bila maintenance skip/fail. Detail:
[D/E/G](M51_CASH_REPORT_EXPORT_MAINTENANCE.md).

Kontrak aktif M5.1-A schema9: seluruh metadata nullable produk dan snapshot
ukuran/rak/catatan sale items ikut snapshot SQLCipher/arsip portable. Arsip M5
schema8 dimigrasikan aditif pada staging; kolom historis tetap null. Validasi
menolak metadata tidak sah tanpa mengubah DB aktif. Kontrak portable/envelope/
safety M5 aktual: [BACKUP_RESTORE](BACKUP_RESTORE.md); bagian lama berikut adalah
histori, bukan penyangkalan implementasi M5 yang telah selesai.

**Keputusan M5 16 Oktober 2026 mengatasi asumsi driver/arsip awal di bawah.** Source0.5.0+7/schema8 memakai SQLCipher wajib, key instalasi acak terproteksi Keystore dan arsip portable terenkripsi Tink+SQLCipher dengan recovery kuat terpisah PIN. Implementasi aktual berada di [BACKUP_RESTORE.md](BACKUP_RESTORE.md) dan [DATABASE_ENCRYPTION_AND_MIGRATION.md](DATABASE_ENCRYPTION_AND_MIGRATION.md); bukti/limit pada M5_TEST_REPORT. Seluruh fakta schema1–7, grosir/dus, currency, reversals dan metadata dipertahankan. Snapshot WAL/restore safety memakai maintenance lease; consent/account/printer/jobs/legal acceptance tidak dipulihkan sebagai izin baru. Histori “M5 belum tersedia/sqflite tetap” di bawah menggambarkan tahap sebelum keputusan terbaru, bukan status kode sekarang. Lintas key native telah diuji pada sandbox DV; real Drive, paper, ARM64 dan lintas perangkat tetap perlu bukti tersendiri. Insiden data lama tetap missing/unrecovered; M5 tidak diklaim memulihkan data tersebut.

Kontrak terbaru mencakup **schema V7/M4**. Backup nantinya harus mempertahankan provenance `checkout_payment_links`/`receivable_payment_links`, attestation nullable/payload hash sale reversal, payment reversal/allocations, ledger pembalik dan audit. Jangan membuat ulang provenance unknown atau menghitung ulang snapshot harga/HPP dari master terkini. Restore harus menjalankan migration additive dan FK/integrity serta rekonsiliasi, termasuk signed reversals dan saldo reopened debt. Fingerprint ordinary V6→V7 dan copy tertutup test merupakan bukti migration, bukan implementasi archive/Drive/restore. Fitur M5 belum tersedia; kontrak V6 di bawah tetap berlaku.

Ini kontrak pemeliharaan sampai schema V6, bukan fitur backup/Drive yang sudah dijalankan. V5 menambah form draft/cashier recovery pointer, payload hash idempotency dan search derived index. Arsip harus membawa pointer/form/minor/currency/fakta secara konsisten; derived search index dapat dibangun ulang melalui antrean dirty tanpa mengubah fakta.

- Snapshot konsisten melalui DatabaseCoordinator.exclusive, schema version dan checksum wajib di manifest. Sertakan database/pengaturan/logo sesuai SPEC; UI bahasa, currency_code/currency_scale, seluruh metadata snapshot header, reason_key dan presisi biaya 10^6 per minor harus ikut dipulihkan.
- Validasi staging database dengan foreign_key_check, quick_check/integrity_check, skema, katalog kode/skala, kesamaan metadata antar header/relasi, unit minor/micros serta rekonsiliasi. Jangan mengambil mata uang dari pilihan perangkat tujuan atau melabeli ulang fakta lama.
- Arsip V1–V3 mempunyai integer rupiah dan micro-rupiah. Jalankan migration berurutan sampai versi aktif V6 pada database staging: V4 default IDR/0 tanpa x100, V5 form/pointer/guard/index additive. Pilihan bahasa lama tidak ada → perangkat id/en atau fallback en sampai pengguna memilih. V4+ memulihkan pilihan bahasa tersimpan.
- Tolak schema lebih baru/tidak kompatibel, metadata kode/skala invalid atau campuran, checksum/relasi rusak. Jangan mengganti database aktif sebelum seluruh pemeriksaan staging selesai; perubahan currency bukan konversi saat restore.
- Backup keselamatan lokal sebelum replacement; exclusive gate menguras operasi, rollback/recovery mengembalikan DB aktif bila gagal. Mode pengelolaan dikunci setelah restore. Draft ditangani sesuai konfirmasi SPEC. Consent per instalasi dan token Google tidak dianggap otomatis dipulihkan.
- Driver sqflite tetap sama dengan implementasi aktual; tidak ada SQLCipher yang dihapus. Jika kelak enkripsi ditambahkan, format/key lifecycle wajib kompatibel dan diuji sendiri. Tidak ada token/kunci/PIN plaintext di log atau manifest.

Archive serialization, restore/recovery, Drive/OAuth dan hardware pengujiannya masih pending M5. Migration V3→V4 kini diuji dengan fixture nyata; itu tidak merupakan bukti backup/restore bekerja.


## Tambahan wajib V6 / M3.1

Arsip seluruh database mencakup products.wholesale_price_minor/pack_label/pack_size/base_unit_label; cart_draft_items dan sale_transaction_items.pricing_mode; price_history.price_kind/before_price_minor/after_price_minor; stock_receipt_items.input_unit/input_quantity/pack_size_snapshot/pack_label_snapshot/base_unit_snapshot/input_unit_cost_micros/currency_code/currency_scale. total_cost_micros dan quantity dasar tetap otoritatif; jangan merekonstruksi total dari rounded unit_cost_micros atau konfigurasi produk terbaru.

Migrasikan V5→V6 pada staging tanpa mengubah fakta: grosir/config NULL, mode retail, receipt input origin NULL untuk data lama. Snapshot nullable history grosir harus tetap NULL (bukan harga0). Validasi unit integer, jumlah×isi, total dari input-unit cost, header/detail currency, FK dan ledger/valuasi dengan presisi/residu. Uji M3.1 melakukan DB fixture tertutup → copy → reopen → perbandingan seluruh kolom fakta baru/ lama, bukan fitur ekspor/restore operasional. Restore archives/WAL/manifest/logo/crash recovery tetap pending M5.


Insiden M3.1: default-uninstall runner menghapus/memasang ulang package operasional; DB lama tidak ditemukan dan pengguna tidak punya backup. Fixture copy/reopen bukan backup operasional dan tidak memulihkan data tersebut. Native harus package fixture terpisah/no-uninstall. Lihat INCIDENT-M31-ANDROID-TEST; preservation/restore nyata belum terpenuhi.
