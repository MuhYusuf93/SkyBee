import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/alerts/application/alert_service.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/domain/expiry_handling.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/management/domain/management_role.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_feature_policy.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'm5_alerts_test.dart' show Notifications;
import 'support/database_contract_suite.dart' show fixtureId, productRow;
import 'support/m574_expiry_scenarios.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late Directory root;
  late DatabaseCoordinator db;
  late AppServices app;
  late DateTime at;
  setUp(() async {
    root = await Directory.systemTemp.createTemp('m574_host_');
    at = DateTime.utc(2027, 1, 1, 6);
    db = DatabaseCoordinator(
      factory: databaseFactoryFfi,
      databasePath: '${root.path}/m5_regression_57400001_1.db',
    );
    app = AppServices(db, clock: StoreClock(now: () => at));
    await app.management.configure('Toko Uji', '8417', '8417');
    await app.management.unlock('8417');
  });
  tearDown(() async {
    await db.close();
    await root.delete(recursive: true);
  });

  Future<void> configureExpiry({
    required int days,
    required bool reminders,
  }) async {
    final profile = await app.settings.storeProfile();
    await app.settings.applyStoreProfile(
      await app.settings.previewStoreProfile(changes: profile.values),
      preserveUnrelatedCost: true,
      expiryPreferences: (
        before: await app.settings.expiryPreferences(),
        after: (days: days, reminders: reminders),
      ),
    );
  }

  test(
    'Expiry valuation, rollback, retry, calendar, and OFF preservation',
    () async {
      await verifyExpiryRemoval(app, (instant) => at = instant);
    },
  );

  test(
    'Reminder choices filter upcoming lots and cancel only expiry',
    () async {
      await expiryProduct(app, 'Susu Jendela', 8, 3000, '2027-01-08');
      await app.inventory.create(
        ProductInput(
          name: 'Stok Minimum',
          sellingPrice: Rupiah(4000),
          lowStockEnabled: true,
        ),
        initialQuantity: 0,
      );
      final sink = Notifications();
      final alerts = AlertService(
        db,
        app.management.clock,
        sink,
        access: app.management,
      );
      await alerts.configure(enabled: true);
      expect((await app.settings.expiryPreferences()).days, 5);
      expect(
        (await alerts.nextExpiryEvaluation())?.dateTime,
        DateTime.utc(2027, 1, 1, 17),
      );
      for (final days in [3, 5, 7, 14, 30]) {
        await configureExpiry(days: days, reminders: true);
        final page = await app.inventory.expiryLots(ExpiryWorklist.upcoming);
        expect(page.warningDays, days);
        expect(page.page.items.length, days >= 7 ? 1 : 0);
      }
      await alerts.evaluate();
      final active = await alerts.page();
      final expiryId = active.singleWhere(
        (row) => row['kind'] == 'expiry',
      )['notification_id'];
      final lowId = active.singleWhere(
        (row) => row['kind'] == 'low_stock',
      )['notification_id'];
      await alerts.evaluate();
      expect(sink.shown.where((id) => id == expiryId).length, 1);
      await configureExpiry(days: 30, reminders: false);
      await alerts.evaluate();
      expect((await alerts.page()).length, 2);
      expect(sink.cancelled, contains(expiryId));
      expect(sink.cancelled, isNot(contains(lowId)));
      await setExpiryTracking(app, false);
      expect(await alerts.nextExpiryEvaluation(), isNull);
      await alerts.evaluate();
      expect((await alerts.page()).single['notification_id'], lowId);
      await setExpiryTracking(app, true);
      expect(await app.settings.expiryPreferences(), (
        days: 30,
        reminders: false,
      ));
      await alerts.evaluate();
      expect(sink.shown.where((id) => id == expiryId).length, 1);
      await configureExpiry(days: 7, reminders: true);
      await alerts.evaluate();
      expect(sink.shown.where((id) => id == expiryId).length, 2);
      final resumed = AlertService(
        db,
        app.management.clock,
        sink,
        access: app.management,
      );
      await resumed.evaluate();
      expect(sink.shown.where((id) => id == expiryId).length, 2);
      sink.allowed = false;
      sink.cancelled.clear();
      await resumed.evaluate();
      expect(sink.cancelled, containsAll([expiryId, lowId]));
      expect(sink.shown.where((id) => id == expiryId).length, 2);
      sink.allowed = true;
      await resumed.evaluate();
      expect(sink.shown.where((id) => id == expiryId).length, 3);
      at = DateTime.utc(2027, 1, 8, 6);
      sink.cancelled.clear();
      await resumed.evaluate();
      expect(sink.cancelled, contains(expiryId));
      expect(sink.cancelled, isNot(contains(lowId)));
    },
  );

  test(
    'Unknown and free are distinct, warehouse may post without seeing value',
    () async {
      final policy = await app.settings.featurePolicy();
      await app.settings.saveFeaturePolicy(
        StoreFeaturePolicy(cost: false, revision: policy.revision),
      );
      final unknown = await expiryProduct(
        app,
        'Susu Tanpa Modal',
        2,
        null,
        '2027-01-03',
      );
      final complimentary = await expiryProduct(
        app,
        'Susu Gratis',
        2,
        0,
        '2027-01-03',
        confirmedFree: true,
      );
      await app.inventory.receive(
        unknown,
        1,
        expiryCost(8000),
        expiry: CalendarDate('2027-01-03'),
        operationKey: 'mixed unknown',
      );
      at = DateTime.utc(2027, 1, 2, 18);
      final first = await app.inventory.expiryLots(ExpiryWorklist.expired);
      expect(first.totals!.knownMicros, BigInt.zero);
      expect(first.totals!.unknownProducts, 1);
      final batches = first.page.items.map((lot) => lot.id!).toList();
      final preview = await app.inventory.reviewExpiryRemoval(batches);
      expect(
        preview.lines
            .where((line) => line.lot.productId == unknown)
            .every((line) => line.valueMicros == null),
        isTrue,
      );
      expect(
        preview.lines
            .singleWhere((line) => line.lot.productId == complimentary)
            .valueMicros,
        0,
      );
      final expired = await app.search.scan('Susu-Tanpa-Modal');
      expect(expired.canSell(1), isFalse);

      await app.management.reauthenticate('8417', 'security');
      await app.management.setTaskPattern(
        3,
        warehousePin: '1234',
        confirmation: '1234',
      );
      await app.management.unlock('1234', role: ManagementRole.warehouse);
      expect(
        (await app.inventory.expiryLots(
          ExpiryWorklist.expired,
        )).totals!.knownMicros,
        isNull,
      );
      await expectLater(
        app.settings.expiryPreferences,
        throwsA(isA<AppError>()),
      );
      final warehouse = await app.inventory.reviewExpiryRemoval(batches);
      expect(warehouse.costVisible, isFalse);
      final operation = await app.inventory.removeExpiredLots(
        [
          for (final line in warehouse.lines)
            (batch: line.lot.id!, quantity: line.quantity),
        ],
        proof: warehouse.proof,
        operationKey: 'warehouse waste',
        reason: 'Removed',
        physicalConfirmed: true,
      );
      final history = (await app.inventory.expiryHistory()).items.single;
      expect(history.actor, 'warehouse');
      expect(
        (await app.inventory.expiryHistoryDetail(
          operation,
          collective: true,
        )).costVisible,
        isFalse,
      );
      app.management.lock();
      await expectLater(
        () => app.inventory.expiryHistory(),
        throwsA(isA<AppError>()),
      );
      await app.management.unlock('8417');
      expect((await app.inventory.detail(unknown)).valueMicros, 0);
      expect(
        (await app.inventory.expiryHistoryDetail(
          operation,
          collective: true,
        )).lines.map((line) => line.valueMicros),
        unorderedEquals([null, null, 0]),
      );
    },
  );

  test(
    'Legacy dated lots still drive FEFO and the store calendar while hidden',
    () async {
      final product = await expiryProduct(app, 'SKU FEFO', 3, 8000, null);
      await app.inventory.receive(
        product,
        2,
        expiryCost(8000),
        expiry: CalendarDate('2027-01-03'),
        operationKey: 'expires first',
      );
      await app.inventory.receive(
        product,
        1,
        expiryCost(8000),
        expiry: CalendarDate('2027-01-05'),
        operationKey: 'expires later',
      );
      await db.transaction(
        (sql) => sql.update(
          'products',
          {'expiry_enabled': 0},
          where: 'id=?',
          whereArgs: [product.value],
        ),
      );
      at = DateTime.utc(2027, 1, 2, 17);
      final items = await app.inventory.batches(product);
      expect(items.items, hasLength(3));
      expect((await app.search.scan('SKU-FEFO')).saleable, 4);
      expect((await app.inventory.detail(product)).expired, 2);
      await setExpiryTracking(app, false);
      var cart = await app.cart.open();
      cart = await app.cart.add(cart.id, product);
      await app.checkout.submit(cart.id, cart.revision, const CheckoutInput());
      final batches = (await app.inventory.batches(product)).items;
      expect(
        batches.singleWhere((b) => b.expiry?.iso == '2027-01-03').remaining,
        2,
      );
      expect(
        batches.any((batch) => batch.expiry?.iso == '2027-01-05'),
        isFalse,
      );
      final depleted = (await db.read(
        (sql) => sql.query(
          'stock_batches',
          columns: ['remaining_quantity'],
          where: 'product_id=? AND expiry_date=?',
          whereArgs: [product.value, '2027-01-05'],
        ),
      )).single;
      expect(depleted['remaining_quantity'], 0);
      expect(batches.singleWhere((b) => b.expiry == null).remaining, 3);
      await setExpiryTracking(app, true);
      await expectLater(
        expiryProduct(app, 'Tanggal Toko', 1, 8000, '2027-01-03'),
        throwsA(expiryError('m52DateTomorrow')),
      );
    },
  );

  test(
    'A new supplier reservation invalidates review and finance posts one stock adjustment',
    () async {
      final supplier = await app.inventory.saveMaster(
        MasterKind.supplier,
        'Supplier Uji',
      );
      final product = await expiryProduct(app, 'Stok Retur', 0, null, null);
      final receipt = await app.inventory.receive(
        product,
        5,
        expiryCost(8000),
        supplierId: supplier,
        expiry: CalendarDate('2027-01-03'),
        operationKey: 'receipt basis',
      );
      final receiptItem = EntityId(
        (await db.read(
              (sql) => sql.query(
                'stock_receipt_items',
                columns: ['id'],
                where: 'stock_receipt_id=?',
                whereArgs: [receipt.value],
              ),
            )).single['id']
            as String,
      );
      final opening = await app.finance.previewOpening();
      await app.management.reauthenticate('8417', financePurpose);
      await app.finance.activate(opening, {
        for (final account in opening.accounts) account['id'] as String: 0,
      }, proof: app.management.claimFresh(financePurpose));
      at = DateTime.utc(2027, 1, 3);
      final lot = (await app.inventory.expiryLots(
        ExpiryWorklist.expired,
      )).page.items.single;
      final before = await app.inventory.reviewExpiryRemoval([lot.id!]);
      final draft = await app.inventory.createSupplierReturnDraft(receipt);
      await app.inventory.addSupplierReturnLine(
        draft.id,
        draft.revision,
        receiptItem,
        quantity: 3,
      );
      await expectLater(
        app.inventory.removeExpiredLots(
          [(batch: lot.id!, quantity: 5)],
          proof: before.proof,
          operationKey: 'stale removal',
          reason: 'Barang dipisahkan',
          physicalConfirmed: true,
        ),
        throwsA(expiryError('insufficientBatchQuantity')),
      );
      final review = await app.inventory.reviewExpiryRemoval([lot.id!]);
      expect(review.lines.single.quantity, 2);
      final posted = await app.inventory.removeExpiredLots(
        [(batch: lot.id!, quantity: 2)],
        proof: review.proof,
        operationKey: 'remaining removal',
        reason: 'Barang dipisahkan',
        physicalConfirmed: true,
      );
      final status = await app.inventory.detail(product);
      expect(
        (status.quantity, status.expired, status.saleable, status.held),
        (3, 3, 0, 3),
      );
      expect(status.valueMicros, expiryCost(24000).micros);
      await db.read((sql) async {
        final legs = await sql.rawQuery(
          '''
        SELECT e.kind,l.account_key,l.minor,l.residual
        FROM inventory_operations o
        JOIN stock_history h ON h.inventory_operation_id=o.id
        JOIN finance_entries e ON e.source_id=h.id AND e.kind='stock'
        JOIN finance_lines l ON l.entry_id=e.id
        WHERE o.expiry_removal_id=? ORDER BY l.account_key''',
          [posted.value],
        );
        expect(
          legs.map(
            (row) => [
              row['kind'],
              row['account_key'],
              row['minor'],
              row['residual'],
            ],
          ),
          [
            ['stock', 'inventory', -16000, 0],
            ['stock', 'stockAdjustment', 16000, 0],
          ],
        );
        expect(await sql.query('supplier_returns'), isEmpty);
        expect(await sql.query('sale_transactions'), isEmpty);
        await FinanceValidation.validate(sql);
      });
    },
  );

  test(
    'Indexed date scope, duplicate date pagination and complete summary',
    () async {
      const skuCount = 5000;
      await db.transaction((sql) async {
        for (var start = 0; start < skuCount; start += 250) {
          final batch = sql.batch();
          for (var i = start; i < start + 250; i++) {
            final index = i + 100;
            final sku = productRow(
              index,
              'Barang Uji $i',
              barcode: '574000$index',
            );
            batch.insert('products', {
              ...sku,
              'stock_quantity': 3,
              'expiry_enabled': 1,
              'inventory_value_micros': expiryCost(9000).micros,
            });
            for (var n = 0; n < 3; n++) {
              batch.insert('stock_batches', {
                'id': fixtureId(10000 + i * 3 + n),
                'product_id': sku['id'],
                'received_quantity': 1,
                'remaining_quantity': 1,
                'received_at': n,
                'expiry_date': n == 2 ? '2027-01-10' : '2027-01-03',
              });
            }
          }
          await batch.apply(noResult: true);
        }
      });
      at = DateTime.utc(2027, 1, 3);
      final samples = <int>[];
      for (var n = 0; n < 6; n++) {
        final timer = Stopwatch()..start();
        final page = await app.inventory.expiryLots(ExpiryWorklist.expired);
        samples.add(timer.elapsedMicroseconds);
        expect(page.page.items, hasLength(30));
        expect(page.totals!.batches, 10000);
        expect(page.totals!.products, 5000);
        expect(
          page.totals!.knownMicros,
          BigInt.from(expiryCost(6000).micros) * BigInt.from(skuCount),
        );
        final next = await app.inventory.expiryLots(
          ExpiryWorklist.expired,
          after: page.page.nextCursor,
        );
        expect(next.page.items.first.id, isNot(page.page.items.last.id));
        expect(
          [...page.page.items, ...next.page.items].map((lot) => lot.id).toSet(),
          hasLength(60),
        );
      }
      await db.read((sql) async {
        final plan = await sql.rawQuery(
          '''
        EXPLAIN QUERY PLAN SELECT id FROM stock_batches
        WHERE expiry_date IS NOT NULL AND remaining_quantity>0 AND expiry_date<=?
        ORDER BY expiry_date,id LIMIT 30''',
          ['2027-01-03'],
        );
        expect(
          plan.any(
            (row) =>
                '${row['detail']}'.contains('stock_batches_expiry_worklist'),
          ),
          isTrue,
        );
      });
      // Evidence reports elapsed samples; the milestone sets no new pass threshold.
      debugPrint(
        'M574 5000 SKUs 15000 batches (first page and summary, µs): $samples',
      );
    },
  );
}
