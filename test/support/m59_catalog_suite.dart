import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_document.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_export.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_mapping.dart';
import 'package:kasir_app/features/catalog_transfer/presentation/catalog_transfer_screen.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/printer/application/receipt_pdf.dart';
import 'package:kasir_app/features/settings/domain/store_feature_policy.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

final _failure = throwsA(isA<AppError>());
Uint8List _csv(String text) => Uint8List.fromList(utf8.encode(text));

void m59CatalogDecoders() {
  test('M59 CSV BOM, delimiter, mixed headers and exact identifiers', () {
    final book = CatalogMapping.decode(
      _csv(
        '\ufeffEkspor inventaris\n\nSKU;Nama Barang;Selling price;Extra\n'
        '000197;"Mug ""A""\nbiru";Rp 12.500;"satu;dua"\n',
      ),
    );
    final sheet = book.sheets.single;
    final header = CatalogMapping.header(CatalogData.products, sheet)!;
    final mapping = CatalogMapping.suggest(
      CatalogData.products,
      header,
      sheet.rows.skip(2),
    );
    expect(book.delimiter, ';');
    expect(header.number, 3);
    expect(mapping, {
      0: CatalogField.sku,
      1: CatalogField.name,
      2: CatalogField.price,
    });
    expect(sheet.rows.last.at(0)?.value, '000197');
    expect(sheet.rows.last.at(1)?.value, 'Mug "A"\nbiru');
    expect(sheet.rows.last.at(3)?.value, 'satu;dua');
    expect(CatalogMapping.decode(_csv('SKU\tName\n0001\tTea')).delimiter, '\t');
    expect(
      () => CatalogMapping.decode(Uint8List.fromList([0xff, 0xfe, 0x31])),
      _failure,
    );
    expect(
      () => CatalogMapping.decode(_csv('SKU,Name\n010,"not closed')),
      _failure,
    );
    final ambiguous = CatalogMapping.decode(
      _csv('Name,Code,Price,Qty,Qty\nTea,1,2,3,4'),
    ).sheets.single;
    expect(
      CatalogMapping.suggest(
        CatalogData.products,
        ambiguous.rows.first,
        ambiguous.rows.skip(1),
      ),
      {0: CatalogField.name},
    );
  });

  test(
    'M59 locale values preserve exact money and ambiguous dates require resolution',
    () {
      expect(CatalogValues.spreadsheetNumber('1.25E+4'), '12500');
      expect(CatalogValues.spreadsheetNumber('5.000'), '5');
      expect(CatalogValues.spreadsheetNumber('1.25E-4'), '0.000125');
      expect(() => CatalogValues.spreadsheetNumber('1E+80'), _failure);
      expect(
        CatalogValues.decimal('12,500.00', 0, CatalogNumberStyle.review),
        BigInt.from(12500),
      );
      expect(
        CatalogValues.decimal('12.500', 0, CatalogNumberStyle.indonesian),
        BigInt.from(12500),
      );
      expect(
        CatalogValues.decimal('0.001234', 6, CatalogNumberStyle.english),
        BigInt.from(1234),
      );
      expect(
        () => CatalogValues.decimal('12.000', 0, CatalogNumberStyle.review),
        _failure,
      );
      expect(
        () => CatalogValues.date('03/04/2026', CatalogDateOrder.review),
        _failure,
      );
      expect(
        CatalogValues.date('03/04/2026', CatalogDateOrder.dayFirst).iso,
        '2026-04-03',
      );
      expect(
        CatalogValues.date('2026-04-03', CatalogDateOrder.monthFirst).iso,
        '2026-04-03',
      );
      expect(
        () => CatalogValues.date('2026-02-30', CatalogDateOrder.review),
        throwsFormatException,
      );
      expect(
        () => CatalogMapping.value(
          const CatalogCell('123', kind: CatalogCellKind.number),
          CatalogField.barcode,
          allowCached: false,
          officialCsv: false,
        ),
        _failure,
      );
    },
  );

  test(
    'M59 XLSX typed text, sparse sheets, XML and bounded malformed files',
    () {
      const sample = [
        (
          name: 'Summary',
          rows: <List<String?>>[
            ['Summary'],
          ],
        ),
        (
          name: 'Items',
          rows: <List<String?>>[
            ['Inventory'],
            [],
            ['Name', null, 'SKU'],
            ['=SUM(A1)', null, '00012'],
          ],
        ),
      ];
      final encoded = CatalogFileEncoder.encode(sample, CatalogFileFormat.xlsx);
      final book = CatalogMapping.decode(encoded);
      expect(book.sheets.map((sheet) => sheet.name), ['Summary', 'Items']);
      final row = book.sheets.last.rows.last;
      expect(row.number, 4);
      expect(row.at(0)?.value, '=SUM(A1)');
      expect(row.at(0)?.formula, false);
      expect(row.at(2)?.value, '00012');
      expect(row.at(2)?.kind, CatalogCellKind.text);

      final archive = ZipDecoder().decodeBytes(encoded);
      final item = archive.find('xl/worksheets/sheet2.xml')!;
      final text = utf8.decode(item.content);
      final fixture = Archive();
      for (final file in archive.files) {
        final bytes = file.name == item.name
            ? utf8.encode(
                text.replaceFirst(
                  RegExp(r'<c r="A4"[^>]*>.*?</c>'),
                  '<c r="A4"><f>1+2</f><v>3</v></c>',
                ),
              )
            : file.content;
        fixture.addFile(ArchiveFile.bytes(file.name, bytes));
      }
      final cached = CatalogMapping.decode(
        ZipEncoder().encodeBytes(fixture),
      ).sheets.last.rows.last.at(0)!;
      expect(cached.formula, isTrue);
      expect(
        () => CatalogMapping.value(
          cached,
          CatalogField.price,
          allowCached: false,
          officialCsv: false,
        ),
        _failure,
      );
      expect(
        CatalogMapping.value(
          cached,
          CatalogField.price,
          allowCached: true,
          officialCsv: false,
        ),
        '3',
      );
      final traversal = Archive()
        ..addFile(ArchiveFile.string('../outside.xml', '<xml/>'));
      expect(
        () => CatalogMapping.decode(ZipEncoder().encodeBytes(traversal)),
        _failure,
      );
      expect(
        () => CatalogMapping.decode(Uint8List.sublistView(encoded, 0, 43)),
        _failure,
      );
    },
  );

  test(
    'M59 CSV defuses spreadsheet formulas and preserves legitimate text on reimport',
    () {
      final columns = CatalogData.products.fields;
      final artifact = CatalogFileEncoder.encode([
        (
          name: 'Products',
          rows: [
            [CatalogMapping.marker, ...columns.map((field) => field.en)],
            [
              'products',
              for (final field in columns)
                switch (field) {
                  CatalogField.name => '=2+2',
                  CatalogField.sku => "'0030",
                  _ => null,
                },
            ],
          ],
        ),
      ], CatalogFileFormat.csv);
      final csv = utf8.decode(artifact);
      expect(csv, contains('"\'=2+2"'));
      final rows = CatalogMapping.decode(artifact).sheets.single.rows;
      expect(CatalogMapping.official(CatalogData.products, rows.first), true);
      expect(
        CatalogMapping.value(
          rows.last.at(2),
          CatalogField.name,
          allowCached: false,
          officialCsv: true,
        ),
        '=2+2',
      );
      expect(
        CatalogMapping.value(
          rows.last.at(3),
          CatalogField.sku,
          allowCached: false,
          officialCsv: true,
        ),
        "'0030",
      );
    },
  );
}

void m59CatalogDatabaseSuite(DatabaseFactory factory, {bool widgets = false}) {
  const fixtureTimeout = Timeout(Duration(minutes: 3));
  late Directory fixture;
  late AppServices app;
  final apps = <AppServices>[];

  Future<AppServices> open(int suffix) async {
    final service = AppServices(
      DatabaseCoordinator(
        factory: factory,
        databasePath: '${fixture.path}/m5_regression_59_$suffix.db',
      ),
      clock: StoreClock(now: () => DateTime(2026, 12, 16, 5)),
    );
    apps.add(service);
    await service.management.configure('SYNTHETIC M59', '0001', '0001');
    await service.management.unlock('0001');
    await service.settings.saveFeaturePolicy(
      const StoreFeaturePolicy(
        enforced: true,
        stockMode: StockMode.partial,
        cost: false,
        productGroups: true,
      ),
    );
    return service;
  }

  setUp(() async {
    final parent = Platform.isAndroid
        ? Directory(await factory.getDatabasesPath())
        : Directory.systemTemp;
    await parent.create(recursive: true);
    fixture = await parent.createTemp('skybee_fixture_m59_');
    app = await open(1);
  });

  tearDown(() async {
    for (final service in apps) {
      await service.database.close();
      await factory.deleteDatabase(service.database.databasePath);
    }
    apps.clear();
    await fixture.delete(recursive: true);
  });

  Future<CatalogImportPlan> preview(
    String input, {
    CatalogData data = CatalogData.products,
    CatalogImportOptions options = const CatalogImportOptions(),
    AppServices? service,
  }) {
    final sheet = CatalogMapping.decode(_csv(input)).sheets.single;
    final header = CatalogMapping.header(data, sheet)!;
    return (service ?? app).inventory.previewCatalog(
      data: data,
      sheet: sheet,
      header: header,
      delimited: true,
      mapping: CatalogMapping.suggest(data, header, sheet.rows.skip(1)),
      options: options,
    );
  }

  test(
    'M59 batched snapshot metadata preserves the logical fingerprint',
    () async {
      await app.database.read((db) async {
        final expected = await DatabaseValidation.fingerprint(db);
        expect(
          await DatabaseValidation.fingerprint(db, batchMetadata: true),
          expected,
        );
      });
    },
    timeout: fixtureTimeout,
  );

  test(
    'M59 preview is read-only, opening stock is posted once, and stale plans fail',
    () async {
      const source =
          'Name,SKU,Barcode,Selling price,Opening stock,Purchase cost per base unit\n'
          'Tea,00001,000910,12500,4,8000\n';
      const options = CatalogImportOptions(openingStock: true);
      final before = app.database.revision;
      final original = await preview(source, options: options);
      expect(
        original.count(CatalogDisposition.add),
        1,
        reason: original.rows.single.message,
      );
      expect(app.database.revision, before);
      expect(await app.inventory.lookupCode('000910'), isNull);
      expect(await app.inventory.postCatalog(original), 1);
      await expectLater(
        Future.sync(() => app.inventory.postCatalog(original)),
        _failure,
      );
      final stocked = (await app.inventory.lookupCode('000910'))!;
      expect(stocked.sku, '00001');
      expect(stocked.quantity, 4);
      expect(stocked.valueMicros, 32000000000);
      final recovered = await preview(source, options: options);
      expect(recovered.count(CatalogDisposition.skip), 1);
      expect(recovered.alreadyPosted, 1);
      final stale = await preview('Nama barang,SKU,Harga jual\nSoap,S01,23000');
      await app.database.transaction((_) async {});
      await expectLater(app.inventory.postCatalog(stale), _failure);
      expect(await app.inventory.lookupCode('S01'), isNull);
    },
    timeout: fixtureTimeout,
  );

  test(
    'M59 conflicts and duplicate file identities never merge; cancellation rolls back',
    () async {
      final setup = await preview(
        'Name,SKU,Barcode,Selling price\nSame,A1,AA,1000\nSame,B1,BB,2000',
      );
      expect(await app.inventory.postCatalog(setup), 2);
      final conflict = await preview(
        'Name,SKU,Barcode,Selling price\nSame,A1,BB,1000\nC,C1,CC,2000\nD,CC,D2,3000',
      );
      expect(conflict.count(CatalogDisposition.problem), 3);
      expect(conflict.rows.first.message, 'm59Conflict');
      expect(conflict.rows.last.message, 'm59FileDuplicate');
      final fresh = await preview(
        'Name,SKU,Selling price\nZ,Z1,1000\nY,Y1,2000',
      );
      var active = true;
      final statuses = <CatalogPostingProgress>[];
      await expectLater(
        app.inventory.postCatalog(
          fresh,
          stillOpen: () => active,
          progress: (_) => active = false,
          postingStatus: statuses.add,
        ),
        _failure,
      );
      expect(await app.inventory.lookupCode('Z1'), isNull);
      expect(await app.inventory.lookupCode('Y1'), isNull);
      expect(statuses.map((status) => status.phase), [
        CatalogPostingPhase.waiting,
        CatalogPostingPhase.validating,
        CatalogPostingPhase.writing,
        CatalogPostingPhase.stopped,
      ]);
      expect(statuses.last, (
        phase: CatalogPostingPhase.stopped,
        approved: 2,
        stored: 0,
        failed: 0,
        failedRow: null,
        remaining: 2,
      ));
      expect(await app.inventory.postCatalog(fresh), 2);
      final update = await preview(
        'Name,SKU,Selling price\nOther,A1,3000',
        options: const CatalogImportOptions(updateExisting: true),
      );
      expect(update.count(CatalogDisposition.update), 1);
      await expectLater(
        Future.sync(() => app.inventory.postCatalog(update)),
        _failure,
      );
      expect((await app.inventory.lookupCode('A1'))!.priceMinor, 1000);
    },
    timeout: fixtureTimeout,
  );

  test(
    'M59 committed groups survive checkout and resume without duplicating rows',
    () async {
      final setup = await preview('Name,SKU,Selling price\nExisting,SALE,5000');
      await app.inventory.postCatalog(setup);
      final product = (await app.inventory.lookupCode('SALE'))!;
      var cart = await app.cart.open();
      cart = await app.cart.add(cart.id, product.id);
      const source =
          'Name,SKU,Selling price\nA,ITEM-A,1000\nB,ITEM-B,2000\n'
          'C,ITEM-C,3000\nD,ITEM-D,4000\nE,ITEM-E,5000';
      final plan = await preview(source);
      final receipts = <int>[];
      final statuses = <CatalogPostingProgress>[];
      Future<void>? checkout;
      await expectLater(
        app.inventory.postCatalog(
          plan,
          postingStatus: statuses.add,
          committed: (count) {
            receipts.add(count);
            checkout ??= app.checkout
                .submit(cart.id, cart.revision, const CheckoutInput())
                .then((sale) => expect(sale.total.amountMinor, 5000));
          },
        ),
        _failure,
      );
      await checkout;
      expect(receipts, [2]);
      expect(statuses.last, (
        phase: CatalogPostingPhase.stopped,
        approved: 5,
        stored: 2,
        failed: 0,
        failedRow: null,
        remaining: 3,
      ));
      expect(await app.inventory.lookupCode('ITEM-A'), isNotNull);
      expect(await app.inventory.lookupCode('ITEM-B'), isNotNull);
      expect(await app.inventory.lookupCode('ITEM-C'), isNull);
      final resumed = await preview(source);
      expect(resumed.alreadyPosted, 2);
      expect(resumed.skippedInOpenGroups, 0);
      expect(resumed.count(CatalogDisposition.add), 3);
      expect(
        await app.inventory.postCatalog(resumed, postingStatus: statuses.add),
        3,
      );
      expect(statuses.last, (
        phase: CatalogPostingPhase.finished,
        approved: 3,
        stored: 3,
        failed: 0,
        failedRow: null,
        remaining: 0,
      ));
      expect((await preview(source)).alreadyPosted, 5);
    },
    timeout: fixtureTimeout,
  );

  test(
    'M59 XLSX round-trip across stores links exact master identity and preserves blank cost',
    () async {
      final master = await preview(
        'Name\nDry goods',
        data: CatalogData.categories,
      );
      expect(await app.inventory.postCatalog(master), 1);
      final product = await preview(
        'Name,SKU,Selling price,Category,Notes\nTea,0004,12500,Dry goods,=x',
      );
      expect(await app.inventory.postCatalog(product), 1);
      final other = await open(2);
      final artifact = await app.catalogExport.create(
        CatalogData.products,
        CatalogFileFormat.xlsx,
        'en',
      );
      expect(artifact.name, 'SkyBee-Katalog-products-20261216-050000.xlsx');
      final workbook = CatalogMapping.decode(artifact.bytes);
      for (final (kind, name) in [
        (CatalogData.categories, 'Categories'),
        (CatalogData.products, 'Products'),
      ]) {
        final sheet = workbook.sheets.singleWhere(
          (sheet) => sheet.name == name,
        );
        final header = sheet.rows.first;
        final plan = await other.inventory.previewCatalog(
          data: kind,
          sheet: sheet,
          header: header,
          delimited: false,
          mapping: CatalogMapping.suggest(kind, header, sheet.rows.skip(1)),
          options: const CatalogImportOptions(),
        );
        expect(
          plan.count(CatalogDisposition.add),
          1,
          reason: plan.rows.single.message,
        );
        expect(await other.inventory.postCatalog(plan), 1);
      }
      final copy = (await other.inventory.lookupCode('0004'))!;
      final original = (await app.inventory.lookupCode('0004'))!;
      expect(copy.row['category_id'], original.row['category_id']);
      expect(copy.priceMinor, original.priceMinor);
      expect(copy.referenceCostMicros, isNull);
      expect(copy.attributes.note, '=x');
      expect(copy.stockTracked, false);
    },
    timeout: fixtureTimeout,
  );

  test(
    'M59 Simple CSV round-trip preserves disabled expiry and rejects activation',
    () async {
      await app.settings.applyStoreProfile(
        await app.settings.previewStoreProfile(
          template: StoreProfileTemplate.simple,
        ),
      );
      final input = await preview(
        'Name,SKU,Selling price\nSynthetic Soap,0007,5500',
      );
      expect(await app.inventory.postCatalog(input), 1);
      final other = await open(2);
      await other.settings.applyStoreProfile(
        await other.settings.previewStoreProfile(
          template: StoreProfileTemplate.simple,
        ),
      );
      final csv = await app.catalogExport.create(
        CatalogData.products,
        CatalogFileFormat.csv,
        'id',
      );
      final imported = await preview(utf8.decode(csv.bytes), service: other);
      expect(
        imported.rows.single.disposition,
        CatalogDisposition.add,
        reason: imported.rows.single.message,
      );
      expect(await other.inventory.postCatalog(imported), 1);
      expect((await other.inventory.lookupCode('0007'))!.expiryEnabled, false);
      final incompatible = await preview(
        'Name,SKU,Selling Price,Track expiry\nSynthetic Soap,0008,5500,1',
        service: other,
      );
      expect(incompatible.rows.single.message, 'm59Unsupported');
    },
    timeout: fixtureTimeout,
  );

  test(
    'M59 saved-sale receipts render ID and EN offline without mutating the ledger',
    () async {
      final plan = await preview('Name,SKU,Selling price\nKopi Ü,00017,12500');
      await app.inventory.postCatalog(plan);
      final product = (await app.inventory.lookupCode('00017'))!;
      var cart = await app.cart.open();
      cart = await app.cart.add(cart.id, product.id);
      final sale = await app.checkout.submit(
        cart.id,
        cart.revision,
        const CheckoutInput(),
      );
      final before = app.database.revision;
      final text = await app.digitalReceipts.document(
        sale.id,
        history: false,
        language: 'id',
      );
      final copy = await app.digitalReceipts.document(
        sale.id,
        history: true,
        language: 'en',
      );
      expect(text.text, contains('Sisa kasbon'));
      expect(copy.text, contains('COPY'));
      expect(copy.text, contains('Kopi Ü'));
      expect(copy.text, contains('12,500'));
      expect(copy.text, isNot(contains('COGS')));
      final pdf = await renderReceiptPdf(copy.layout);
      expect(ascii.decode(pdf.take(8).toList()), '%PDF-1.4');
      expect(app.database.revision, before);
      final ledger = await app.database.read(
        (db) => db.query('sale_transactions'),
      );
      expect(ledger.length, 1);
      app.management.lock();
      await expectLater(
        app.digitalReceipts.document(sale.id, history: true, language: 'en'),
        _failure,
      );
    },
    timeout: fixtureTimeout,
  );

  test(
    'M59 all four profiles keep their stock, cost, group and member rules',
    () async {
      for (final template in StoreProfileTemplate.values) {
        final service = await open(10 + template.index);
        await service.settings.applyStoreProfile(
          await service.settings.previewStoreProfile(template: template),
        );
        final profile = await service.settings.storeProfile();
        final requireCost = profile.values.ui.requirePurchaseCost;
        final member = await preview(
          'Name\nSYNTHETIC Member',
          data: CatalogData.members,
          service: service,
        );
        expect(
          member.rows.single.disposition,
          template == StoreProfileTemplate.simple
              ? CatalogDisposition.add
              : CatalogDisposition.problem,
        );
        final product = await preview(
          'Name,SKU,Selling price\nA,0010,10000',
          service: service,
        );
        expect(
          product.rows.single.disposition,
          requireCost ? CatalogDisposition.problem : CatalogDisposition.add,
          reason: template.name,
        );
        if (requireCost) {
          final tracked = await preview(
            'Name,SKU,Selling price,Opening stock,Purchase price\nA,0010,10000,0,800',
            service: service,
            options: const CatalogImportOptions(openingStock: true),
          );
          expect(
            tracked.rows.single.disposition,
            CatalogDisposition.add,
            reason: tracked.rows.single.message,
          );
          await service.inventory.postCatalog(tracked);
          final saved = (await service.inventory.lookupCode('0010'))!;
          expect(saved.quantity, 0);
          expect(saved.stockTracked, true);
          final ref = await service.database.read(
            (db) => db.query('product_purchase_references'),
          );
          expect(ref.single['cost_micros'], 800000000);
        }
        expect(
          (await service.settings.storeProfile()).revision,
          profile.revision,
        );
      }
    },
    timeout: fixtureTimeout,
  );

  if (widgets) {
    test(
      'M59 Android picker suspends the owner before catalog I/O',
      () async {
        final management = app.management;
        final io = app.catalogTransferIo;
        final input = _csv('Name,SKU\nSynthetic,000912\n');
        final artifact = CatalogArtifact(
          'SkyBee-Katalog-fixture.csv',
          CatalogFileFormat.csv,
          input,
        );
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        var nextToken = 0;
        var writes = 0;
        String? pending;
        messenger.setMockMethodCallHandler(KasirPlatform.channel, (call) async {
          switch (call.method) {
            case 'screenSecurityState':
              return {'locked': false, 'interactive': true, 'generation': 0};
            case 'pickCatalogFile':
              management.backgrounded();
              expect(management.isUnlocked, isFalse);
              return input;
            case 'chooseReportExport':
              management.backgrounded();
              expect(management.isUnlocked, isFalse);
              return pending = 'destination-${++nextToken}';
            case 'writeCatalogFile':
              expect(management.isUnlocked, isTrue);
              expect(call.arguments['token'], pending);
              expect(call.arguments['bytes'], input);
              pending = null;
              writes++;
              return true;
            case 'cancelReportExport':
              if (call.arguments['token'] == pending) pending = null;
              return null;
            default:
              return null;
          }
        });
        addTearDown(() {
          messenger.setMockMethodCallHandler(KasirPlatform.channel, null);
        });

        expect(await io.pick(stillOpen: () => true), input);
        await expectLater(management.authorizeCurrent(), _failure);
        await management.unlock('0001');
        final denied = (await io.chooseDestination(
          artifact,
          stillOpen: () => true,
        ))!;
        await expectLater(io.write(denied, stillOpen: () => true), _failure);
        expect(pending, isNull);
        expect(writes, 0);

        await management.unlock('0001');
        final selected = (await io.chooseDestination(
          artifact,
          stillOpen: () => true,
        ))!;
        await management.unlock('0001');
        await io.write(selected, stillOpen: () => true);
        expect(writes, 1);

        final stale = (await io.chooseDestination(
          artifact,
          stillOpen: () => true,
        ))!;
        management.lock();
        await management.unlock('0001');
        await expectLater(io.write(stale, stillOpen: () => true), _failure);
        expect(writes, 1);
        expect(pending, isNull);
      },
      timeout: fixtureTimeout,
    );

    for (final language in ['id', 'en']) {
      testWidgets(
        'M59 $language wizard at 320px and 2x exposes import and templates',
        (tester) async {
          tester.view
            ..physicalSize = const Size(320, 680)
            ..devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                Provider<AppServices>.value(value: app),
                ChangeNotifierProvider(
                  create: (_) => ManagementSessionProvider(app.management),
                ),
              ],
              child: MaterialApp(
                locale: Locale(language),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                theme: ThemeData(
                  brightness: language == 'id'
                      ? Brightness.light
                      : Brightness.dark,
                ),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(2)),
                  child: child!,
                ),
                home: const CatalogTransferScreen(),
              ),
            ),
          );
          expect(find.byKey(const ValueKey('m59-pick')), findsOneWidget);
          await tester.scrollUntilVisible(
            find.text(
              language == 'id'
                  ? 'Unduh template kosong'
                  : 'Download empty template',
            ),
            160,
          );
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        },
      );
    }
  }
}
