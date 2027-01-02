# Skema dan migration — M1–M4 + Localization/Money

## V96 · Penanganan kedaluwarsa

V96 menambah `m5_store.expiry_reminders_enabled` dengan bawaan mengikuti
pengiriman notifikasi yang telah dipilih. `expiry_warning_days` tetap
menjadi sumber rentang dan migrasi mempertahankan nilai yang ada.
`store_feature_policy.expiry_visible` serta fakta SKU/batch tidak ditulis
ulang. `expiry_removals` mencatat ID, kunci idempotensi, hash payload, peran
dan waktu. `inventory_operations.expiry_removal_id` mengaitkan penyesuaian
setiap batch dengan header tersebut. Saldo, nilai, bukti pengurangan dan
posting laporan tetap bersumber pada `stock_history` dan
`finance_stock_causes`. Indeks parsial mengurutkan batch bertanggal dengan
sisa positif, tanggal referensi, histori waste dan operasi berkelompok.
Pembuatan baru dan peningkatan dari V95 memakai migrasi yang sama.

## Penyempurnaan penutup M5.17.3 · V92

Migrasi membangun ulang `finance_payroll_legacy_reviews` dan
`finance_payroll_legacy_review_reversals` dengan rowid, ID, FK, alasan,
audit dan waktu dari V91. `previous_review_id` menunjuk tautan yang sudah
dilepas. Satu akar per pengeluaran dan satu penerus per tautan menjaga
rantai historis. Trigger melarang perubahan atau penghapusan fakta,
tautan aktif ganda, tautan ke sumber yang sudah dibalik serta reversal
pengeluaran selama tautan aktif. Salinan tabel sementara berada di basis
data yang sama selama transaksi migrasi. Tidak ada jurnal yang diposting.
[Matriks penyempurnaan](M5173_FINAL_REFINEMENT.md).

## M5.17.3 · V91

Migrasi menambah opsi integrasi dan analitik pada `store_feature_policy`
dengan default OFF untuk instalasi lama. `finance_payroll_cutover` mencatat
batas dan sumber yang terlihat saat Pemilik mengonfirmasi pembukaan.
`finance_payroll_open_positions` menyimpan rincian saldo awal per slip/revisi
atau pencairan kasbon. Migrasi tidak menambah posting maupun mengubah
jurnal, saldo dana, atau penetapan Investor lama.

`finance_payroll_posts` dan `finance_payroll_legs` menambah jenis sumber ke
`finance_journal_entries` dan `finance_journal_lines`. Identitas posting
bersifat unik per kejadian atau revisi. Kaki dan posting disimpan dalam
transaksi sumber yang sama. Konfirmasi pembayaran kolektif menyimpan kunci
tetap per slip. Rekonsiliasi pengeluaran manual lama menyimpan tautan,
alasan, dan audit tanpa mengubah saldo.
[Kontrak kejadian dan pemeriksaan](M5173_ACCEPTANCE.md).

## Penyempurnaan penutup M5.17.2 · V90

`payroll_components.effective_day` dapat kosong untuk revisi legacy.
`payroll_slips.snapshot_contract` membedakan snapshot V89 (1) dan snapshot
baru (2). V90 melacak batas revisi yang diamati untuk replay historis.
`payroll_allocation_corrections` menyimpan nilai sebelum dan sesudah serta
menautkan alokasi asal, revisi slip dan audit Pemilik. Semua koreksi
ditambahkan sebagai baris baru dalam transaksi yang sama dengan revisi slip.
[Kontrak dan bukti](M5172_FINAL_REFINEMENT.md).

## M5.17.2 · V89

`payroll_schema.dart` menambah `store_feature_policy.payroll_enabled`
dengan default 0 dan dependensi Manajemen Karyawan. `payroll_rates`,
`payroll_components`, `payroll_periods`, `payroll_slips`,
`payroll_advances`, `payroll_events`, dan tabel klaim sumber menyimpan
fakta append-only. Slip menyimpan snapshot sumber dan revisi, total
integer, cakupan kerja, zona, serta kunci operasi unik. Event tersusun
dengan urutan lokal per slip dan referensi eksplisit ke event yang dibalik.
Migrasi tidak mengisi nominal karyawan lama. Mata uang toko terkunci
setelah fakta payroll yang memakai mata uang mulai dicatat.
[Kontrak dan bukti](M5172_ACCEPTANCE.md).

## M5.16.4 · V84

Kandidat `0.5.16+79` mempertahankan skema V84 dan riwayat migrasi.
Snapshot CSV sementara mengikuti skema sumber dan dibaca melalui koneksi
SQLCipher read-only. Profil label dan snapshot antrean tetap memakai JSON
format 1. `printableWidthMm` bersifat opsional untuk media bercelah. Profil
lama tanpa nilai tersebut memakai lebar label sebagai lebar raster. Gap
terkonfirmasi menerima TSPL atau raster ESC/POS dengan akhir label `GS FF`.
Uji instalasi dan restore tercatat pada
[penerimaan M5.16.4](M5164_ACCEPTANCE.md).

## M5.16.3 · Organisasi DDL V84

`warehouse_browse_schema.dart` memuat penambahan ukuran ons (V25) dan
indeks browsing gudang (V26). `lan_warehouse_schema.dart` memuat tabel
perangkat dan operasi Gudang LAN (V55). `Schema.migrate` memanggil
definisi dalam urutan versi semula. Kontrak SQL, tipe, pemeriksaan,
referensi, kunci dan indeks sesuai definisi historis, sehingga skema
tetap V84. Indeks preview impor hidup di memori route. Pembacaan loyalitas
memakai indeks penjualan per pelanggan yang tersedia.

[Pemeriksaan instalasi, migrasi dan restore](M5163_ACCEPTANCE.md).

Penyempurnaan impor memakai `audit_log` yang sama. Bukti kelompok menyimpan
jumlah baris dari transaksi atomik agar halaman dapat ditinjau lagi.
Kandidat `0.5.16+78` tetap memakai V84.

## Skema 84 · Penyempurnaan akhir integritas bisnis dan keuangan

- `finance_tax_legacy_boundary` membedakan setoran V83 dan setoran baru.
  `finance_tax_batches` menyimpan satu pergerakan dana. Anak
  `finance_tax_batch_allocations` menaut ke komponen pajak kanonis.
  `finance_tax_effects` menyatukan efek per komponen untuk pengujian riwayat
  pembayaran. Jurnal kolektif hanya memproyeksikan sepasang kaki dari induk.
- `finance_stock_cause_evidence` menyimpan jumlah, biaya yang bersangkutan,
  revisi sebab, operasi bukti dan pembalikan. Tampilan revisi mengurangi
  bagian terkoreksi dari klasifikasi sumber secara proporsional.
- `finance_period_confirmations` menautkan snapshot baru ke audit Pemilik
  dan menyimpan basis, nominal, cakupan, serta rekonsiliasi dana. Migrasi
  menyegel daftar snapshot V83. Snapshot lama dipertahankan dengan kontrak
  validasi lama karena konfirmasi tambahan belum ada ketika diposting.

## Skema 83 · Kandidat integritas bisnis dan keuangan

- `finance_receipt_funding` menautkan bukti dana atau modal ke penerimaan
  dan membatasi alokasi pada nilai persediaan yang diketahui. Tautan beban
  sebelumnya mengurangi beban pada jurnal dengan kaki `inventoryFunding`.
  Pembalikan dan batas dependensi menjaga histori pembayaran dan tagihan.
- `finance_stock_causes` menyimpan penyebab, urutan, jumlah dan nilai mikro
  penyebab opname. Nilai tidak diketahui disimpan sebagai `NULL`. Sisa
  pembulatan tetap mengikuti biaya yang dilepas oleh operasi asli.
- `finance_stock_cause_reviews` menambah revisi penyebab per operasi yang
  sudah diposting. Setiap revisi memerlukan jejak audit Pemilik. Laporan
  terkini mengambil revisi terbaru dan nilai operasi asal, sedangkan
  snapshot yang telah ditutup membaca ringkasan yang dibekukan.
- `finance_tax_settlements` mengalokasikan pembayaran aktual ke pasangan
  penjualan dan komponen pajak. Jurnal mendebit akun `tax` dan mengkredit
  akun dana. Peristiwa laci bertaut dikecualikan dari posting laci generik.
- `finance_period_closes` menyimpan batas periode, zona, pelaku dan data
  ringkasan tetap. Nominal agregat diserialkan sebagai teks desimal. Trigger
  menolak penutupan tumpang tindih dan perubahan fakta.
- `finance_investor_period_boundary` mencatat batas urutan historis V82.
  Validasi V83 menilai kesepakatan untuk seluruh periode berdasarkan versi
  yang telah tercatat saat keputusan dibuat.

Migrasi menambah struktur dan memperluas proyeksi jurnal. Fakta V82
dipertahankan. Penerimaan dan bukti uji tercatat pada
[M5.16.1](M5161_ACCEPTANCE.md).

## Skema 72 · Profil dan fakta pajak

V71→V72 menambah flag independen pada kebijakan toko, revisi pajak opsional
pada penjualan, dan bukti tinjauan pada draf. Revisi penjualan NULL
menandai sejarah sebelum fitur, 0 menandai nonaktif dan angka positif
menautkan profil. `tax_profiles` dan `tax_assignments` menyimpan revisi
konfigurasi Pemilik. `sale_taxes` memakai kunci penjualan dan komponen,
menautkan baris barang bila berlaku. `return_taxes` merujuk komponen asal
dan dokumen retur. Pembatalan memakai relasi reversal penjualan yang sudah
ada. Kolom harga, item, pembayaran, HPP dan saldo lama dipertahankan.
Snapshot +60 menyimpan `modeOrigin` opsional ketika asal mode berbeda
dari `origin` (asal aturan). Snapshot +59 tanpa field tersebut divalidasi
dengan aturan, mode dan nominal asli yang tersimpan. Revisi dan
jendela UTC lama tidak ditulis ulang. Skema tetap 72.
[Kontrak nominal](M514_ACCEPTANCE.md).

## Skema 71 · Metode pengembalian aktual dan biaya penyedia

Migrasi V70→V71 menambah dua tabel dengan fakta append-only. Tabel
`refund_instruments` menyimpan satu snapshot ID, jenis, nama, dan revisi
per `sale_return_refunds`, atau snapshot kosong untuk payout eksternal
tanpa metode spesifik. `payment_refund_sources` tetap menautkan kejadian
asal berdasarkan ID pembayaran dan ordinal. Deklarasi V70 tetap dibaca
dari snapshot asal bila pernah dipilih. Migrasi mempertahankan baris lama.

`refund_fee_observations` menyimpan revisi per pengembalian, nominal minor
nullable (belum diketahui), alasan, ID audit Pemilik dan kunci operasi.
Pembacaan memakai revisi terbaru, termasuk nol terkonfirmasi. Restore
memvalidasi kecocokan snapshot historis, alokasi sumber, kapasitas payout
historis dan rangkaian audit. [Kontrak koreksi](M513_ACCEPTANCE.md#koreksi-pascapenutupan-m513).

## Skema 70 · Pembayaran dan biaya layanan

`payment_methods` menyimpan identitas metode, status, revisi dan aturan
estimasi. `payment_capabilities` menyimpan override kapabilitas per toko.
Gambar metode QRIS custom berada di `payment_qris_assets`, sedangkan gambar
QRIS bawaan memakai `store_qris_asset`. `payment_settings_history`
terhubung ke audit Pemilik melalui ID audit yang sama.

`payment_events` berelasi dengan `payments` lewat `payment_id` dan ordinal
kejadian. `administration_rules` berisi revisi kebijakan,
`administration_charges` memuat snapshot penjualan, dan
`administration_returns` mencatat bagian biaya yang dikembalikan.
`payment_refund_sources` merujuk penerimaan asal bila dipilih. Kolom
`cart_drafts.payment_events_json` menyimpan pilihan dan nominal yang perlu
dikonfirmasi kembali saat draft dibuka. Migrasi tidak mengubah nominal
pembayaran dan struk lama. [Kontrak M5.13](M513_ACCEPTANCE.md).


## Skema 69 · Loyalitas pelanggan

Migrasi V68→V69 menambah versi aturan, fakta penjualan loyalitas, jurnal
dan lot poin, saldo turunan, progres pelunasan/retur dan histori tier.
Poin dan tier mulai nonaktif. Pelanggan lama bermode kategori manual.
Draf lama mulai dengan pilihan harga Otomatis dan nol poin diminta.
Kolom alokasi pada snapshot menetapkan potongan minor, posisi poin yang
dikonsumsi dan rentang poin dari retur berikutnya. Ledger dan versi aturan
bersifat append-only. Cadangan memvalidasi saldo, lot, fakta penjualan
dan alokasi retur sebelum promosi workspace.

## Skema 68 · Multisatuan SKU

`products.base_unit_label` tetap menyimpan label dasar dan `products`
menyimpan saldo serta nilai persediaan. `product_units` menyimpan ID milik
SKU, label, alias, faktor langsung, harga khusus nullable, barcode teks,
status, penggunaan dan revisi. Barcode satuan unik, termasuk untuk unit
nonaktif. Trigger turut memeriksa benturan terhadap SKU dan barcode dasar.

Migrasi V67→V68 menyalin kemasan lama dengan ID stabil dari SKU, tanpa
harga khusus atau barcode baru. Slot lama memiliki penanda `legacy=1` dan
dipakai untuk pembelian. Penulis lama masih mengubah `products.pack_label`
dan `pack_size`. Trigger meneruskan perubahan slot itu ke `product_units`;
penulis unit tambahan menulis baris `legacy=0` saja. Pasangan lama yang
invalid menggagalkan migrasi sebelum perubahan dapat digunakan.
Kasir lama menyimpan jumlah dasar, termasuk saat kasir menghitung isi kemasan
secara manual. Jumlah dan harga transaksi lama dipertahankan.

Draft dan penerimaan menyimpan identitas/revisi pilihan satuan bersama label
dan faktor yang sudah ada. `stocktake_observations.unit_counts_json`
menyimpan rincian komponen, sedangkan pengaruh stok memakai total dasar.
`cart_draft_items.unit_selections_json` menyimpan pilihan satuan di bawah satu
baris SKU. `sale_transaction_items.adaptive_price_json` memuat pilihan,
jumlah, faktor, nominal teralokasi dan penyelesaian sesuai snapshot penjualan.
Baris lama memakai nilai `NULL` atau snapshot lama sesuai versi asal.
Ekspor laporan menampilkan `base_unit` dari snapshot item penjualan dan
`stock_base_quantity` untuk saldo dasar barang dengan pelacakan aktif. Kolom
`stock_pcs` lama tetap tersedia untuk konsumen laporan yang sudah ada.

## Skema 67 · Penjadwalan cadangan otomatis

Migrasi V66→V67 menambah kolom di baris tunggal `backup_schedule`.
`daily_minute` menyimpan menit sejak tengah malam zona toko (bawaan
1260), dan `snooze_hours` menyimpan batas 1–3 jam (bawaan 3).
`occurrence_scope` mengikat target ke generasi consent, zona dan pengaturan.
`occurrence_deadline`, `snoozed_until`, `run_requested` dan `retry_at`
menyimpan keputusan bersama. `anchor_wall`, `anchor_elapsed` dan
`anchor_boot` menjaga batas ketika jam perangkat mundur. Waktu absolut
menggunakan milidetik sejak epoch UTC. Riwayat dan format arsip tetap
kompatibel. Restore mengembalikan konfigurasi jadwal ke bawaan dan
membersihkan status serta consent lama.

## Skema 66 · Harga adaptif

Migrasi V65→V66 menambah `adaptive_pricing_flags` bernilai awal nol,
`customers.pricing_category_id`, `cart_drafts.adaptive_quote_json` dan
`sale_transaction_items.adaptive_price_json`. Data harga lama berada
pada kolom grosir produk dan `quantity_promotions` sebagaimana semula.
Fallback grosir adaptif menafsirkan harga lama dengan minimum satu unit.
Promo lama menjadi kandidat persentase di mode adaptif. Baris penjualan
lama tetap memakai snapshot historis yang tersedia.

Master kategori, pengecualian dan tier bertingkat memakai
`pricing_categories`, `pricing_category_rules` dan
`pricing_wholesale_tiers`. `pricing_promotions` menunjukkan versi aktif
di `pricing_promotion_versions`. Definisi versi disimpan append-only.
`pricing_promotion_scopes` mengindeks SKU, grup, kategori dan cakupan umum
untuk versi terkini. Snapshot penjualan menyimpan baseline dan penerapan,
jumlah unit, nominal setelah pembulatan tunai, kategori, mata uang dan
waktu. HPP tetap memakai kolom snapshot yang berlaku. Retur memakai
snapshot adaptif jika tersedia dan aturan historis untuk baris sebelumnya.

Salinan penuh SQLite memuat struktur baru. Validator memeriksa definisi
versi dan rekonsiliasi jumlah, nominal serta retur. File katalog M5.9 tetap
membawa harga eceran dan grosir lama. Tingkatan tambahan, kategori harga
dan kampanye ikut cadangan penuh. Snapshot menyimpan nominal sebelum dan
sesudah pembulatan tiap alokasi. Penanda kelengkapan HPP membedakan nol
terkonfirmasi dan biaya belum diketahui. Tahap rekonsiliasi mempertahankan
skema 66 dan format arsip. SQLCipher menyalin dan mem-fingerprint sumber
dalam satu lease untuk jalur verifikasi di luar lease. Salinan privat
kemudian diverifikasi dan keluaran arsip diautentikasi sebelum berhasil.

## M5.9 · Katalog dan struk digital pada skema 65

M5.9 menggunakan tabel produk, master, member, stok pembukaan dan snapshot
struk yang ada. Transfer tidak memerlukan migrasi. Pemetaan kolom berada di
preferensi privat Android atau penyimpanan browser per origin. Berkas sumber
dan pratinjau diproses dalam memori aplikasi. Tiap kelompok pencatatan
maksimal dua baris memakai commit domain yang biasa. Entri audit kelompok
tersimpan dalam transaksi yang sama, dan pembaca masih mengenali bukti
halaman atomik yang ditulis kandidat terdahulu.

## Skema 65 · Referensi harga beli barang terlacak

Migrasi V64→V65 membuat `product_purchase_references` dengan satu baris
opsional per `product_id` yang merujuk `products`. `cost_micros` menyimpan
harga per satu unit input pada presisi HPP dan mata uang barang. Pasangan
`pack_size` dan `pack_label` menyimpan basis kemasan saat harga dimasukkan.
Basis unit memakai NULL pada kedua kolom. Baris absen berarti referensi
belum disimpan, sedangkan nilai nol adalah harga gratis yang dikonfirmasi.
Hapus permanen yang sah untuk barang arsip juga menghapus metadata miliknya.

Migrasi tidak mengisi harga lama dan tidak menulis ulang tabel bisnis.
Snapshot checkout, saldo persediaan, dan `products.reference_cost_micros`
untuk barang tanpa pelacakan mempunyai sumber masing-masing. Validator
impor memeriksa tipe, basis kemasan, dan relasi produk. Salinan skema lama
memakai jalur migrasi baku untuk membuat tabel referensi kosong.

## Skema 64 · Visibilitas isi struk per toko

Migrasi V63→V64 menambah `store_settings.receipt_content_flags`.
Nilai awal 15 mengaktifkan alamat, kode pos, nomor telepon toko dan
catatan kaki. Keempat bit mengikuti urutan tersebut, dari bit terendah.
Kolom menerima bilangan bulat 0–15. Menyembunyikan alamat tidak
mengubah bit kode pos. Kolom identitas, metadata alamat, profil printer,
kebijakan wajib struk dan snapshot historis tidak ditulis ulang.
Lihat [checkpoint M5.7.2](M572.md).

## Skema 63 · Alamat toko terstruktur

Migrasi V62→V63 menambah `store_settings.address_structure` sebagai TEXT
nullable berisi detail, kode pos, serta ID dan nama pilihan wilayah saat
disimpan. `store_settings.address` tetap memuat alamat siap tampil untuk
struk dan konsumen lama. Toko lama mendapat NULL pada metadata alamat dan
teks lama tetap utuh. Snapshot SQLCipher dan Web membawa data alamat toko
melalui jalur yang sudah ada. Data referensi Indonesia berada di aset
SQLite terpisah dan tidak ikut snapshot. [Checkpoint B](M572.md#checkpoint-b--wilayah-dan-kode-pos-lokal).

## Skema 62 · Preferensi checkout dan draf member

Migrasi aditif V61→V62 menambah `store_feature_policy.checkout_flags`
dengan nilai awal 15. Empat bit pertama mengatur visibilitas QRIS, Kasbon
semua, Hubungkan member, dan Pencatatan kas. Bit kelima menandai member
wajib dan mensyaratkan bit visibilitas member. Revisi profil dan bit UI
sebelumnya dipertahankan. `cart_drafts.member_prepared` bernilai awal 0
agar teks dari draf lama tidak dianggap draf member yang telah divalidasi.
Saldo kasbon tetap berasal dari ledger pembayaran, alokasi, retur, dan
pembatalan yang sudah ada. Arsip lama menggunakan jalur migrasi yang sama.
Sesi 2A memakai skema yang sama. Penulisan preferensi checkout
mempertahankan status migrasi dan asal preset. Visibilitas audit memakai
konfigurasi serta sesi terbuka yang sudah tersimpan.
Sesi 2B mempertahankan skema 62. Preferensi suara dan getaran disimpan
di perangkat. Nama ekspor diturunkan dari metadata snapshot yang sudah ada.

## Skema 61 · Revisi keanggotaan pencarian mendalam

Migrasi aditif membuat satu baris deep_membership_epoch dan trigger untuk
perubahan keanggotaan katalog. Kueri adaptif memeriksa revisi tersebut
sebelum dan sesudah setiap tahap. Mutasi stok yang tidak mengubah
keanggotaan mempertahankan revisi ini. Katalog, HPP, stok, transaksi dan
identitas yang ada dipertahankan.

Poco SQLCipher mencocokkan isi 131 tabel asal sesudah migrasi langsung V60.
Restore terenkripsi V57, V60 dan V61 ke V61 lulus pada fixture terisolasi.
Migrasi Owner Poco V60→V61 mempertahankan fakta dan kolom lama pada
131 tabel, dengan FK valid dan `quick_check=ok`.
Edge lulus migrasi penyimpanan V60, checkout, serta ekspor dan pemulihan
terenkripsi. [Bukti dan cakupan](M58_C4_HIGH_HANDOFF.md).

## Skema 60 · Alias kelompok dan epoch pencarian

Migrasi aditif membuat tabel product_group_aliases dengan identitas alias
canonical unik dan foreign key kelompok. Alias produk lama tetap memakai
tabelnya sendiri. Trigger menaikkan epoch katalog ketika metadata atau
alias kelompok berubah. Migrasi ini tidak mengubah baris SKU, transaksi,
stok, ataupun harga pokok.


## Skema 59 · Profil kebutuhan dan identitas

Migrasi aditif menambah status, asal, versi preset, bit fitur, opsi UI dan
kebijakan identitas pada `store_feature_policy`. Baris yang sama memakai
revisi untuk perubahan atomik. Opsi UI lama diimpor satu kali, dengan `NULL`
sebagai penanda impor belum selesai. Mode lama memakai kebijakan member dan
PIN yang sudah berlaku. `onboarding_progress.adaptive_setup` membedakan
draft baru dan draft wizard lama.

`customers.identity_optional_phone` menandai member yang dibuat dengan
telepon opsional. Nomor canonical, bila ada, tetap unik. Indeks nama
mendukung pemeriksaan nama di dalam transaksi tanpa mengubah ID pelanggan
atau menyatukan nama lama. Pemulihan arsip memakai database staging sebelum
promosi dan memeriksa hasil buka ulang.


## V58 · Kelompok produk dan pilihan varian

Kandidat menambah `product_groups` dan `product_group_variants`.
Empat kolom opsional mengaitkan produk ke kelompok, pilihan, dan pembeda.
Semua SKU lama tetap mandiri saat migrasi. Indeks kombinasi
membedakan dimensi massa/volume, menyamakan unit yang setara dalam dimensi
yang sama, dan mencakup produk arsip. Trigger menolak pilihan varian lintas
kelompok. Tiga flag pada `store_feature_policy` mengendalikan pembuatan;
pembuatan kelompok aktif setelah Pemilik mengaktifkan pengaturannya.

Versi implementasi aktif **13 (M5.1-A/B/D/F/G)**; paragraf versi7/6 di bawah adalah
histori. V8 M5 menambah SQLCipher/bootstrap dan tabel peripheral/backup sesuai
source schema.dart. V9 aditif, tanpa rewrite nominal/stok/HPP: products mendapat
size_milli INTEGER nullable (1..999999999999, skala1000), size_unit nullable
(g/kg/ml/l) dengan CHECK pasangan, shelf_location nullable maks80, product_note
nullable maks1000; sale_transaction_items memperoleh empat kolom dengan suffix
_snapshot. Legacy tetap null, tidak dibackfill dari master. Barcode tetap TEXT.
Migration dan CHECK menolak pasangan parsial; checkout snapshot atomik.

## V12 — Tender tunai dan konfigurasi uang cepat

`cart_drafts`: cash_input (0/1), tender_minor nullable/nonnegatif, tender_raw
canonical maksimal24karakter, tender_input_mode numpad/quick. Raw dan minor
divalidasi terhadap currency saat save dan import backup; input kosong berbeda
dari tindakan hutang nol. Legacy tetap memakai kontrak sebelumnya.

`checkout_tenders`: PK/FK sale_transaction_id RESTRICT; received_minor,
applied_minor, change_minor, debt_minor integer nonnegatif, hubungan aritmetika
CHECK dan trigger pencocokan header. Fakta immutable UPDATE/DELETE ditolak.
Tidak backfill tender/kembalian pada transaksi lama. Payment/allocation memakai
applied, bukan uang diserahkan. Snapshot struk baru menyimpan tender/change.

`cash_quick_amounts`: konfigurasi per currency, maksimal8nilai positif unik
integer minor dalam JSON. Reset menghapus konfigurasi sehingga kembali default;
tidak mengubah mata uang/fakta transaksi. Service menormalisasi input konfigurasi,
import backup menolak JSON/type/value yang tidak sah.

## V13 — Pemeliharaan ruang lokal

`space_maintenance` singleton: candidate_backup/at, last_attempt/success,
status/reason, before_bytes/after_bytes/page_count/free_pages. Kandidat hanya
sesudah arsip tervalidasi dan terindeks. Restore mengosongkan seluruh state ini;
bukan izin/job portabel. Tidak ada penghapusan produk/ledger/arsip/transaksi.
VACUUM memakai codec/key lama, lease nonblocking, checkpoint WAL dan pemeriksaan
ukuran fisik/integritas/rekonsiliasi. Lihat
[implementasi D/E/G](M51_CASH_REPORT_EXPORT_MAINTENANCE.md).


Versi aktif **7** (M4). V7 additive menambah `sale_transaction_reversals.payload_hash` dan `goods_returned` nullable (legacy attestation unknown), tabel immutable `checkout_payment_links`/`receivable_payment_links`, index period pembayaran/pembatalan dan guard provenance/reversal header/allocation. Backfill checkout hanya dengan exact checkout key, timestamp/currency/customer serta single allocation yang cocok; pelunasan hanya dari audit lama yang membuktikannya. Receipt lain tetap unknown. Tidak mengubah nominal/HPP/stok/snapshot lama. Runtime services menulis provenance setelah allocations dalam dbTxn yang sama. Pembalikan append-only tidak menghapus completed draft atau transaksi asli. Detail/test/upgrade aktual: [M4-NOTES](M4-NOTES.md), [VALIDATION-M4](VALIDATION-M4.md). Paragraf versi6 dan checkpoint di bawah bersifat historis.

Angka penjualan/pembayaran disimpan positif dengan event kind/reversal reference yang menentukan tanda saat agregasi. Gross profit bertanda memakai BigInt dalam micro-minor; SQLite SUM overflow ditolak secara eksplisit. Konversi kalender laporan ke UTC half-open dilakukan service, timestamp tetap indexed tanpa fungsi pembungkus. Reconciliation membaca seluruh dataset dan tidak memperbaiki fakta diam-diam.

Versi aktif **6**. V6 additive grosir/kemasan/pricing_mode/receipt-input/typed price snapshots; lihat M31-NOTES dan VALIDATION-M31. Default lama NULL/retail tanpa rewrite stok/value/HPP. V5 additive menambah form draft, payload_hash sale/payment, cashier_state/recovery pointer, indexes customer/draft/FEFO/search, search terms/dirty triggers dan completed draft/item guards. Tidak menulis ulang nominal/harga/stok/HPP/FK V4. Fixture V4→V5 dan failure rollback diuji nyata; detail di M3-NOTES/VALIDATION-M3. V4 ui_language/currency metadata/reason_key dan IDR0 tanpa x100 tetap. Nama storage *_rupiah tetap minor units sesuai metadata; *_micros10^6 per minor. V1–V4 dipertahankan. Catatan V3 di bawah adalah histori M2.

Sumber eksekusi: `lib/data/database/schema.dart`. Versi pada checkpoint M2 **3**. V1 membuat tabel/constraint/trigger/default settings; V2 menambah index; V3 additive menambah stock_revision, last_attempt_at, inventory_operations, referensi ledger dan index master/batch. V1/V2 tidak diubah. Fresh/upgrade memakai satu jalur. Fixture v1→current dan v2→v3 diuji nyata; tidak mengklaim migrasi database aplikasi eksternal.

## Identitas, angka, dan tanggal

- ID internal TEXT UUID v4, dihasilkan lapisan data, stabil dan bukan urutan waktu. Constraint SQL panjang 36, validasi UUID penuh di value type. SKU manual atau UUID-based otomatis, unique; konflik dijelaskan di service M2. Barcode TEXT nullable, nonempty bila terisi, unik termasuk arsip; empty input menjadi NULL.
- Nominal jual/bayar INTEGER rupiah. Inventory value, receipt cost dan snapshot HPP memakai INTEGER micro-rupiah, skala **1.000.000**. CHECK typeof integer/nonnegative mencegah REAL/angka negatif; delta ledger bertanda memakai INTEGER. BigInt intermediate pada API uang mendeteksi overflow signed 64-bit, bukan diam-diam menjadi double. Kapasitas nilai persediaan sekitar Rp9,22 triliun pada skala ini; operasi di luar rentang harus ditolak dengan pesan yang sesuai, bukan batas jumlah produk.
- Tidak ada average cost ganda. Nilai/quantity adalah sumber average; M2 mengimplementasikan weighted value, proportional half-up removal dan residu penuh pada pengurangan terakhir (lihat M2-NOTES). Stok nol mengharuskan nilai nol. Biaya sale/detail mempunyai kolom snapshot; checkout M3 belum ada.
- created_at/updated_at INTEGER UTC epoch ms. Zona IANA default Asia/Jakarta; M2 menghitung expiry/hari dan display history memakai timezone toko. Konversi periode laporan M4. expiry_date ISO yyyy-MM-dd nullable; SQL memeriksa bentuk dan service memakai CalendarDate valid. FEFO primitive M2 mengabaikan expired mulai tanggalnya, undated terakhir. Idle session menggunakan monotonic time di memori, tidak dipulihkan saat restart.

## Relasi dan sumber kebenaran

| Tabel | Tanggung jawab/relasi |
| --- | --- |
| categories, suppliers, customers | Master terpisah, is_deleted; nama pelanggan tidak unique; HP/contact teks |
| products, product_aliases | category_id nullable, stock_quantity/value/revision/default min_stock 5; alias terpisah |
| stock_receipts, stock_receipt_items | Supplier nullable pada penerimaan, operation_key unique, biaya aktual/snapshot |
| stock_batches | Product + receipt item nullable untuk initial/adjustment; qty received/remaining dan tanggal nullable |
| cart_drafts, cart_draft_items | Active/completed/abandoned; qty/accepted price/revision; satu baris per product |
| sale_transactions | checkout_key dan draft_id unique; customer nullable, total/HPP/name/phone snapshot |
| sale_transaction_items | FK **sale_transaction_id**, product dan snapshot nama/SKU/barcode/harga/qty/HPP |
| sale_batch_allocations | Detail penjualan ↔ batch + quantity |
| payments, payment_allocations | Receipt/reversal append-only, reversal reference unique; allocations ↔ sale_transactions |
| sale_transaction_reversals | Pembatalan penuh terpisah + alasan/waktu/idempotensi; fakta asli tidak diedit |
| stock_history | Delta jumlah/nilai bertanda, FK sumber product/batch/receipt/sale/reversal/history pembalik |
| price_history | Nilai harga sebelum/sesudah + waktu/alasan |
| inventory_operations (V3) | Key/payload hash/idempotensi, before quantity/value, stock_revision_after, receipt/ref reversal; append-only |
| store_settings | Singleton, konfigurasi toko, zona waktu; backup/notifikasi default mati |
| management_credentials | Singleton verifier/salt/KDF/recovery verifier/rate-limit; tidak ada PIN plaintext/default |
| installation_metadata, legal_acceptances | Identitas instalasi dan consent version/time; tanpa consent otomatis |
| audit_log | Mode/instalasi/action/reference/time, tidak mengklaim identitas orang |

Semua relasi memakai FK dengan RESTRICT untuk master/keuangan; hanya item draft boleh CASCADE ketika draft dihapus. Tabel fakta mempunyai trigger penolak UPDATE/DELETE. Reversal menambah record. M6 anonimisasi sah membutuhkan API terproteksi dengan scope snapshot jelas; jangan mematikan trigger dari widget. Tidak ada saldo piutang ganda: kelak dihitung dari sale/payment/reversal. Payments menyimpan nominal positif dan kind membedakan tanda. Audit tidak menyediakan payload bebas untuk PIN/token/data pribadi.

Circular FK sale/draft sengaja disiapkan untuk satu commit: draft aktif sudah ada, insert sale yang menunjuk draft, lalu tandai draft completed dengan sale ID. CHECK state menjaga referensi completed tidak NULL. Kesetaraan kedua arah, total header/detail, total alokasi pembayaran, kesesuaian product/batch, ledger/valuasi, otorisasi PIN, dan idempotensi operasional harus diperiksa service M2–M4 dalam dbTxn; constraint saja belum memenuhi checkout bisnis. Test M1 membuktikan hubungan/constraint dasar dan rollback SQL, bukan checkout yang sudah bekerja.

## Index

Katalog `(is_deleted, normalized_name BINARY, id BINARY)`; sale history waktu/id DESC dan customer-prefix. V3 menambah master catalog/batch/operasi/ledger indexes. V5 menambah cashier terms prefix dan customers name/id BINARY, draft recent, FEFO expression COALESCE(expiry_date,'9999-99-99')/received_at/id yang konsisten dengan cursor100-batch streaming. Checkout M3 kini memakai conditional stock_revision, allocation dan immutable ledger. SQLite memakai autoindex key unique. Plans M1 dan pagination M2 tercatat pada VALIDATION-M1/M2; profiling suggestion/receivables aggregates/large fixtures M4 pending.

## Menambah migration

1. Baca database produksi/STATUS dan kontrak yang terdampak; naikkan version.
2. Tambahkan langkah versi tersendiri pada loop migrate. Jangan mengubah V1/V2 yang sudah dipakai pengguna. Tidak menggunakan drop-recreate data produksi atau onDowngradeDelete.
3. sqflite membungkus onCreate/onUpgrade atomik. Gunakan executor callback yang sama; jangan membuka db lain/transaction bersarang.
4. Untuk perubahan constraint, lakukan copy terkontrol dengan kolom eksplisit, mempertahankan UUID/snapshot/relasi/index/trigger. Periksa foreign_key_check/integrity_check dan jumlah/nilai rekonsiliasi, plus rollback kegagalan migration.
5. Tambahkan fixture versi sebelumnya berisi data dan relasi, buka versi baru tanpa uninstall, verifikasi isi, lalu regresi SQLite FFI dan Android. Jangan hanya menguji database kosong.

Downgrade ditolak sebelum data diubah. Restore/integritas/checksum/backup WAL tidak tersedia di M1 dan harus diselesaikan di M5.


Migration fixtures lulus bukan bukti preservation package pada Flutter runner. INCIDENT-M31-ANDROID-TEST mengoreksi default-uninstall; native hanya melalui script package fixture dan --no-uninstall.


## M5.1 V10 — kebijakan sesi (19 Oktober 2026)

management_policy singleton(id1, session_policy legacy/1m/5m/15m/immediate).
Upgrade mempertahankan legacy (idle5menit, kunci background); fresh install
memilih immediate dengan idle5menit. Biometric proof/key hanya lokal Android
Keystore/no_backup, bukan kolom DB/izin portable. Restore membatalkan capability
RAM dan binding terikat active_installation. Backup staging menolak policy tidak
terbaca/tidak dikenal sekalipun CHECK dari arsip dihapus. Tidak mengubah fakta
keuangan V1–V9 atau KDF600k.

## M5.1 V11 — profil transport printer

Migration aditif `printer_profiles.transport TEXT NOT NULL DEFAULT 'bluetooth'`
dengan CHECK `bluetooth`/`usb`. Profil lama tetap Bluetooth, tanpa mengubah
kalibrasi atau pilihan tersimpan. Index `printer_profiles_transport_cursor`
memakai `(transport, device_id COLLATE BINARY)` sesuai filter, ORDER BY dan
cursor halaman50. `one_selected_printer` tetap satu pilihan lintas transport.
Device ID USB berawalan `usb:`; identitas attachment sementara tidak dianggap
identitas persisten perangkat. Tidak mengubah sale/HPP/stok/piutang atau job lama.
Migration10→11 diuji SQLCipher Realme; bukti dan batas perangkat di
[kontrak USB Android](M51_USB_ANDROID.md).
