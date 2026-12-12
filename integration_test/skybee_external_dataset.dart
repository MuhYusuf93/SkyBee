import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_pieces.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/product_group.dart';
import 'package:kasir_app/features/inventory/domain/stock_input.dart';
import 'package:kasir_app/features/members/domain/member_models.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_feature_policy.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/features/suppliers/application/supplier_service.dart';
import 'package:kasir_app/features/suppliers/domain/supplier_credit.dart';
import 'package:kasir_app/features/suppliers/domain/supplier_invoice.dart';
import 'package:kasir_app/features/suppliers/domain/supplier_return_preparation.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

const _pin = '1842';
const _store = 'SkyBee Pasar Nusantara DEMO';
const _catalogue = <(String, List<String>)>[
  (
    'Sembako',
    [
      'Beras pandan wangi',
      'Minyak goreng sawit',
      'Gula pasir kristal',
      'Tepung terigu protein sedang',
      'Garam laut halus',
      'Telur ayam negeri',
    ],
  ),
  (
    'Mi dan pasta',
    [
      'Indomie Goreng',
      'Mi kuah kari ayam',
      'Bihun beras',
      'Spageti gandum durum',
      'Makaroni siku',
      'Kwetiau kering',
    ],
  ),
  (
    'Air minum',
    [
      'Aqua',
      'Air mineral pegunungan',
      'Air mineral botol kaca',
      'Air demineralisasi',
      'Air soda tawar',
      'Air kelapa muda',
    ],
  ),
  (
    'Teh dan kopi',
    [
      'Kopi bubuk robusta',
      'Kopi arabika Gayo sangrai medium',
      'Kopi susu gula aren',
      'Teh melati celup',
      'Teh hijau bubuk',
      'Teh hitam serai',
    ],
  ),
  (
    'Susu',
    [
      'Susu UHT full cream',
      'Susu UHT cokelat',
      'Susu kedelai',
      'Susu bubuk vanila',
      'Yoghurt stroberi',
      'Krimer kental manis',
    ],
  ),
  (
    'Biskuit dan camilan',
    [
      'Biskuit kelapa',
      'Keripik singkong balado',
      'Wafer cokelat',
      'Kacang panggang madu',
      'Pisang sale',
      'Roti gandum panggang',
    ],
  ),
  (
    'Bumbu',
    [
      'Kecap manis',
      'Saus sambal bawang',
      'Bumbu rendang',
      'Kaldu jamur',
      'Merica putih bubuk',
      'Santan kelapa',
    ],
  ),
  (
    'Minuman',
    [
      'Jus jambu merah',
      'Sirup cocopandan',
      'Cokelat malt bubuk',
      'Minuman isotonik jeruk',
      'Sari kacang hijau',
      'Minuman jahe merah',
    ],
  ),
  (
    'Pakaian',
    [
      'Kaos',
      'Kemeja flanel',
      'Celana jogger',
      'Jaket katun',
      'Kaos kaki olahraga',
      'Polo pique',
    ],
  ),
  (
    'Aksesori pakaian',
    [
      'Topi kanvas',
      'Ikat pinggang anyam',
      'Hijab segi empat',
      'Tas selempang',
      'Dompet kartu',
      'Sarung tangan rajut',
    ],
  ),
  (
    'Elektronik',
    [
      'Kabel USB-C',
      'Adaptor pengisi daya',
      'Tetikus nirkabel',
      'Keyboard mekanis',
      'Kabel HDMI',
      'Speaker portabel',
    ],
  ),
  (
    'Lampu',
    [
      'Lampu LED',
      'Bohlam filamen',
      'Lampu meja lipat',
      'Lampu darurat isi ulang',
      'Lampu sorot taman',
      'Lampu tidur sensor cahaya',
    ],
  ),
  (
    'Alat listrik',
    [
      'Stopkontak dinding',
      'Sakelar tunggal',
      'Kabel listrik NYM',
      'Steker siku',
      'Isolasi listrik',
      'Terminal kabel',
    ],
  ),
  (
    'Alat tulis',
    [
      'Pulpen tinta gel',
      'Pensil mekanik',
      'Buku tulis kotak',
      'Spidol papan tulis',
      'Penggaris aluminium',
      'Penghapus putih',
    ],
  ),
  (
    'Peralatan kantor',
    [
      'Map arsip',
      'Kertas fotokopi A4',
      'Klip binder',
      'Stempel tanggal',
      'Stapler meja',
      'Label harga perekat',
    ],
  ),
  (
    'Perlengkapan rumah',
    [
      'Sapu serat sintetis',
      'Lap mikrofiber',
      'Keranjang pakaian',
      'Keset karet',
      'Gantungan baju',
      'Ember serbaguna',
    ],
  ),
  (
    'Dapur',
    [
      'Kotak makan kedap udara',
      'Panci baja nirkarat',
      'Pisau dapur',
      'Talenan bambu',
      'Sendok takar',
      'Saringan teh',
    ],
  ),
  (
    'Kebersihan',
    [
      'Deterjen cair',
      'Cairan pencuci piring',
      'Pembersih lantai',
      'Spons serbaguna',
      'Sabun tangan',
      'Tisu gulung',
    ],
  ),
  (
    'Perawatan diri',
    [
      'Sampo lidah buaya',
      'Sabun batang',
      'Pasta gigi mint',
      'Sikat gigi lembut',
      'Pelembap tubuh',
      'Kapas wajah',
    ],
  ),
  (
    'Suku cadang motor',
    [
      'Busi motor',
      'Filter udara motor',
      'Kampas rem cakram',
      'Kabel gas motor',
      'Seal oli',
      'Bantalan roda',
    ],
  ),
  (
    'Perawatan kendaraan',
    [
      'Oli transmisi',
      'Pembersih rantai',
      'Sampo kendaraan',
      'Lap kanebo',
      'Pelumas serbaguna',
      'Cairan radiator',
    ],
  ),
  (
    'Peralatan',
    [
      'Obeng plus',
      'Tang kombinasi',
      'Meteran gulung',
      'Kunci pas',
      'Mata bor baja',
      'Kunci sok',
    ],
  ),
  (
    'Hobi',
    [
      'Benang katun',
      'Cat akrilik',
      'Kuas lukis',
      'Kertas origami',
      'Lem kerajinan',
      'Pita kain',
    ],
  ),
  (
    'Taman',
    [
      'Sarung tangan taman',
      'Pot tanaman',
      'Sekop tangan',
      'Selang taman',
      'Label bibit',
      'Semprotan tanaman',
    ],
  ),
  (
    'Perlengkapan toko',
    [
      'Kantong kertas',
      'Lakban bening',
      'Segel karton',
      'Gulung struk termal',
      'Plastik pembungkus',
      'Tali rafia',
    ],
  ),
];

Money _money(int value) => Money(value, 'IDR', 0);
CostAmount _cost(int value) => CostAmount.fromMoney(_money(value));

/// Uses an Android fixture to create a portable encrypted archive. The
/// external release never compiles this entrypoint or the fixture launcher.
Future<void> main() async {
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_EXTERNAL_DATASET')) {
    throw StateError('External dataset requires an isolated fixture');
  }
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(home: Scaffold(body: Text('Fixture data sintetis'))),
  );
  await WidgetsBinding.instance.endOfFrame;
  final databases = Directory(await getDatabasesPath());
  final cache = Directory('${databases.parent.path}/cache');
  final status = File('${cache.path}/external-dataset-status.json');
  var phase = 'isolasi';
  Future<void> progress(String name) async {
    phase = name;
    await status.writeAsString(jsonEncode({'phase': phase}), flush: true);
  }

  final nonce = DateTime.now().millisecondsSinceEpoch;
  final root = await Directory(
    '${databases.path}/external-dataset-$nonce',
  ).create();
  final platform = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
  DatabaseCoordinator coordinator(String name) {
    final path = '${root.path}/$name.db';
    return DatabaseCoordinator(
      factory: databaseFactory,
      databasePath: path,
      gate: const AndroidDatabaseGate(),
      encryption: EncryptedDatabase(
        path,
        keyName: 'external-$name',
        platform: platform,
      ),
    );
  }

  final source = coordinator('source');
  final restored = coordinator('restored');
  try {
    final anchor = DateTime.now().toUtc();
    final clock = _DatasetClock(anchor.subtract(const Duration(days: 365)));
    final app = AppServices(source, clock: clock, backupPlatform: platform);
    CalendarDate day([int offset = 0]) => clock.dateAt(
      clock.value.add(Duration(days: offset)).millisecondsSinceEpoch,
      'Asia/Jakarta',
    );
    CalendarDate expiryFromAnchor(int offset) => clock.dateAt(
      anchor.add(Duration(days: offset)).millisecondsSinceEpoch,
      'Asia/Jakarta',
    );

    await progress('profil');
    await app.management.configure(_store, _pin, _pin);
    await app.management.unlock(_pin);
    await app.settings.save(name: _store, zone: 'Asia/Jakarta');
    await app.settings.setLanguage('id');
    final startingPolicy = await app.settings.featurePolicy();
    await app.settings.saveFeaturePolicy(
      StoreFeaturePolicy(
        revision: startingPolicy.revision,
        stockMode: StockMode.partial,
        enforced: true,
      ),
    );
    final preset = StoreProfileValues.defaults(StoreProfileTemplate.custom);
    await app.settings.applyStoreProfile(
      await app.settings.previewStoreProfile(
        template: StoreProfileTemplate.custom,
        changes: preset.copyWith(
          ui: preset.ui.copyWith(
            requirePurchaseCost: false,
            requireInitialStock: false,
          ),
        ),
      ),
    );

    await progress('master');
    final categories = <EntityId>[];
    for (final (name, _) in _catalogue) {
      categories.add(await app.inventory.saveMaster(MasterKind.category, name));
    }
    final suppliers = <EntityId>[];
    const districts = [
      'Merapi',
      'Pesisir',
      'Khatulistiwa',
      'Rimba',
      'Bukit',
      'Bengawan',
      'Samudra',
      'Pelangi',
      'Rajawali',
      'Surya',
    ];
    for (var i = 0; i < 20; i++) {
      final id = await app.inventory.saveMaster(
        MasterKind.supplier,
        '${i.isEven ? 'Distribusi' : 'Grosir'} ${districts[i ~/ 2]} DEMO',
      );
      await app.suppliers.saveTerms(id, 0, allowsCredit: true);
      suppliers.add(id);
    }
    final shelves = <EntityId>[];
    for (var i = 0; i < 30; i++) {
      shelves.add(
        await app.inventory.saveMaster(
          MasterKind.shelf,
          'Rak ${String.fromCharCode(65 + i ~/ 5)}-${i % 5 + 1}',
        ),
      );
    }
    final members = <EntityId>[];
    const first = [
      'Ayu',
      'Bima',
      'Citra',
      'Dewi',
      'Eka',
      'Fajar',
      'Gita',
      'Hadi',
      'Intan',
      'Jati',
    ];
    for (var i = 0; i < 200; i++) {
      members.add(
        (await app.members.create(
          MemberInput(
            name:
                '${first[i % 10]} ${districts[(i ~/ 10) % 10]} DEMO ${i.isOdd ? 'A' : 'B'}${i ~/ 100 + 1}',
            // NANPA reserves 555-0100 through 555-0199 for fictional use.
            phone:
                '+1${i < 100 ? 202 : 212}55501${(i % 100).toString().padLeft(2, '0')}',
            address: i % 3 == 0
                ? 'Blok simulasi ${i % 12 + 1}, alamat sintetis'
                : '',
          ),
        )).id,
      );
    }

    await progress('katalog');
    var sku = 0;
    ProductInput input(int category, String name, {String? alias, int? size}) {
      final index = ++sku;
      final preferred = suppliers[index % suppliers.length];
      final price = 3000 + category * 1100 + index % 13 * 500;
      return ProductInput(
        name: name,
        sku: 'DEMO-${index.toString().padLeft(4, '0')}',
        barcode: '00028${index.toString().padLeft(8, '0')}',
        aliases: alias == null ? const [] : [alias],
        categoryId: categories[category],
        shelfId: shelves[index % shelves.length],
        masterSupplierId: preferred,
        supplierIds: index % 4 == 0
            ? [preferred, suppliers[(index + 1) % suppliers.length]]
            : [preferred],
        sellingPrice: _money(price),
        wholesalePrice: index % 3 == 0 ? _money(price - 500) : null,
        packSize: index % 3 == 0
            ? 12
            : index % 3 == 1
            ? 6
            : null,
        packLabel: index % 3 == 0
            ? 'dus'
            : index % 3 == 1
            ? 'pak'
            : null,
        expiryEnabled: category < 8 && index % 8 == 0,
        warrantyMonths: category >= 10 && category <= 12 ? 12 : null,
        attributes: ProductAttributes(
          sizeMilli: size == null ? null : size * 1000,
          unit: size == null
              ? null
              : (category == 2 || category == 4 || category == 7 ? 'ml' : 'g'),
          note: index % 23 == 0
              ? 'Kemasan eceran dan grosir untuk stok etalase, simpan di tempat kering dan periksa segel sebelum dijual.'
              : null,
        ),
      );
    }

    const finishes = [
      'Reguler',
      'Pilihan',
      'Ekonomis',
      'Premium',
      'Klasik',
      'Ringan',
      'Pro',
      'Seri Studio',
      'Seri Pasar',
      'Seri Toko',
      'Seri Rumah',
      'Seri Usaha',
    ];
    const colors = [
      'Hitam',
      'Putih',
      'Marun',
      'Biru navy',
      'Hijau sage',
      'Abu-abu',
      'Krem',
      'Biru muda',
      'Cokelat',
      'Ungu',
      'Oranye',
      'Kuning',
    ];
    const flavors = [
      'Original',
      'Rendang',
      'Sambal matah',
      'Ayam geprek',
      'Soto',
      'Pedas',
      'Bawang',
      'Keju',
      'Limau',
      'Kari',
      'Lada hitam',
      'Barbeque',
    ];
    for (var category = 0; category < _catalogue.length; category++) {
      final (_, names) = _catalogue[category];
      for (var line = 0; line < names.length; line++) {
        final name = names[line];
        final count = category == 1 && line == 0
            ? 24
            : 3 + (category * 3 + line) % 10;
        final variants = category == 1 && line == 0
            ? flavors
            : category == 8
            ? colors
            : finishes;
        final label = category == 8
            ? 'Warna'
            : category == 11
            ? 'Daya'
            : category == 19
            ? 'Tipe'
            : category == 1
            ? 'Rasa'
            : 'Varian';
        final rows = <GroupedProductInput>[];
        for (var j = 0; j < count; j++) {
          final variant = category == 11
              ? '${3 + j * 2} W'
              : category == 19
              ? 'T${10 + j}'
              : variants[j % variants.length];
          final size = category < 8
              ? [250, 500, 750, 1000][(category + j ~/ 4) % 4]
              : null;
          final product = input(
            category,
            '$name $variant${size == null ? '' : ' $size ${category == 2 || category == 4 || category == 7 ? 'ml' : 'g'}'}',
            alias: category == 1 && line == 0 && j == 0
                ? 'mi goreng unggulan'
                : null,
            size: size,
          );
          rows.add(
            GroupedProductInput(
              product,
              initialQuantity: 180 + (sku % 4) * 15,
              unitCost: _cost(900 + (sku % 12) * 200),
              expiry: product.expiryEnabled
                  ? expiryFromAnchor(sku.isEven ? 90 : 5)
                  : null,
              choice: ProductGroupChoice(
                variant: variant,
                distinction: j >= 12 ? 'Paket pilihan' : null,
              ),
            ),
          );
        }
        await app.inventory.createProductGroup(
          draftId: EntityId(const Uuid().v4()),
          name: name,
          attributeLabel: label,
          products: rows,
          searchAliases: category == 1 && line == 0
              ? ['mie goreng indomi']
              : const [],
        );
      }
    }
    while (sku < 1500) {
      final category = sku % _catalogue.length;
      final (_, examples) = _catalogue[category];
      final edition = sku ~/ _catalogue.length;
      final tracked = sku % 17 != 0;
      final quantity = !tracked || sku % 11 == 0
          ? 0
          : sku % 13 == 0
          ? 2
          : 185;
      final product = input(
        category,
        '${examples[edition % 6]} â€” ${finishes[edition % 12]} seri ${edition - 40}',
        size: category < 8 ? 400 : null,
      );
      final expires = product.expiryEnabled;
      final id = await app.inventory.create(
        product,
        stockTracking: tracked,
        initialQuantity: quantity,
        unitCost: quantity > 0 ? _cost(1700) : null,
        referenceCost: tracked ? null : _cost(1700),
        expiry: quantity > 0 && expires
            ? expiryFromAnchor(sku % 5 == 0 ? -7 : 7)
            : null,
      );
      if (tracked && quantity == 0 && sku % 3 == 0) {
        await app.inventory.archive(
          id,
          (await app.inventory.detail(id)).revision,
        );
      } else if (quantity > 5 && expires && sku % 5 == 0) {
        await app.inventory.receive(
          id,
          16,
          _cost(1900),
          expiry: expiryFromAnchor(90),
          supplierId: suppliers[0],
          operationKey: 'demo-mixed-$sku',
        );
      }
    }
    final pool = await source.read(
      (db) async => (await db.rawQuery(
        'SELECT id FROM products WHERE is_deleted=0 AND stock_tracking_enabled=1 AND expiry_enabled=0 AND stock_quantity>=180 ORDER BY sku',
      )).map((r) => EntityId(r['id'] as String)).toList(),
    );
    if (pool.length < 500) throw StateError('Katalog transaksi tidak cukup');

    await progress('penerimaan');
    clock.value = anchor.subtract(const Duration(days: 360));
    final receipts = <(EntityId, EntityId)>[];
    for (var i = 0; i < 300; i++) {
      final product = pool[i];
      final supplier = suppliers[i % suppliers.length];
      var draft = await app.inventory.createReceiptDraft(supplierId: supplier);
      draft = await app.inventory.addReceiptDraftProduct(
        draft.id,
        draft.revision,
        product,
      );
      final minor = 1000 + i % 17 * 150;
      draft = await app.inventory.updateReceiptDraftLine(
        draft.id,
        draft.revision,
        draft.lines.single.id,
        input: StockInput(25 + i % 8),
        cost: _cost(minor),
      );
      if (i >= 290) continue;
      final terms = i % 19 == 0
          ? SupplierInvoiceTerms.cash
          : SupplierInvoiceTerms.credit;
      final bill = i < 100
          ? SupplierInvoiceInput(
              invoiceDate: day(),
              dueDate: terms == SupplierInvoiceTerms.credit
                  ? day(30 + i % 3 * 15)
                  : null,
              terms: terms,
              number: 'DEMO-F${i + 101}',
            )
          : null;
      final receipt = await app.inventory.confirmReceiptDraft(
        draft.id,
        draft.revision,
        billing: bill,
      );
      receipts.add((product, receipt));
      if (bill != null && i % 4 != 0) {
        final invoice = await app.suppliers.invoiceForReceipt(receipt);
        if (invoice == null) throw StateError('Tagihan tidak terbentuk');
        await app.suppliers.payInvoice(
          invoice.id,
          invoice.revision,
          SupplierPaymentInput(
            amount: _money(
              i % 4 == 1 ? invoice.remaining ~/ 2 : invoice.remaining,
            ),
            date: day(),
            source: SupplierPaymentSource.bank,
          ),
          operationKey: 'demo-supplier-pay-$i',
        );
      }
    }

    await progress('retur pemasok');
    for (var i = 0; i < 50; i++) {
      // Receipts without an invoice can produce a refundable credit.
      // Linked unpaid invoices consume the approved credit first.
      final (_, receipt) = receipts[i % 8 == 0 ? i + 100 : i];
      final item = (await app.inventory.supplierReturnSources(
        receipt,
      )).items.first;
      var draft = await app.inventory.createSupplierReturnDraft(receipt);
      draft = await app.inventory.addSupplierReturnLine(
        draft.id,
        draft.revision,
        EntityId(item['receipt_item_id'] as String),
        quantity: 2 + i % 3,
      );
      if (i % 5 == 0) continue;
      final posted = await app.inventory.confirmSupplierReturn(
        draft.id,
        draft.revision,
        reason: 'DEMO kemasan rusak saat diterima',
        operationKey: 'demo-vendor-return-$i',
      );
      if (i % 4 == 0) {
        final quote = await app.suppliers.creditApprovalQuote(posted.id);
        final credit = await app.suppliers.approveReturnCredit(
          posted.id,
          SupplierCreditApprovalInput(
            amount: _money(1800),
            date: day(),
            reason: 'DEMO persetujuan nota kredit',
            invoice: quote.invoice?.id,
            invoiceRevision: quote.invoice?.revision,
          ),
          operationKey: 'demo-vendor-credit-$i',
        );
        if (i % 8 == 0) {
          await app.suppliers.refundCredit(
            credit.id,
            credit.revision,
            SupplierCreditRefundInput(
              amount: _money(1000),
              date: day(),
              destination: SupplierPaymentSource.bank,
            ),
            operationKey: 'demo-vendor-refund-$i',
          );
        }
      }
    }
    for (var i = 0; i < 30; i++) {
      await app.promotions.save(
        product: pool[i + 90],
        name: 'Paket Hemat ${i + 1}',
        minimum: 2 + i % 2,
        basisPoints: 500 + i % 4 * 125,
        active: i % 7 != 0,
      );
    }

    await progress('penjualan');
    final cashCurrency = CurrencyPolicy.forCode('IDR');
    final rounding = await app.cashRounding.forOwner();
    var saleIndex = 0;
    final quarantined = <EntityId>{};
    for (var period = 0; period < 90; period++) {
      if (period % 15 == 0) await progress('penjualan $saleIndex');
      clock.value = anchor.subtract(Duration(days: (89 - period) * 4));
      for (var j = 0; j < (period < 50 ? 56 : 55); j++) {
        final i = saleIndex++;
        var draft = await app.cart.open();
        final id = pool[(i * 13 + period * 7) % pool.length];
        draft = await app.cart.add(draft.id, id);
        final quantity = i % 3 + 1;
        if (quantity > 1) {
          draft = await app.cart.quantity(draft.id, id, quantity);
        }
        final total = draft.total.amountMinor;
        final mode = i % 11 == 3
            ? PaymentMode.debt
            : i % 11 == 4
            ? PaymentMode.partial
            : PaymentMode.paid;
        final type = i % 11;
        final nonCashAmount = mode != PaymentMode.paid
            ? 0
            : switch (type) {
                1 || 2 => total,
                5 => total ~/ 2,
                _ => 0,
              };
        final tender = mode == PaymentMode.debt
            ? 0
            : mode == PaymentMode.partial
            ? total ~/ 2
            : total - nonCashAmount;
        final nonCash = nonCashAmount == 0
            ? null
            : NonCashTender(
                type == 2 ? NonCashMethod.transfer : NonCashMethod.qris,
                _money(nonCashAmount),
              ).confirm(
                draft.id,
                draft.revision,
                total,
                total,
                rounding.revision,
              );
        final customer = CustomerChoice(id: members[(i * 13 + period) % 175]);
        final sale = await app.checkout.submit(
          draft.id,
          draft.revision,
          CheckoutInput(
            mode: mode,
            // The production settlement contract also uses an explicit zero
            // tender for all-QRIS, all-transfer and full kasbon.
            cash: true,
            tender: _money(tender),
            tenderRaw: '$tender',
            nonCash: nonCash,
            customer: customer,
            memberIntent: true,
          ),
        );
        await app.cart.next(draft.id);
        if (i % 50 == 0) {
          final line = (await app.saleReturns.lookup(sale.number)).items.single;
          if (i % 100 != 0) quarantined.add(id);
          final preview = await app.saleReturns.preview(sale.id, [
            SaleReturnSelection(
              line.id,
              i.isEven && (i ~/ 50).isEven ? 1 : quantity,
              i % 100 == 0
                  ? SaleReturnCondition.good
                  : SaleReturnCondition.quarantine,
            ),
          ]);
          if (preview.requiresOwner) {
            await app.management.reauthenticate(_pin, 'saleReturnOverride');
          }
          final claim = preview.requiresOwner
              ? app.management.claimFresh('saleReturnOverride')
              : null;
          try {
            await app.saleReturns.post(
              preview,
              operationKey: 'demo-sale-return-$i',
              reason: i % 100 == 0
                  ? 'DEMO pengembalian barang'
                  : 'DEMO cacat dan pemeriksaan garansi',
              ownerProof: claim,
            );
          } finally {
            if (claim != null) app.management.releaseClaim(claim);
          }
        }
      }
      // This shop opened a voluntary drawer session after the earlier
      // sales. Record genuine non-sale movements without inventing tender
      // denominations for past sales that happened outside that session.
      final session = await app.cashDrawer.open(
        operationKey: 'demo-cash-open-$period',
        expected: await app.cashDrawer.context(),
        opening: CashPieces(cashCurrency, {10000: 12, 5000: 10}),
        reason: 'DEMO modal kas',
      );
      await app.cashDrawer.journal(
        session: session,
        operationKey: const Uuid().v4(),
        pieces: CashPieces(cashCurrency, {5000: 2}),
        incoming: true,
        reason: 'DEMO tambahan kas',
      );
      await app.cashDrawer.journal(
        session: session,
        operationKey: const Uuid().v4(),
        pieces: CashPieces(cashCurrency, {5000: 1}),
        incoming: false,
        reason: 'DEMO biaya kebersihan',
      );

      if (period < 89) {
        final balance = (await app.cashDrawer.context()).session!.balance;
        final observed = period % 10 == 0
            ? CashPieces(cashCurrency, {10000: 12, 5000: 12})
            : balance.pieces;
        await app.cashDrawer.close(
          session: session,
          revision: balance.revision,
          operationKey: 'demo-cash-close-$period',
          observed: observed,
          reason: 'DEMO penghitungan fisik penutupan',
        );
      }
    }
    if (saleIndex != 5000) throw StateError('Jumlah penjualan tidak sesuai');

    await progress('penyerahan retur pemasok');
    for (final (i, product) in quarantined.take(8).indexed) {
      final sources = await app.inventory.supplierPreparationSources(
        product,
        SupplierReturnBucket.quarantine,
      );
      final bin = sources.items.first;
      var draft = await app.inventory.createSupplierReturnPreparation(
        suppliers[i],
      );
      draft = await app.inventory.reserveSupplierPreparationSource(
        draft.id,
        draft.revision,
        bin.bucket,
        bin.id,
        1,
      );
      if (i.isEven) {
        await app.inventory.dispatchSupplierReturnPreparation(
          draft.id,
          draft.revision,
          {draft.lines.single.id: 1},
          operationKey: 'demo-handover-$i',
          creditClaim: _money(1500),
        );
      }
    }

    await progress('stok opname');
    for (var i = 0; i < 20; i++) {
      var draft = await app.inventory.createStocktake();
      draft = await app.inventory.includeStocktakeProduct(
        draft.id,
        draft.revision,
        pool[330 + i],
      );
      final observations = (await app.inventory.stocktakeObservations(
        draft.lines.single.id,
      )).items;
      for (final row in observations) {
        draft = await app.inventory.setStocktakeCount(
          draft.id,
          draft.revision,
          row.id,
          StockInput(
            (row.baselineQuantity - (i % 3 == 0 ? 1 : 0)).clamp(
              0,
              row.baselineQuantity,
            ),
          ),
        );
      }
      if (i % 4 != 0) {
        await app.inventory.confirmStocktake(
          draft.id,
          draft.revision,
          reason: 'DEMO opname akhir bulan',
        );
      }
    }

    await progress('integritas dan ekspor');
    final counts = await _validate(app);
    const expected = {
      'products': 1500,
      'product_groups': 150,
      'categories': 25,
      'suppliers': 20,
      'shelves': 30,
      'customers': 200,
      'sale_transactions': 5000,
      'receipt_drafts': 300,
      'sale_returns': 100,
      'supplier_return_drafts': 50,
      'supplier_invoices': 100,
      'quantity_promotions': 30,
      'cash_drawer_sessions': 90,
      'stocktake_drafts': 20,
    };
    for (final entry in expected.entries) {
      if (counts[entry.key] != entry.value) {
        throw StateError(
          'Jumlah tidak cocok pada ${entry.key}: ${counts[entry.key]}',
        );
      }
    }
    final code = BackupService.newRecoveryCode();
    final exported = await app.backups.create(code: code);
    if (exported.manifest.schema != Schema.version) {
      throw StateError('Versi arsip tidak cocok');
    }

    await progress('pemulihan portabel');
    final target = AppServices(restored, backupPlatform: platform);
    final inspection = await target.backups.inspectBeforeSetup(
      exported.file,
      code,
    );
    await target.backups.restoreBeforeSetup(inspection, confirmed: true);
    await restored.close();
    final reopened = coordinator('restored');
    try {
      final verify = AppServices(reopened, backupPlatform: platform);
      await verify.management.unlock(_pin);
      if (jsonEncode(await _validate(verify)) != jsonEncode(counts) ||
          reopened.encryption!.key == source.encryption!.key) {
        throw StateError('Fakta pemulihan atau pemisahan enkripsi gagal');
      }
    } finally {
      await reopened.close();
    }
    await exported.file.copy(
      '${cache.path}/SkyBee-Pasar-Nusantara-DEMO.kasirbackup',
    );
    await File(
      '${cache.path}/external-demo-recovery.txt',
    ).writeAsString(code, flush: true);
    await status.writeAsString(
      jsonEncode({
        'phase': 'PASS',
        'schema': Schema.version,
        'version': exported.manifest.values['appVersion'],
        'cipher': 'SQLCipher',
        'integrity': 'ok',
        'restoredWithIndependentKey': true,
        'reopened': true,
        'ledger': 'consistent',
        'counts': counts,
      }),
      flush: true,
    );
  } catch (error, stack) {
    await status.writeAsString(
      jsonEncode({
        'phase': phase,
        'error': error.toString(),
        'stack': stack.toString().split('\n').take(8).join('\n'),
      }),
      flush: true,
    );
  } finally {
    await restored.close();
    await source.close();
  }
}

Future<Map<String, int>> _validate(AppServices app) async {
  await app.database.read(DatabaseValidation.integrity);
  await app.database.read(EncryptedDatabase.requireCipher);
  if (!(await app.reports.reconcile()).consistent) {
    throw StateError('Ledger tidak seimbang');
  }
  return app.database.read((db) async {
    if (await db.getVersion() != Schema.version) {
      throw StateError('Skema tidak cocok');
    }
    final queries = <String, String>{
      for (final table in const [
        'products',
        'product_groups',
        'categories',
        'suppliers',
        'shelves',
        'customers',
        'sale_transactions',
        'stock_receipts',
        'receipt_drafts',
        'sale_returns',
        'supplier_returns',
        'supplier_return_drafts',
        'supplier_invoices',
        'quantity_promotions',
        'cash_drawer_sessions',
        'stocktake_drafts',
        'sale_return_refunds',
        'supplier_credits',
        'supplier_credit_refunds',
        'supplier_return_preparations',
        'supplier_return_dispatches',
      ])
        table: 'SELECT COUNT(*) AS n FROM $table',
      'sales_hpp_micros':
          'SELECT COALESCE(SUM(cost_micros),0) AS n FROM sale_transaction_items',
      'inventory_value_micros':
          'SELECT COALESCE(SUM(inventory_value_micros),0) AS n FROM products',
      'archived_products':
          'SELECT COUNT(*) AS n FROM products WHERE is_deleted=1',
      'untracked_products':
          'SELECT COUNT(*) AS n FROM products WHERE stock_tracking_enabled=0',
    };
    return {
      for (final entry in queries.entries)
        entry.key: (await db.rawQuery(entry.value)).single['n'] as int,
    };
  });
}

final class _DatasetClock extends StoreClock {
  _DatasetClock(this.value);
  DateTime value;
  @override
  DateTime get now => value;
  @override
  int get elapsedMilliseconds => 0;
}
