# Arsitektur aplikasi — M1–M4 + Localization/Money

## M5.16.4 · Media label dan viewport form

`ProductLabelProfile` memisahkan ukuran media label bercelah dari lebar
raster opsional. `QrLabelLayout` memakai batas printhead yang sama untuk
pratinjau dan strip cetak. `PrinterDocument` memakai dimensi fisik pada
header TSPL. Untuk raster ESC/POS, `GS FF` menyerahkan registrasi berikutnya
kepada sensor printer, setelah baris yang mengandung isi selesai. Kedua
jalur membutuhkan konfirmasi dukungan media. Snapshot
antrean menyimpan profil dan hasil pengaturan sebelum transport berjalan.
Controller panel ukuran dan kemasan di Form Produk mempertahankan
keadaan saat viewport membangun ulang panel.

## M5.16.3 · Komposisi operasi dan presentasi

`InventoryService` merangkai `CatalogImportService`, `StocktakeService`,
`ReceiptDraftService` dan `SupplierReturnService`. Fasad menyediakan
kontrak pemanggil sebelumnya. `InventoryTransactions` memeriksa sesi dan
kapabilitas pada saat eksekusi serta sebelum commit. Port posting menerima
executor aktif. Post LAN memakai executor host dari transaksi asal.
Penghitungan dan pencatatan produk, stok, harga beli dan saldo pemasok
menggunakan implementasi kanonis. DDL historis V25, V26 dan V55 memiliki
modul domain sesuai urutan migrasi di `Schema`.

`DatabaseCoordinator` tetap menguasai FIFO, gate lintas proses dan
generasi database. Pengukuran fixture membedakan antrean proses, gate dan
durasi kerja. Status pembayaran beralih setelah akuisisi executor yang
sebenarnya. Kasir memiliki langganan terpisah untuk tahap rute, pencarian,
keranjang dan aksi pembayaran. Controller ukuran dan unit tetap dimiliki
Form Produk. Impor memelihara satu indeks source per layar; izin dan revisi
database divalidasi kembali pada setiap pratinjau dan commit.

Fasad impor meneruskan fase dan hitungan sesi halaman dari layanan. Hitungan
baru direkonsiliasi sesudah transaksi, dengan bukti kelompok untuk percobaan
ulang. Route menyaring pembaruan berdasarkan pratinjau, generasi database,
dan sesi Kelola. Status tunda dimiliki route dan menghormati preferensi
pengurangan animasi. Ekspor memisahkan pembentukan snapshot dari verifikasi
file tujuan Android.

[Pemetaan, pengukuran dan bukti](M5163_ACCEPTANCE.md).

## Penyempurnaan akhir M5.16.1

Dimensi rekonsiliasi beban berasal dari transaksi manual yang dirujuk
pendanaan. Saldo dan arus dana tetap memakai kaki jurnal ekonomi asli.
Setoran pajak kolektif memakai satu transaksi database untuk konfirmasi,
pengurangan kewajiban dan mutasi dana, dengan alokasi per sumber tertua.
Validasi staging merekonsiliasi induk dan anak serta memeriksa batas
efektif setiap sumber. Biaya penyedia memakai akun instrumen asal untuk
bukti yang belum diketahui, dan akun pencairan aktual untuk kaki jurnal
biaya yang sudah dicatat.

## M5.16.1 · Kandidat integritas bisnis dan keuangan

Penerimaan dan opname memakai transaksi `InventoryService` yang sama
untuk fakta stok, alokasi dan bukti audit. Izin Pemilik dan bukti autentikasi
diperiksa sebelum dan sesudah penulisan pendanaan. Pencatatan stok biasa
tetap memakai kemampuan Gudang. Tagihan serta pembayaran awal tetap memakai
layanan pemasok di dalam transaksi konfirmasi dokumen.

Tinjauan penyebab mencatat revisi berurutan pada operasi yang sudah terjadi.
Laporan membaca klasifikasi efektif dan menghitung efeknya sekali dari
biaya sumber. Validasi restore memeriksa arah selisih, rantai revisi dan
audit Pemilik secara terpisah dari perhitungan laporan.

`FinanceService` memakai jurnal kanonis untuk setoran pajak, pendanaan,
posisi dan laporan. Snapshot ringkasan bersifat opsional dan menyimpan basis
hasil tanpa mengunci sumber operasional. Adapter agregasi SQL membagi
integer menjadi potongan kecil, mengirim hasilnya sebagai teks, dan
menggabungkannya dengan `BigInt`. Peringkat analitik membandingkan rasio
tepat dengan perkalian silang dan memakai kursor stabil.

## M5.14 · Mesin pajak dan komposisi tagihan

`AdaptiveTaxEngine` menyelesaikan aturan, mode dan nominal secara murni.
`TaxAssignmentEdit` mempertahankan field yang tidak dicentang untuk diganti.
`TaxSchedule` memakai `StoreClock` untuk kalender lokal. `TaxSettings`
menghitung contoh dan jumlah terdampak dalam pembacaan katalog berhalaman,
lalu memverifikasi bukti kembali dalam transaksi konfirmasi.
`TaxStore` membaca penetapan berkelompok setelah harga, promo, penukaran dan
kutipan admin. Checkout mengulang kalkulasi di transaksi komit. Layar Pemilik
memiliki state draf sementara dan akses melewati `ManagementService`.
Laporan memproyeksikan fakta penjualan, retur dan pembatalan dengan periode
setengah terbuka dan cursor. Detail retur membaca snapshot komponen asal
dan terpisah dari pencatatan settlement. Pelunasan, Gudang LAN dan impor katalog tetap
memakai kontrak asal. [Detail](M514_ACCEPTANCE.md).

## M5.7.2-E.1a · Kepemilikan state backup

Mode pembuatan Android dan persetujuan Sederhana disimpan lokal oleh
`BackupService`. `BackupSettingsProvider` membawa pilihan tersimpan ke
indikator pada rute. Klasifikasi arsip terpilih menentukan input pemulihan
secara terpisah. Penyiapan dan pengaturan menggunakan autentikasi amplop
dan validasi staging dari layanan yang sama. Cadangan pengaman dan
promosi SQLCipher berjalan di bawah eksklusi database yang sudah berlaku.
[Kontrak format arsip](BACKUP-CONTRACT.md).

## Lanjutan M5.8 · Profil dan pencarian katalog

Koordinator menjalankan migrasi profil serta metadata secara aditif.
Satu baris kebijakan mengikat preset dan reset pada revisi yang sama.
`DeepCatalogQuery` memakai `AdaptiveProductQuery` untuk Kasir,
Gudang lokal dan host LAN. Cursor facet memakai label dan ID dengan
collation BINARY. Otorisasi dan epoch diverifikasi pada adapter.
Input kode memakai resolver persis dan guard rute. Host LAN
mengiklankan dukungan lookup kode dan mengembalikan DTO publik.

## Lanjutan M5.8 · Metadata katalog

`InventoryService` mengotorisasi penulisan dan pemeriksaan akhir dalam
satu transaksi. Pembuatan kelompok memakai jalur pembuatan SKU dan
penerimaan stok awal yang sama dengan produk mandiri. Daftar kelompok
memakai cursor nama/ID yang terikat scope dan revisi database. Klien LAN
tetap memakai jalur katalog resmi yang terpisah dari operasi perubahan
master. Kontrak profil dan perluasan pencarian ada pada
[rancangan bersama](M581_582_583_DESIGN.md).

## Filter dan tampilan perangkat · kandidat +18

`ProductSelectionFilter` immutable dipakai CatalogFilter dan cursor search.
Repository/host membangun predicate SQL bound sebelum LIMIT/ranking; EXISTS
supplier M2M dan index expression ukuran sama persis dengan query. Skema56
aditif mengikat cursor ke epoch master/relasi. Lookup master25+1 hanya ID/nama,
dengan gate lokal atau otorisasi Warehouse TLS. Capability version1 mencegah
host lama menerima filter aktif secara diam-diam. Provider search/route Gudang
memiliki state filter terbatas dan menolak completion usang.

`AppearanceScope` memiliki controller preferensi perangkat saja; services,
navigator dan cart tetap pemilik lama. Store native SharedPreferences di luar
SQL/backup/LAN, namespace fixture terpisah. Penulisan serial; metadata zona
toko authoritative; satu timer20detik selama scheduled+foreground, dispose/
suspend bersih. ThemeMode MaterialApp dan builder TextScaler menerapkan pilihan
tanpa menukar key services. Formatter struk/PDF/ekspor tetap mandiri.

Privasi memakai lease perroute/overlay browsing atau sensitive. Native debug
package.skybee opt-in hanya membebaskan window bila semua lease aktif browsing;
PIN/recovery/pairing dan editor PIN tetap sensitive. Bukan flag global yang
menonaktifkan keamanan seluruh varian. [Keputusan/bukti](FILTER_DISPLAY_REPORT.md).

## M5.5 · Jalur produksi LAN

Host Android juga memiliki foreground service `connectedDevice` dan CPU
lease selama host aktif. Native service menjaga lifecycle proses dan
notifikasi generik. Penulis tunggal, TLS dan otorisasi tetap pada `LanHost`.
Penghentian/replacement melepas lease, tanpa autostart sesudah proses mati.


`AppServices` menyusun `LanHost` untuk Pengaturan Pemilik. Pembaca stok
memakai proyeksi Gudang dan cursor katalog BINARY. Penulis LAN menyusun
dokumen serta memakai validasi dan commit yang sama dengan penerimaan
lokal di bawah `DatabaseCoordinator`. Kasir host tetap memakai
`CheckoutService` dan invalidasi persediaan yang ada. SQLCipher tetap
backend Android. Mode klien dibuka dari onboarding/Kasir dan langsung
memuat workspace privat saat peluncuran berikutnya. State UI terbatas
pada route dan satu halaman katalog. Lihat [kontrak LAN](M55_LAN.md).

## Evolusi M5.1 dan M5.2

D/E/G,20 Oktober2026: CheckoutProvider hanya memiliki digit/mode/form/progress,
CashTender dan CheckoutService menghitung integer serta commit tender/payment
atomik. QuickCashService membaca konfigurasi bounded per currency. Bukan satu
Provider global; layar konfigurasi mengikuti lifecycle route.

ReportExportService memakai query/agregat ReportsRepository yang sama, satu
snapshot SQL dan keyset100row, writer streaming CSV/XLSX di staging privat.
ReportDestinationService menangani token SAF kosong lalu write setelah auth,
tanpa network/provider I/O di lease DB. State route hanya handle/progress/cancel;
cancel membatalkan token dan stream native, bukan sekadar indikator UI.

Pada M5.16.4, CSV histori dari SQLCipher memakai `sqlcipher_export`
dalam lease pembacaan untuk menyiapkan salinan privat terenkripsi. Kunci
khusus salinan hanya dibangkitkan dalam memori. Koneksi read-only salinan
menjalankan cursor dan writer sesudah lease database aktif dilepas.
Setiap halaman memeriksa sesi dan generasi. Otorisasi database aktif
diperiksa ulang sebelum artefak diserahkan. Salinan dibersihkan saat
selesai, gagal atau batal. XLSX, Web, dan SQLite FFI tetap memakai
transaksi pembacaan sumber. Gate kerja laporan tetap mengatur antrean.

SpaceMaintenanceService terpisah dari keberhasilan backup. Backup-work→DB
nonblocking gates berurutan dengan snapshot/upload/restore; tryIdle tidak memicu
generation replacement. WAL checkpoint/TRUNCATE memakai busy_timeout0 sementara
dan memulihkan nilai semula; reader sibuk skip. Ukuran fisik, FK/integritas,
HMAC/fingerprint/rekonsiliasi dicek, tanpa plaintext/rekey/hard delete. Scheduler
worker headless tidak membuka permission/biometric dialog. Detail dan pengujian:
[D/E/G](M51_CASH_REPORT_EXPORT_MAINTENANCE.md).

M5.1 aktif A–G, M5.2 planned menunggu desain, M6 tidak dimulai. Source M5 tetap
tersimpan sebagai handoff ordinary 0.5.0+7. Checkpoint A memakai ProductAttributes
untuk metadata integer thousandths, satu parser ID/EN dan view compact yang
dipakai ulang form/detail/cart/receipt UI. InventoryService mempersist metadata,
CheckoutService menulis snapshot dalam dbTxn checkout yang sama; encoder struk
tetap tidak menerima catatan internal. Tidak ada Provider katalog global atau
SQL dalam widget. BackupValidation memeriksa metadata dari staging secara paged.
KasirStore membaca kolom baru hanya untuk schema yang memilikinya agar fixture
migration lama tetap memakai kontrak historis.

Native crypto fixtures memiliki namespace kompilasi khusus pada KasirPlatform;
ordinary tidak menerima namespace fixture. BackupService meneruskan dependency
platform ke pencabutan Drive consent saat restore, sehingga suite terisolasi
tidak mengubah consent/recovery kampanye manual pada DB lain. Default produksi
tetap nama key M5 yang sama.


Checkpoint M4: ReportsProvider, riwayat lengkap, detail dan form koreksi tersedia dengan scope route/dialog. ReportsService/SqliteReportsRepository menghitung seluruh rentang SQL; CorrectionService membalik fakta atomik melalui coordinator. DatabaseCoordinator memberi revision/commit stream untuk invalidation, tanpa menyimpan state fitur global. Receivables/history/reports membuang respons async usang serta cache maksimal tiga halaman. Lihat [M4-NOTES](M4-NOTES.md) dan hasil aktual [VALIDATION-M4](VALIDATION-M4.md). Catatan checkpoint M1–M3 di bawah adalah histori; laporan/koreksi/performa yang disebut pending di sana sudah menjadi lingkup M4. Printer/Drive/restore tetap M5, acceptance rilis M6.

Query rincian laporan menggabungkan dua indexed branches original/reversal, maksimal 51 kandidat per branch, ORDER BY waktu DESC/kind DESC/ID BINARY DESC. History service mengikat revision mutasi, sementara kontrak repository dasar upper-bound M1 tetap tersedia. Batas waktu efektif continuation adalah minimum akhir periode dan waktu cursor (+1 ms bila perlu menyertakan timestamp tie); memakai satu batas scalar menghindari pemindaian hingga anchor jauh pada planner. EXPLAIN memakai query production yang sama, dan benchmark terpisah mencatat biaya ranking/agregasi; index tidak membuat SUM/ranking konstan.

LocaleProvider hanya preferensi bahasa dan currency read-only; SettingsProvider tetap form toko. MaterialApp memakai generated AppLocalizations ID–EN; Navigator/controller/session tidak diganti ketika locale berubah. Pesan service berupa key, widget menerjemahkan saat render termasuk snackbar overlay. Money/MoneyCodec/MoneyTextInputFormatter terpisah dari Provider/SQL. Bahasa tanpa PIN, currency terproteksi/terblokir seluruh fakta keuangan. V4 menjaga nilai lama. Lihat LOCALIZATION-MONEY/BACKUP-CONTRACT; catatan M1–M2 di bawah tetap berlaku.

Checkpoint M3: kasir, draft, checkout, piutang dan riwayat dasar tersedia. Detail ownership/SQL/search/index/snapshot/recovery di [M3-NOTES](M3-NOTES.md); otorisasi/presisi gudang di [M2-NOTES](M2-NOTES.md). Reports/corrections/printing/backup/legal/rilis tetap M4–M6. Dependency shared terpisah dari state fitur.

## Aliran dan dependency

`main → KasirApp (composition root) → AppServices (satu coordinator + service) → layar/Provider fitur → service → dbTxn/sqflite`. FoundationController/Readiness tetap hanya startup shell. ManagementSessionProvider dipasang sepanjang lifecycle aplikasi untuk penguncian; state inventory/detail/settings/master/picker/history scoped ke route.

Default aplikasi memakai CashierScreen dengan CartProvider/ProductSearchProvider. CheckoutProvider tidak menyalin keranjang; ReceivablesProvider/SaleHistoryProvider scoped ke route. Kelola meminta PIN sebelum menu/HPP. Shell FoundationStatus lama hanya jalur test compatibility untuk readiness M1; tindakan disabled pada shell itu bukan UI produksi. SQL tidak tersedia dari controller. InventoryService/CheckoutService/ReceivablesService mengerjakan aturan/commit atomik; repository menghasilkan snapshot immutable. Kasir/storage bekerja tanpa koneksi/akun. State tidak disatukan pada AppServices.

Service/repository memakai coordinator yang sama dari composition root. Jangan membuka koneksi baru per fitur. PagedController dipakai pada katalog/master/riwayat stok-harga, sementara detail mempunyai page batch terbatas. Relasi gudang memakai dropdown async20 suggestion dan picker keyset; cashier suggestion16. Inventory/Detail/Settings serta Cart/Search/Checkout/Receivables/SaleHistory sudah tersedia; Reports tetap M4. Tidak ada interface dummy yang mengembalikan sukses.

| Pemilik state (Reports masih pending) | Lifecycle | Batas tanggung jawab |
| --- | --- | --- |
| CartProvider | Alur kasir/draft | Quantity, draft, total tampilan, undo; satu pemilik keranjang |
| ProductSearchProvider | Pencarian kasir | Debounce, suggestion terbatas, penolakan async usang |
| CheckoutProvider | Form checkout | Pembayaran/pelanggan/submit; tidak menyalin keranjang |
| InventoryProvider | Layar gudang | Filter/paging/operasi lewat service |
| ReceivablesProvider | Layar hutang | Daftar/detail/pelunasan lewat service |
| SaleHistoryProvider | Layar riwayat | Periode/filter/paging/detail |
| ReportsProvider | Layar laporan | Periode/agregat/halaman detail; bukan menghitung total dari cache UI |
| ManagementSessionProvider | Sesi pengelolaan | Akses/kedaluwarsa/lifecycle; verifikasi juga di service |
| SettingsProvider | Form pengaturan | State form/konfigurasi; tanpa hashing/transport/upload |

Tidak ada dependensi antar-Provider yang melingkar. Checkout merujuk satu CartProvider; Cart tidak merujuk Checkout. Commit menginvalidasi layar terkait secara terarah; database tetap sumber kebenaran stok/piutang. Snapshot immutable/comparable; query pencarian tidak menotifikasi Cart/Reports/Inventory. SQL, algoritma HPP, hashing, dan plugin berada pada service/repository/adaptor.

## Koordinator database

Satu koneksi lazy dengan `foreign_keys=ON`. Seluruh callback read/transaction/exclusive diantrekan untuk membuat batas pemeliharaan eksplisit. Write service memakai `transaction((dbTxn) ...)`; repository yang berpartisipasi dalam operasi tersebut perlu menerima executor dbTxn, jangan memanggil coordinator lagi dari dalam callback karena akan deadlock. Error membatalkan transaksi; antrean berikutnya tetap dapat berjalan. Jangan menunggu dialog, undo, Bluetooth, ataupun jaringan di dalam callback.

`exclusive` hanya pagar operasi biasa; belum membuat snapshot, checkpoint WAL, menutup/mengganti file, atau memulihkan restore. M5 harus menambahkan protokol maintenance melalui coordinator; jangan menyalin database live. `close` menguras antrean dan menolak operasi sesudahnya. Service startup berbagi future pembukaan, mengizinkan retry pembukaan gagal, dan menutup koneksi saat dispose. Error teknis tidak dipaparkan ke UI/log aplikasi.

## Pagination

Repository menyediakan `Page<T, C>` immutable, nextCursor nullable, dan hasMore. Default 50, maksimum 200 per permintaan untuk membatasi memori, bukan batas jumlah data toko. SQL mengambil 51 baris untuk halaman default tanpa COUNT/OFFSET. Cache state hanya tiga halaman; data yang dikeluarkan dari cache dapat dilihat lagi melalui refresh/sesi baru. UI daftar berikutnya perlu menawarkan refresh/berikutnya, atau menyimpan cursor sebelumnya secara terbatas jika menyediakan navigasi kembali.

- Katalog: `is_deleted = ?`, `normalized_name ASC, id ASC`. Nama dinormalisasi trim/lowercase/rapatkan whitespace dan NOT NULL; seluruh kolom/index/order/cursor memakai SQLite BINARY. Filter awalan memakai rentang Unicode scalar dengan parameter, `%`/`_` bersifat literal. Ini filter alfabetis M1, bukan pencarian berperingkat SPEC §6. Suggestion berperingkat/alias dan fallback term-index M3 berada di ProductSearchService, terpisah dari filter alfabetis gudang.
- Riwayat: `[start,end)` epoch UTC ms, optional customerId, `created_at DESC, id DESC`. Cursor memiliki tuple terakhir dan tuple batas atas sesi. Data baru yang lebih baru dari batas atas muncul saat refresh. Insert backdated tidak memperoleh jaminan snapshot; service mendatang wajib mempertahankan waktu/id fakta dan menginvalidasi untuk import/koreksi konteks.
- Cursor mengikat filter/periodenya dan ditolak bila dipakai pada konteks lain. Perubahan sort harus membuat tipe cursor/query baru. ID UUID bukan tanggal.
- Reset state menaikkan generation, membersihkan item/cursor/error dan memuat halaman pertama. Load-more paralel ditolak; respons/error usang dan sesudah dispose tidak menotifikasi. Edit nama/arsip/filter wajib reset sesudah commit. Batas cache tidak sama dengan total data laporan.

`EXPLAIN QUERY PLAN` diuji memakai SQL yang sama dengan repository. Komparasi tuple menggunakan collation BINARY bawaan kolom; menambahkan COLLATE pada setiap ekspresi tuple membuat SQLite FFI memilih pemindaian seluruh rentang arsip, sehingga ekspresi itu dihapus tanpa mengubah semantik. Uji continuation katalog mengharuskan seek komposit. Query plan bukan benchmark. M4 sudah menyediakan laporan full-period, signed reversals, invalidasi cursor dan benchmark10.000produk/100.000penjualan; bukti/EXPLAIN/sampel ada pada VALIDATION-M4 dan M1_M4_BUGFIX_REPORT. Latency debug bukan acceptance release/SLA.

## Konfigurasi dan batas tahap

Tema: lib/app/theme.dart; localization ID/EN/delegates melalui LocaleProvider dan language preference publik; value types/schema/keyset di core/data. PIN/security dan stock algorithms sudah M2 (lihat M2-NOTES). Printer/backup/identitas pengembang/legal/signing produksi tetap pending. Package ID com.example.kasir_app masih development. Tidak ada integrasi pengiriman data.


M3.1: StockInput/StockPurchase helper typed tanpa dependency Flutter/SQL; StockInputController dimiliki form Gudang, WholeQuantityFormatter presentation. CartProvider memiliki pricing_mode dan lock checkout, CheckoutProvider hanya form. Service lama diperluas tanpa Provider global; lihat M31-NOTES.


Native test environment memisahkan applicationId/sandbox (com.example.kasir_app.integration) melalui explicit Dart define, no-uninstall dan APKidentity guard. Pemisahan file DB saja tidak melindungi data terhadap package cleanup runner. INCIDENT-M31-ANDROID-TEST mencatat kegagalan workflow awal; data operasional lama belum pulih.

## Batas layanan setelah audit M1–M4/M3.1

Perbaikan performa Realme15Oktober: `PinHasher` memilih MethodChannel Android yang menjalankan PBKDF2-HMAC-SHA256 Mbed TLS3.6.7 pada serial background task queue. Hanya empat implementation units crypto dikompilasi, tanpa TLS/network/PSA; sumber/lisensi/checksum terpin di `android/app/src/main/cpp`. JNI menerima UTF8 bytes dengan parameter tervalidasi dan membersihkan buffer. Backend tidak tersedia memakai algoritma Dart asli di isolate, tetap600k/256; kesalahan derivasi tidak menghasilkan nilai dummy. Salt, verifier, domain separation, format DB/schema7, CAS/lockout dan aturan keuangan tetap. Lihat laporan Realme untuk bukti kompatibilitas dan batas pengukuran; tidak menyebut PIN sebagai enkripsi database.

ManagementService mengganti credential dengan compare-and-swap salt yang benar-benar diverifikasi; mutex instance hanya guard submit UI. KDF600k dan progressive lockout tetap. Read pengelolaan diperiksa sebelum queue, saat callback DB mulai, dan sebelum hasil dilepas; mengunci layar saja tidak mengesahkan request service yang sudah mengantre. Public cashier/preferences tetap terpisah dari protected reads.

Hasil operasi keuangan yang sudah commit tetap sukses ketika Provider route disposed. Disposal menghentikan notifikasi/refresh UI, bukan mengubah hasil persistensi; idempotency dan rollback berada di service/SQL. ReceivablesProvider tetap hanya memiliki state route, tanpa memindahkan transaksi ke widget.

Inventory/master memakai lazy slivers dan tab NestedScrollView supaya safe area, keyboard serta text scale berbagi viewport yang dapat digulir. Preview pembayaran memakai scroll untuk seluruh content dan viewport finite untuk daftar alokasi; actions tetap terpisah. Cursor/index/order/cache3halaman/150items dan full-range report aggregation tidak berubah. Tidak ada migration/aturan uang/HPP baru pada audit ini; tujuh file aplikasi diubah secara terbatas.


## M5.1-B — otorisasi dan lifecycle

ManagementService memiliki capability idle dan proof fresh purpose60detik,
bukan Provider global. management_policy terpisah dengan migration10. Provider
sesi hanya meredaksi presentation sampai evaluasi resume selesai; Offstage,
ExcludeFocus/semantics dan FLAG_SECURE tidak menggantikan pemeriksaan service.
Protected SQL membaca credential epoch pada lease DB yang sama, termasuk sebelum
hasil/commit. Rotasi PIN dari service lain membatalkan protected read/write.
Biometric binding AndroidX Class3+per-use Keystore alias terpisah dari database/
backup; installed epoch memastikan restore/enrollment invalidation tidak menjadi
izin portable. Headless backup tidak memerlukan prompt atau Activity. Scoped
permission/SAF/account results tidak memberikan capability dan tidak merevive
sesi. Capture input privat dibuang hanya bila dimiliki scope yang kadaluwarsa.

### Proteksi jendela M5.7.2-E.1

`ScreenPrivacy` meredaksi subtree sensitif sebelum mendapat konfirmasi
jendela Android dan ketika lifecycle kehilangan status aktif. Satu scope
sensitif memiliki satu referensi pada plugin. `ScreenPrivacyWindow`
menahan `FLAG_SECURE` sampai seluruh referensi berakhir, frame pengganti
selesai diraster, dan aktivitas berada di foreground. Menutup dialog
tidak melepas proteksi rute sensitif di bawahnya. Web hanya mengelola
visibilitas subtree dan fokus input. Otorisasi layanan tetap diperiksa
secara mandiri. [Kontrak penerimaan](M572.md#checkpoint-e1--privasi-regresi-dan-kinerja).


## M5.1-C — kepemilikan output sensitif

PrinterOutputGate menggunakan semaphore+file lease native yang sama lintas
engine Android, terpisah dari database gate. Windows/test memakai FIFO isolate
khusus output. PrintQueueService.serialOutput menyerialkan closure satu dokumen;
recovery mengambil kode sesudah lease dan claim fresh, tidak melalui prepare,
print_jobs atau ReceiptSnapshots. Koneksi manual memakai gate yang sama. Restore
menyetop/drain output lalu memiliki lease sampai resume yang di-await, sebelum
DB maintenance: urutan output→database mencegah lock inversion. Secret mutable
chunks/rawRGBA dibersihkan best-effort; immutable String/spool/memori printer
tidak dijanjikan terhapus. Kalibrasi dan konteks history memeriksa persisted PIN
epoch; public cashier receipt/copy mempertahankan akses tanpa PIN.

## M5.1-F — transport terarah

PrinterSettingsService mengurus enumerasi/izin/profil terproteksi, Provider hanya
state layar. NativePrinterTransport memilih USB/Bluetooth dari identitas eksplisit;
native tidak mencoba transport lain saat gagal. UsbPermissionGate membatasi prompt
per attachment; PrinterUsb memeriksa grant/session dan UsbPrinterIo menangani
write/detach bounded tanpa retry ambigu. Output gate C tetap satu dokumen lintas
engine. Profil keyset dibatasi transport dan index BINARY/schema11. Kontrak,
bukti, allowlist dan kemampuan yang belum terbukti: [USB Android](M51_USB_ANDROID.md).
