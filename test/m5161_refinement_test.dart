import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/backup/application/backup_validation.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/stocktake_draft.dart';
import 'package:kasir_app/features/inventory/presentation/stock_cause_review_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m5161_refinement_fixture.dart';
import 'support/m5161_integrity_fixture.dart';
import 'support/m515_correction_fixture.dart';
import 'support/m5153_business_report_fixture.dart';
import 'support/m515_finance_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  test(
    'tax prefixes, actual overpayment and collective posting reconcile',
    () async {
      var now = DateTime.utc(2026, 1, 1);
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      await exerciseTaxRefinement(
        AppServices(
          db,
          clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
        ),
        (value) => now = value,
        measureLoad: true,
        challengeBatchArchive: true,
      );
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
  test(
    'populated V83 close, stock decisions and tax history stay authentic on V84',
    () async {
      final directory = await Directory.systemTemp.createTemp('skybee_v83_v84');
      addTearDown(() => directory.delete(recursive: true));
      final path = '${directory.path}/workspace.db';
      var now = DateTime.utc(2026, 12, 23);
      final clock = StoreClock(now: () => now, elapsedMilliseconds: () => 0);
      final original = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: path,
        schemaVersion: 83,
      );
      late String close;
      late List<Map<String, Object?>> legacyTax;
      try {
        close = await exerciseBusinessIntegrity(
          AppServices(original, clock: clock),
          (value) => now = value,
        );
        legacyTax = await original.read(
          (db) => db.query('finance_tax_settlements', orderBy: 'sequence'),
        );
      } finally {
        await original.close();
      }
      final migrated = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: path,
      );
      addTearDown(migrated.close);
      final app = AppServices(migrated, clock: clock);
      await app.management.unlock(correctionPin);
      final overview = await app.finance.businessReport(
        BusinessReport.overview,
        businessPeriod,
      );
      final snapshot = await app.finance.closedBusinessPeriod(overview);
      expect(snapshot?.closeId, close);
      expect(snapshot?.closeBasis, 1);
      expect(
        await migrated.read(
          (db) => db.query('finance_tax_settlements', orderBy: 'sequence'),
        ),
        legacyTax,
      );
      expect(await migrated.read((db) => db.getVersion()), 84);
      await migrated.read(BackupValidation.validateWeb);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
  group('evidence review', () {
    late Directory directory;
    late AppServices app;
    late String operation;
    setUpAll(() async {
      directory = await Directory.systemTemp.createTemp('skybee_stock_review');
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${directory.path}/fixture.db',
      );
      app = AppServices(
        db,
        clock: StoreClock(
          now: () => DateTime.utc(2026, 12, 28, 3),
          elapsedMilliseconds: () => 0,
        ),
      );
      await app.management.configure(
        'Synthetic stock evidence UI',
        correctionPin,
        correctionPin,
      );
      await app.management.unlock(correctionPin);
      final item = await app.inventory.create(
        ProductInput(name: 'Synthetic item', sellingPrice: financeMoney(40000)),
        initialQuantity: 10,
        unitCost: CostAmount.fromMoney(financeMoney(15000)),
      );
      await app.inventory.adjust(
        item,
        8,
        operationKey: correctionId(),
        reason: 'Synthetic loss',
        cause: StocktakeCause.damaged,
      );
      operation =
          (await db.read(
                (db) => db.query(
                  'inventory_operations',
                  where: "product_id=? AND kind='adjustment'",
                  whereArgs: [item.value],
                ),
              )).single['id']
              as String;
    });
    tearDownAll(() => directory.delete(recursive: true));
    testWidgets(
      'owner can open evidence review with localized context choices',
      (t) async {
        Future<void> waitFor(Finder finder, {bool Function()? ready}) async {
          final limit = Stopwatch()..start();
          while ((finder.evaluate().isEmpty || ready?.call() == false) &&
              limit.elapsed < const Duration(seconds: 10)) {
            await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)),
            );
            await t.pump(const Duration(milliseconds: 30));
          }
          expect(finder, findsWidgets);
          expect(ready?.call() ?? true, isTrue);
        }

        for (final (language, link, origin, found) in [
          (
            'id',
            'Tautkan bukti perubahan stok',
            'Operasi stok sebelumnya',
            'Asal yang belum terverifikasi tetap belum terselesaikan.',
          ),
          (
            'en',
            'Link evidence for a stock change',
            'Prior stock operation',
            'An unverified origin remains unresolved.',
          ),
        ]) {
          await t.pumpWidget(
            MultiProvider(
              providers: [
                Provider.value(value: app),
                ChangeNotifierProvider(
                  create: (_) => ManagementSessionProvider(app.management),
                ),
              ],
              child: MaterialApp(
                key: ValueKey(language),
                locale: Locale(language),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: StockCauseReviewScreen(operation: EntityId(operation)),
              ),
            ),
          );
          await waitFor(find.text(link));
          await t.tap(find.text(link).first);
          await waitFor(
            find.text(origin),
            ready: () =>
                find.byType(LinearProgressIndicator).evaluate().isEmpty,
          );
          expect(find.textContaining(found), findsNothing);
        }
        await t.pumpWidget(const SizedBox.shrink());
        var closed = false;
        final closing = app.database.close().then((_) => closed = true);
        await waitFor(find.byType(SizedBox), ready: () => closed);
        await closing;
      },
    );
  });
}
