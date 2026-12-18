# Inventaris Pengaturan M5.13.1

Inventaris aktif setelah [koreksi pascapenutupan](M5131_POST_CLOSURE_CORRECTION.md).

Jalur relatif terhadap Pengaturan toko. Semua entri mengikuti izin Pemilik,
kemampuan editor, dan syarat aktual sebelum tindakan. Pemilih meminta
pengguna memilih instrumen atau printer.

## Toko & Operasional

| ID | Jalur ID / EN | Tujuan, syarat dan sumber |
| --- | --- | --- |
| `store.currency` | Toko & Operasional → Mata uang / Store & Operations → Currency | Anchor · dapat terkunci oleh data. Pengaturan toko dan pemeriksaan mata uang. |
| `store.name` | Toko & Operasional → Nama toko / Store & Operations → Store name | Anchor. Pengaturan toko dan pemeriksaan mata uang. |
| `store.address` | Toko & Operasional → Alamat (opsional) / Store & Operations → Address (optional) | Anchor. Pengaturan toko dan pemeriksaan mata uang. |
| `store.postal` | Toko & Operasional → Kode Pos / Store & Operations → Postal code | Anchor · V63+. Pengaturan toko dan pemeriksaan mata uang. |
| `store.contact` | Toko & Operasional → WA / telepon (opsional) / Store & Operations → WhatsApp or phone (optional) | Anchor. Pengaturan toko dan pemeriksaan mata uang. |
| `store.timezone` | Toko & Operasional → Zona waktu toko, contoh Asia/Jakarta / Store & Operations → Store time zone, e.g. Asia/Jakarta | Anchor. Pengaturan toko dan pemeriksaan mata uang. |
| `store.phoneRegion` | Toko & Operasional → Negara nomor lokal (kode ISO, mis. ID) / Store & Operations → Local phone region (ISO code, e.g. ID) | Anchor · V14+. Pengaturan toko dan pemeriksaan mata uang. |
| `store.logo` | Toko & Operasional → Logo toko / Store & Operations → Store logo | Rute · Android, V13+. Aset logo toko. |
| `store.preset` | Toko & Operasional → Profil toko (preset) / Store & Operations → Store profile (preset) | Rute · V59+. Proposal profil toko. |
| `store.preset.compare` | Toko & Operasional → Profil toko (preset) → Bandingkan mode operasional / Store & Operations → Store profile (preset) → Compare operating modes | Anchor · V59+. Proposal profil toko. |
| `store.preset.simulate` | Toko & Operasional → Profil toko (preset) → Simulasi / Store & Operations → Store profile (preset) → Simulation | Anchor · V59+. Proposal profil toko. |
| `store.preset.reset` | Toko & Operasional → Profil toko (preset) → Kembalikan ke bawaan mode / Store & Operations → Store profile (preset) → Restore mode defaults | Anchor · V59+, ada preset asal, istilah eksplisit. Proposal profil toko. |
| `store.taskPattern` | Toko & Operasional → Pola pengelolaan toko / Store & Operations → Store management pattern | Rute. Pola kerja, stok dan kredensial. Akses lain melalui Tur Pengelolaan dan penyiapan. |

## Kasir & Pembayaran

| ID | Jalur ID / EN | Tujuan, syarat dan sumber |
| --- | --- | --- |
| `payments.shortcuts` | Kasir & Pembayaran → Pintasan kasir / Cashier & payments → Cashier shortcuts | Rute. Preferensi UI toko. |
| `payments.shortcuts.favorites` | Kasir & Pembayaran → Pintasan kasir → Barang Favorit / Cashier & payments → Cashier shortcuts → Favorite products | Anchor. Preferensi UI toko. |
| `payments.shortcuts.debts` | Kasir & Pembayaran → Pintasan kasir → Pintasan Kasbon di layar utama Kasir / Cashier & payments → Cashier shortcuts → Receivables shortcut on the main Cashier screen | Anchor. Preferensi UI toko. |
| `payments.shortcuts.returns` | Kasir & Pembayaran → Pintasan kasir → Pintasan Retur Penjualan di layar utama Kasir / Cashier & payments → Cashier shortcuts → Sales Returns shortcut on the main Cashier screen | Anchor. Preferensi UI toko. |
| `payments.shortcuts.qris` | Kasir & Pembayaran → Pintasan kasir → QRIS + tunai opsional / Cashier & payments → Cashier shortcuts → QRIS + optional cash | Anchor · V62+. Preferensi UI toko. |
| `payments.shortcuts.credit` | Kasir & Pembayaran → Pintasan kasir → Kasbon semua / Cashier & payments → Cashier shortcuts → Entirely on credit | Anchor · V62+. Preferensi UI toko. |
| `payments.shortcuts.member` | Kasir & Pembayaran → Pintasan kasir → Hubungkan dengan member / Cashier & payments → Cashier shortcuts → Link to a member | Anchor · V62+. Preferensi UI toko. |
| `payments.shortcuts.cash` | Kasir & Pembayaran → Pintasan kasir → Pencatatan kas / Cashier & payments → Cashier shortcuts → Cash recording | Anchor · V62+. Preferensi UI toko. |
| `payments.quick` | Kasir & Pembayaran → Nominal uang cepat / Cashier & payments → Quick cash amounts | Rute · V12+. Nominal uang cepat per mata uang. Akses lain melalui Bayar → Uang cepat. |
| `payments.methods` | Kasir & Pembayaran → Metode pembayaran / Cashier & payments → Payment methods | Rute · V70+. Master dan revisi instrumen. |
| `payments.methods.fees` | Kasir & Pembayaran → Metode pembayaran → Estimasi biaya transaksi / Cashier & payments → Payment methods → Processing fee estimates | Rute · V70+. Master dan revisi instrumen. |
| `payments.methods.mdr` | Kasir & Pembayaran → Metode pembayaran → Biaya transaksi (MDR) / Cashier & payments → Payment methods → Processing fee (MDR) | Pemilih · V70+. Master dan revisi instrumen. |
| `payments.methods.qris` | Kasir & Pembayaran → Metode pembayaran → Gambar QRIS toko / Cashier & payments → Payment methods → Store QRIS image | Pemilih · V70+. Master dan revisi instrumen. |
| `payments.methods.custom` | Kasir & Pembayaran → Metode pembayaran → Metode pembayaran custom / Cashier & payments → Payment methods → Custom payment methods | Rute · V70+. Master dan revisi instrumen. |
| `payments.admin` | Kasir & Pembayaran → Biaya admin / Cashier & payments → Administration fee | Rute · V70+. Aturan biaya admin. |
| `payments.admin.rule` | Kasir & Pembayaran → Biaya admin → Jenis perhitungan biaya admin / Cashier & payments → Administration fee → Admin fee calculation type | Anchor · V70+. Aturan biaya admin. |
| `payments.admin.fixed` | Kasir & Pembayaran → Biaya admin → Nominal tetap / Cashier & payments → Administration fee → Fixed amount | Anchor · V70+. Aturan biaya admin. Jika mode persentase, fokus ke pemilih jenis dengan prasyarat. |
| `payments.admin.rate` | Kasir & Pembayaran → Biaya admin → Tarif (%) / Cashier & payments → Administration fee → Rate (%) | Anchor · V70+. Aturan biaya admin. Jika mode nominal, fokus ke pemilih jenis dengan prasyarat. |
| `payments.admin.minimum` | Kasir & Pembayaran → Biaya admin → Minimum subtotal yang memenuhi syarat / Cashier & payments → Administration fee → Minimum eligible subtotal | Anchor · V70+. Aturan biaya admin. Ambang subtotal yang memenuhi syarat. |
| `payments.admin.maximum` | Kasir & Pembayaran → Biaya admin → Batas maksimum biaya / Cashier & payments → Administration fee → Maximum charge | Anchor · V70+. Aturan biaya admin. Batas nilai biaya yang ditagihkan. |
| `payments.admin.scope` | Kasir & Pembayaran → Biaya admin → Cakupan biaya admin / Cashier & payments → Administration fee → Admin fee scope | Anchor · V70+. Aturan biaya admin. Pemilik memilih produk/kategori jika diperlukan. |
| `payments.admin.label` | Kasir & Pembayaran → Biaya admin → Nama pada struk / Cashier & payments → Administration fee → Name on receipt | Anchor · V70+. Aturan biaya admin. |
| `payments.cash` | Kasir & Pembayaran → Kebijakan pencatatan kas / Cashier & payments → Cash recording policy | Rute. Kebijakan laci kas. |
| `payments.rounding` | Kasir & Pembayaran → Potongan pembulatan tunai / Cashier & payments → Cash rounding discount | Rute · V44+. Pembulatan tunai. |
| `payments.legacyQris` | Kasir & Pembayaran → Gambar QRIS toko / Cashier & payments → Store QRIS image | Rute · V43–V69. Aset QRIS bawaan. |

## Katalog & Stok

| ID | Jalur ID / EN | Tujuan, syarat dan sumber |
| --- | --- | --- |
| `catalog.stock` | Katalog & Stok → Fitur dan pelacakan stok / Catalog & Inventory → Features and stock tracking | Rute. Pelacakan stok. |
| `catalog.options` | Katalog & Stok → Fitur katalog / Catalog & Inventory → Catalog features | Editor fokus · V59+. Proposal profil toko. |
| `catalog.categories` | Katalog & Stok → Fitur katalog → Kategori / Catalog & Inventory → Catalog features → Categories | Editor fokus · V59+. Proposal profil toko. |
| `catalog.suppliers` | Katalog & Stok → Fitur katalog → Supplier / Catalog & Inventory → Catalog features → Suppliers | Editor fokus · V59+. Proposal profil toko. |
| `catalog.shelves` | Katalog & Stok → Fitur katalog → Rak / Catalog & Inventory → Catalog features → Shelves | Editor fokus · V59+. Proposal profil toko. |
| `catalog.barcode` | Katalog & Stok → Fitur katalog → Barcode (opsional) / Catalog & Inventory → Catalog features → Barcode (optional) | Editor fokus · V59+. Proposal profil toko. |
| `catalog.groups` | Katalog & Stok → Fitur katalog → Kelompok Produk / Catalog & Inventory → Catalog features → Product Groups | Editor fokus · V59+. Proposal profil toko. |
| `catalog.variants` | Katalog & Stok → Fitur katalog → Atribut Varian / Catalog & Inventory → Catalog features → Variant Attribute | Editor fokus · V59+. Proposal profil toko. |
| `catalog.singleSize` | Katalog & Stok → Fitur katalog → Berat atau volume / Catalog & Inventory → Catalog features → Weight or volume | Editor fokus · V59+. Proposal profil toko. |
| `catalog.multiSize` | Katalog & Stok → Fitur katalog → Pendataan Banyak Ukuran / Catalog & Inventory → Catalog features → Multiple Sizes | Editor fokus · V59+. Proposal profil toko. |
| `catalog.packaging` | Katalog & Stok → Fitur katalog → Multisatuan / Catalog & Inventory → Catalog features → Multiple units | Editor fokus · V59+. Proposal profil toko. |
| `catalog.cost` | Katalog & Stok → Fitur katalog → Harga modal / Catalog & Inventory → Catalog features → Purchase cost | Editor fokus · V59+. Proposal profil toko. |
| `catalog.initial` | Katalog & Stok → Fitur katalog → Stok awal / Catalog & Inventory → Catalog features → Initial stock | Editor fokus · V59+. Proposal profil toko. |
| `catalog.warnings` | Katalog & Stok → Fitur katalog → Peringatan stok & kedaluwarsa / Catalog & Inventory → Catalog features → Stock and expiry warnings | Editor fokus · V59+. Proposal profil toko. |
| `catalog.warranty` | Katalog & Stok → Fitur katalog → Garansi / Catalog & Inventory → Catalog features → Warranty | Editor fokus · V59+. Proposal profil toko. |
| `catalog.stocktake` | Katalog & Stok → Sesi stok opname / Catalog & Inventory → Stocktake sessions | Editor fokus · V59+. Proposal profil toko. |
| `catalog.supplierFinance` | Katalog & Stok → Tagihan dan retur supplier / Catalog & Inventory → Supplier bills and returns | Editor fokus · V59+. Proposal profil toko. |
| `catalog.form` | Katalog & Stok → Tampilan form barang / Catalog & Inventory → Product form layout | Rute. Preferensi form barang. |
| `catalog.form.cost` | Katalog & Stok → Tampilan form barang → Wajibkan harga beli / Catalog & Inventory → Product form layout → Require purchase cost | Anchor. Preferensi form barang. |
| `catalog.form.stock` | Katalog & Stok → Tampilan form barang → Wajibkan jumlah awal / Catalog & Inventory → Product form layout → Require opening quantity | Anchor. Preferensi form barang. |
| `catalog.expiry` | Katalog & Stok → Peringatan persediaan / Catalog & Inventory → Inventory alerts | Rute. Preferensi dan evaluasi peringatan. |
| `catalog.expiry.days` | Katalog & Stok → Peringatan persediaan → Pengingat sebelum kedaluwarsa (hari, 0–365) / Catalog & Inventory → Inventory alerts → Days before expiry (0–365) | Rute. Preferensi dan evaluasi peringatan. |

## Harga & Promo

| ID | Jalur ID / EN | Tujuan, syarat dan sumber |
| --- | --- | --- |
| `pricing.controls` | Harga & Promo → Fitur harga dan promo / Pricing & Promotions → Pricing and promotion features | Editor fokus · V59+. Proposal profil toko. |
| `pricing.manualWholesale` | Harga & Promo → Fitur harga dan promo → Harga grosir / Pricing & Promotions → Pricing and promotion features → Wholesale price | Editor fokus · V59+. Proposal profil toko. |
| `pricing.quantityPromo` | Harga & Promo → Fitur harga dan promo → Promo quantity eceran / Pricing & Promotions → Pricing and promotion features → Retail quantity promotion | Editor fokus · V59+. Proposal profil toko. |
| `pricing.tiered` | Harga & Promo → Fitur harga dan promo → Grosir bertingkat / Pricing & Promotions → Pricing and promotion features → Tiered wholesale | Editor fokus · V59+, V66+. Proposal profil toko. |
| `pricing.categories` | Harga & Promo → Fitur harga dan promo → Kategori harga pelanggan / Pricing & Promotions → Pricing and promotion features → Customer price categories | Editor fokus · V59+, V66+. Proposal profil toko. |
| `pricing.special` | Harga & Promo → Fitur harga dan promo → Harga khusus kategori / Pricing & Promotions → Pricing and promotion features → Category-specific prices | Editor fokus · V59+, V66+. Proposal profil toko. |
| `pricing.productPromo` | Harga & Promo → Fitur harga dan promo → Promo produk adaptif / Pricing & Promotions → Pricing and promotion features → Adaptive product promotions | Editor fokus · V59+, V66+. Proposal profil toko. |
| `pricing.transactionPromo` | Harga & Promo → Fitur harga dan promo → Promo minimum transaksi / Pricing & Promotions → Pricing and promotion features → Minimum-spend promotions | Editor fokus · V59+, V66+. Proposal profil toko. |
| `pricing.packagePromo` | Harga & Promo → Fitur harga dan promo → Promo paket dan hadiah / Pricing & Promotions → Pricing and promotion features → Bundle and gift promotions | Editor fokus · V59+, V66+. Proposal profil toko. |
| `pricing.schedule` | Harga & Promo → Fitur harga dan promo → Jadwal promo / Pricing & Promotions → Pricing and promotion features → Promotion scheduling | Editor fokus · V59+, V66+. Proposal profil toko. |
| `pricing.lowWarning` | Harga & Promo → Preferensi peringatan harga rendah / Pricing & Promotions → Low-price warning preferences | Rute · V14+. Ambang nominal per mata uang. |

## Pelanggan & Loyalitas

| ID | Jalur ID / EN | Tujuan, syarat dan sumber |
| --- | --- | --- |
| `customers.required` | Pelanggan & Loyalitas → Wajib menghubungkan member / Customers & Loyalty → Require a linked member | Rute · V62+. Kebijakan member checkout. |
| `customers.creditIdentity` | Pelanggan & Loyalitas → Identitas pelanggan Kasbon / Customers & Loyalty → Credit customer identity | Editor fokus · V59+. Proposal profil dan identitas Kasbon. |
| `customers.loyalty` | Pelanggan & Loyalitas → Loyalitas pelanggan / Customers & Loyalty → Customer loyalty | Rute · V69+. Aturan poin dan tier. |
| `customers.loyalty.promo` | Pelanggan & Loyalitas → Loyalitas pelanggan → Izinkan penukaran bersama promo / Customers & Loyalty → Customer loyalty → Allow redemption with promotions | Anchor · V69+. Aturan poin dan tier. |
| `customers.loyalty.grace` | Pelanggan & Loyalitas → Loyalitas pelanggan → Masa tenggang penurunan (hari) / Customers & Loyalty → Customer loyalty → Downgrade grace period (days) | Anchor · V69+. Aturan poin dan tier. |
| `customers.loyalty.rollingMonths` | Pelanggan & Loyalitas → Loyalitas pelanggan → Durasi periode bergulir / Customers & Loyalty → Customer loyalty → Rolling period duration | Anchor · V69+. Aturan poin dan tier. Jika periode lain aktif, fokus ke pemilih periode dengan prasyarat. |
| `customers.loyalty.field.MaxAmount` | Pelanggan & Loyalitas → Loyalitas pelanggan → Batas potongan (unit minor, opsional) / Customers & Loyalty → Customer loyalty → Maximum discount (minor units, optional) | Anchor · V69+. Aturan poin dan tier. |
| `customers.loyalty.field.MaxPercent` | Pelanggan & Loyalitas → Loyalitas pelanggan → Maksimum persentase tagihan / Customers & Loyalty → Customer loyalty → Maximum percentage of eligible total | Anchor · V69+. Aturan poin dan tier. |
| `customers.loyalty.history` | Pelanggan & Loyalitas → Loyalitas pelanggan → Sertakan penjualan lunas historis yang memenuhi syarat / Customers & Loyalty → Customer loyalty → Include eligible historical paid sales | Anchor · V69+. Aturan poin dan tier. |
| `customers.loyalty.period` | Pelanggan & Loyalitas → Loyalitas pelanggan → Periode evaluasi / Customers & Loyalty → Customer loyalty → Evaluation period | Anchor · V69+. Aturan poin dan tier. |
| `customers.loyalty.field.MaxPoints` | Pelanggan & Loyalitas → Loyalitas pelanggan → Maksimum poin per transaksi (opsional) / Customers & Loyalty → Customer loyalty → Maximum points per sale (optional) | Anchor · V69+. Aturan poin dan tier. |
| `customers.loyalty.field.Minimum` | Pelanggan & Loyalitas → Loyalitas pelanggan → Minimum poin untuk ditukar / Customers & Loyalty → Customer loyalty → Minimum points per redemption | Anchor · V69+. Aturan poin dan tier. |
| `customers.loyalty.field.Earn` | Pelanggan & Loyalitas → Loyalitas pelanggan → Poin per ambang / Customers & Loyalty → Customer loyalty → Points per threshold | Anchor · V69+. Aturan poin dan tier. |
| `customers.loyalty.field.Step` | Pelanggan & Loyalitas → Loyalitas pelanggan → Nilai belanja per ambang (unit minor) / Customers & Loyalty → Customer loyalty → Spend per earning threshold (minor units) | Anchor · V69+. Aturan poin dan tier. |
| `customers.loyalty.points` | Pelanggan & Loyalitas → Loyalitas pelanggan → Poin belanja / Customers & Loyalty → Customer loyalty → Purchase points | Anchor · V69+. Aturan poin dan tier. |
| `customers.loyalty.expiry` | Pelanggan & Loyalitas → Loyalitas pelanggan → Masa berlaku / Customers & Loyalty → Customer loyalty → Expiry | Anchor · V69+. Aturan poin dan tier. |
| `customers.loyalty.field.Value` | Pelanggan & Loyalitas → Loyalitas pelanggan → Nilai tukar per poin (unit minor) / Customers & Loyalty → Customer loyalty → Redemption value per point (minor units) | Anchor · V69+. Aturan poin dan tier. |
| `customers.loyalty.tiers` | Pelanggan & Loyalitas → Loyalitas pelanggan → Tingkatan loyalitas otomatis / Customers & Loyalty → Customer loyalty → Automatic loyalty tiers | Anchor · V69+. Aturan poin dan tier. |

## Struk & Printer

| ID | Jalur ID / EN | Tujuan, syarat dan sumber |
| --- | --- | --- |
| `receipts.content` | Struk & Printer → Isi struk / Receipts & Printers → Receipt content | Rute · V64+. Flag isi struk dan ucapan. |
| `receipts.footer` | Struk & Printer → Isi struk → Ucapan pada struk (opsional) / Receipts & Printers → Receipt content → Receipt footer (optional) | Anchor · V64+. Flag isi struk dan ucapan. |
| `receipts.visibility.address` | Struk & Printer → Isi struk → Tampilkan alamat toko / Receipts & Printers → Receipt content → Show store address | Anchor · V64+. Flag isi struk dan ucapan. |
| `receipts.visibility.postalCode` | Struk & Printer → Isi struk → Sertakan kode pos / Receipts & Printers → Receipt content → Include postal code | Anchor · V64+. Jika alamat disembunyikan, fokus ke sakelar alamat dengan prasyarat. Flag isi struk dan ucapan. |
| `receipts.visibility.contact` | Struk & Printer → Isi struk → Tampilkan nomor telepon toko / Receipts & Printers → Receipt content → Show store phone number | Anchor · V64+. Flag isi struk dan ucapan. |
| `receipts.visibility.footer` | Struk & Printer → Isi struk → Tampilkan catatan kaki struk / Receipts & Printers → Receipt content → Show receipt footer | Anchor · V64+. Flag isi struk dan ucapan. |
| `receipts.policy` | Struk & Printer → Kebijakan struk / Receipts & Printers → Receipt policy | Rute. Kebijakan struk. |
| `receipts.printer` | Struk & Printer → Printer Bluetooth dan USB / Receipts & Printers → Bluetooth and USB printers | Rute. Profil printer dan transport Android. Akses lain melalui Printer Kasir dan label. |
| `receipts.printer.code` | Struk & Printer → Printer Bluetooth dan USB → Format kode struk / Receipts & Printers → Bluetooth and USB printers → Receipt code format | Pemilih · Android. Profil printer dan transport Android. Akses lain melalui Printer Kasir dan label. |
| `receipts.printer.geometry` | Struk & Printer → Printer Bluetooth dan USB → Lebar area cetak (dots) / Receipts & Printers → Bluetooth and USB printers → Printable width (dots) | Pemilih · Android. Profil printer dan transport Android. Akses lain melalui Printer Kasir dan label. |
| `receipts.printer.paper` | Struk & Printer → Printer Bluetooth dan USB → Lebar kertas / Receipts & Printers → Bluetooth and USB printers → Paper width | Pemilih · Android. Profil printer dan transport Android. Akses lain melalui Printer Kasir dan label. |
| `receipts.printer.protocol` | Struk & Printer → Printer Bluetooth dan USB → Bahasa perintah printer / Receipts & Printers → Bluetooth and USB printers → Printer command language | Pemilih · Android. Profil printer dan transport Android. Akses lain melalui Printer Kasir dan label. |
| `receipts.printer.font` | Struk & Printer → Printer Bluetooth dan USB → Ukuran teks cetak / Receipts & Printers → Bluetooth and USB printers → Print text size | Pemilih · Android. Profil printer dan transport Android. Akses lain melalui Printer Kasir dan label. |
| `receipts.printer.logo` | Struk & Printer → Printer Bluetooth dan USB → Ukuran logo dalam area cetak / Receipts & Printers → Bluetooth and USB printers → Logo size within printable area | Pemilih · Android. Profil printer dan transport Android. Akses lain melalui Printer Kasir dan label. |
| `receipts.printer.spacing` | Struk & Printer → Printer Bluetooth dan USB → Ruang kosong akhir struk (0–8 baris) / Receipts & Printers → Bluetooth and USB printers → Blank space after receipt (0–8 lines) | Pemilih · Android. Profil printer dan transport Android. Akses lain melalui Printer Kasir dan label. |
| `receipts.labels` | Struk & Printer → Pengaturan label barang / Receipts & Printers → Product label settings | Pemilih · Android, V35+. Profil label per printer, termasuk lebar, tinggi, jarak dan offset. Pemilik memilih printer tersimpan atau membuka pengaturan printer bila kosong. Akses lain melalui Detail barang → Label QR barang. |

## Perangkat & Tampilan

| ID | Jalur ID / EN | Tujuan, syarat dan sumber |
| --- | --- | --- |
| `devices.language` | Perangkat & Tampilan → Bahasa / Devices & Appearance → Language | Rute. LocaleProvider. Akses lain melalui Menu bahasa publik. |
| `devices.appearance` | Perangkat & Tampilan → Tampilan / Devices & Appearance → Appearance | Rute. Preferensi tampilan perangkat. Akses lain melalui Ikon tampilan Kasir/Gudang. |
| `devices.font` | Perangkat & Tampilan → Tampilan → Ukuran font / Devices & Appearance → Appearance → Font size | Anchor. Preferensi tampilan perangkat. Akses lain melalui Ikon tampilan Kasir/Gudang. |
| `devices.themeSchedule` | Perangkat & Tampilan → Tampilan → Otomatis berdasarkan waktu / Devices & Appearance → Appearance → By time schedule | Anchor. Jam terang dan gelap bila tema terjadwal aktif, atau pemilih tema dengan prasyarat. Preferensi perangkat. Akses lain melalui Ikon tampilan Kasir/Gudang. |
| `devices.feedback` | Perangkat & Tampilan → Suara & Getaran / Devices & Appearance → Sound & vibration | Rute. Preferensi umpan balik perangkat. |
| `devices.feedback.sound` | Perangkat & Tampilan → Suara & Getaran → Suara operasional / Devices & Appearance → Sound & vibration → Operational sound | Anchor. Preferensi umpan balik perangkat. |
| `devices.feedback.vibration` | Perangkat & Tampilan → Suara & Getaran → Getaran / Devices & Appearance → Sound & vibration → Vibration | Anchor. Preferensi umpan balik perangkat. |
| `devices.notifications` | Perangkat & Tampilan → Notifikasi & Pengingat / Devices & Appearance → Notifications & Reminders | Rute. Sakelar inventaris/supplier. Akses lain melalui Jadwal supplier → Peringatan. |
| `devices.lan` | Perangkat & Tampilan → Host LAN / Devices & Appearance → LAN host | Rute · V55+. Host dan pairing lokal. Akses lain melalui Koneksi Gudang LAN. |

## Data & Keamanan

| ID | Jalur ID / EN | Tujuan, syarat dan sumber |
| --- | --- | --- |
| `backup.android` | Data & Keamanan → Backup & Google Drive / Data & Security → Backup & Google Drive | Rute · Android. Kebijakan cadangan, akun dan keystore. Akses lain melalui Pemulihan penyiapan dan jadwal di beranda. |
| `backup.drive.restore` | Data & Keamanan → Backup & Google Drive → Arsip Drive akun tujuan / Data & Security → Backup & Google Drive → Destination account Drive archives | Anchor · Android. Bagian arsip bila terhubung, panel akun dengan prasyarat bila terputus. Akses lain melalui Pemulihan penyiapan dan jadwal di beranda. |
| `backup.safe` | Data & Keamanan → Backup & Google Drive → Backup Aman / Data & Security → Backup & Google Drive → Safe Backup | Anchor · Android. Kebijakan cadangan, akun dan keystore. Akses lain melalui Pemulihan penyiapan dan jadwal di beranda. |
| `backup.simple` | Data & Keamanan → Backup & Google Drive → Backup Sederhana / Data & Security → Backup & Google Drive → Simple Backup | Anchor · Android. Kebijakan cadangan, akun dan keystore. Akses lain melalui Pemulihan penyiapan dan jadwal di beranda. |
| `backup.local` | Data & Keamanan → Backup & Google Drive → Backup lokal terenkripsi / Data & Security → Backup & Google Drive → Encrypted local backups | Anchor · Android. Kebijakan cadangan, akun dan keystore. Akses lain melalui Pemulihan penyiapan dan jadwal di beranda. |
| `backup.restore` | Data & Keamanan → Backup & Google Drive → Pulihkan dari berkas / Data & Security → Backup & Google Drive → Restore from file | Anchor · Android. Kebijakan cadangan, akun dan keystore. Akses lain melalui Pemulihan penyiapan dan jadwal di beranda. |
| `backup.drive` | Data & Keamanan → Backup & Google Drive → Google Drive opsional / Data & Security → Backup & Google Drive → Optional Google Drive | Anchor · Android. Kebijakan cadangan, akun dan keystore. Akses lain melalui Pemulihan penyiapan dan jadwal di beranda. |
| `backup.drive.automatic` | Data & Keamanan → Backup & Google Drive → Google Drive opsional → Backup Drive otomatis / Data & Security → Backup & Google Drive → Optional Google Drive → Automatic Drive backup | Anchor · Android. Persetujuan Drive. Jika belum terhubung, tampilkan prasyarat pada panel akun. |
| `backup.schedule` | Data & Keamanan → Backup & Google Drive → Jadwal backup otomatis / Data & Security → Backup & Google Drive → Automatic backup schedule | Anchor · Android. Jadwal bila terhubung, panel akun dengan prasyarat bila terputus, atau coba lagi jika pemuatan gagal. Akses lain melalui Pemulihan penyiapan dan jadwal di beranda. |
| `backup.retention` | Data & Keamanan → Backup & Google Drive → Bersihkan cadangan lama / Data & Security → Backup & Google Drive → Clean up old backups | Anchor · Android, V50+. Kebijakan cadangan, akun dan keystore. Akses lain melalui Pemulihan penyiapan dan jadwal di beranda. |
| `backup.recoveryCode` | Data & Keamanan → Backup & Google Drive → Kode Pemulihan Backup / Data & Security → Backup & Google Drive → Backup Recovery Code | Anchor · Android. Kebijakan cadangan, akun dan keystore. Akses lain melalui Pemulihan penyiapan dan jadwal di beranda. |
| `backup.web` | Data & Keamanan → Cadangan ruang uji web / Data & Security → Web workspace backup | Rute · Web. Cadangan workspace. Akses lain melalui Pemulihan saat penyiapan. |
| `backup.web.restore` | Data & Keamanan → Cadangan ruang uji web → Pulihkan cadangan web / Data & Security → Web workspace backup → Restore web backup | Anchor · Web. Cadangan workspace. Akses lain melalui Pemulihan saat penyiapan. |
| `security.owner` | Data & Keamanan → Keamanan pengelolaan / Data & Security → Management security | Rute. Kebijakan sesi dan autentikasi. |
| `security.unblock.warehouse` | Data & Keamanan → Keamanan pengelolaan → Buka blokir percobaan PIN Gudang / Data & Security → Management security → Unblock Warehouse PIN attempts | Anchor. Kebijakan sesi dan autentikasi. |
| `security.unblock.cashier` | Data & Keamanan → Keamanan pengelolaan → Buka blokir percobaan PIN Kasir / Data & Security → Management security → Unblock Cashier PIN attempts | Anchor. Kebijakan sesi dan autentikasi. |
| `security.owner.pinSetup` | Data & Keamanan → Keamanan pengelolaan → PIN pemilik / Data & Security → Management security → Owner PIN | Anchor. Mode lokal membuka akses ke tombol penyiapan PIN. Mode PIN menampilkan pengelolaan PIN yang tersedia. Pencarian tidak mengubah mode. |
| `security.session` | Data & Keamanan → Keamanan pengelolaan → Kebijakan sesi pengelolaan / Data & Security → Management security → Management session policy | Anchor. Kebijakan sesi dan autentikasi. |
| `security.biometric` | Data & Keamanan → Keamanan pengelolaan → Gunakan biometrik kuat / Data & Security → Management security → Use strong biometrics | Anchor · Android. Kebijakan sesi dan autentikasi. |
| `security.cashier` | Data & Keamanan → Keamanan pengelolaan → Kunci kasir opsional / Data & Security → Management security → Optional cashier lock | Rute · V55+. Kunci dan PIN kasir. |
| `security.cashier.source` | Data & Keamanan → Keamanan pengelolaan → Kunci kasir opsional → PIN untuk membuka Kasir / Data & Security → Management security → Optional cashier lock → PIN used to unlock Cashier | Anchor · V55+. Sumber PIN nonaktif saat kunci kasir masih OFF, dengan prasyarat. |
| `security.pin` | Data & Keamanan → Ubah PIN / perbarui kode pemulihan / Data & Security → Change PIN or renew recovery code | Rute. Kredensial Pemilik. Hasil pencarian tersedia pada sesi yang memakai PIN. |

## Baris tersendiri

| ID | Jalur ID / EN | Tujuan, syarat dan sumber |
| --- | --- | --- |
| `app.about` | Tentang SkyBee / About SkyBee | Rute. Versi build. |
| `app.danger` | Zona bahaya / Danger zone | Rute · Android, istilah eksplisit. Layanan reset. |
