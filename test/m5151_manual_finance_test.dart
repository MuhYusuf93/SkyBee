@Timeout(Duration(minutes: 2))
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/cashier/domain/sale_refund_models.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m5151_manual_fixture.dart';
import 'support/m515_correction_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late Directory root;
  late DatabaseCoordinator db;
  final clock = StoreClock(
    now: () => DateTime.utc(2026, 12, 21, 5),
    elapsedMilliseconds: () => 0,
  );
  DatabaseCoordinator open([int version = manualFinanceVersion]) =>
      DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${root.path}/manual.db',
        schemaVersion: version,
      );
  setUp(() async {
    root = await Directory.systemTemp.createTemp('manual_finance_');
  });
  tearDown(() async {
    await db.close();
    await root.delete(recursive: true);
  });

  test(
    'canonical amounts, classification, idempotence, correction and cashier scopes',
    () async {
      db = open();
      await exerciseManualFinance(AppServices(db, clock: clock));
    },
  );

  test(
    'physical drawer uses one existing chronological event without another financial posting',
    () async {
      db = open();
      await exerciseManualDrawer(AppServices(db, clock: clock));
    },
  );

  test(
    'V73 archived drawer residual keeps history and resolves with one verified transfer',
    () async {
      db = open(73);
      final accounts = await seedArchivedResidual(
        AppServices(db, clock: clock),
      );
      await db.close();
      db = open(74);
      final old =
          (await db.read(DatabaseValidation.fingerprint))['tables'] as Map;
      await db.close();
      db = open();
      final current =
          (await db.read(DatabaseValidation.fingerprint))['tables'] as Map;
      expect({for (final key in old.keys) key: current[key]}, old);
      await exerciseArchivedResidual(AppServices(db, clock: clock), accounts);
    },
  );

  test(
    'preset switch and reset preserve category snapshots, revocation and automatic activation',
    () async {
      db = open();
      final app = AppServices(db, clock: clock);
      await app.management.configure(
        'SYNTHETIC POLICY',
        correctionPin,
        correctionPin,
      );
      await app.management.unlock(correctionPin);
      final account = await correctionAccount(app, 'Public drawer', 'drawer');
      await correctionMap(app, account);
      final cutoff = await correctionActivate(app, {account: 0});
      final generation = db.generation;
      for (final (template, expected) in [
        (StoreProfileTemplate.simple, 0),
        (StoreProfileTemplate.growing, 31),
        (StoreProfileTemplate.advanced, 63),
        (StoreProfileTemplate.custom, 63),
      ]) {
        final preview = await app.settings.previewStoreProfile(
          template: template,
        );
        expect(preview.manualFinance?.after, expected);
        await app.settings.applyStoreProfile(preview);
        expect((await app.finance.manualPolicy()).flags, expected);
      }
      await enableManual(app, cashier: 1);
      await app.finance.saveManualCategory(
        generation: generation,
        kind: ManualFinanceKind.income,
        name: 'Workshops',
        archived: false,
      );
      final row = (await app.finance.manualCategories()).singleWhere(
        (row) => row['name'] == 'Workshops',
      );
      final id = row['id'] as String;
      final entry = manualInput(
        ManualFinanceKind.income,
        account,
        category: id,
      );
      await app.finance.postManual(
        entry,
        generation: generation,
        cashier: true,
      );
      await app.finance.saveManualCategory(
        generation: generation,
        kind: ManualFinanceKind.income,
        id: id,
        name: 'Services',
        archived: true,
        revision: 1,
      );
      final before = (await app.finance.manualPolicy());
      await app.finance.saveManualPolicy(
        generation: generation,
        expected: before,
        flags: 0,
        cashierFlags: 0,
        proof: await manualProof(app),
      );
      await expectLater(
        app.finance.postManual(
          manualInput(ManualFinanceKind.income, account),
          generation: generation,
          cashier: true,
        ),
        throwsA(isA<AppError>()),
      );
      final sale = await correctionSale(app, await correctionProduct(app));
      expect(
        (await app.finance.detail(
          'sale:${sale.id.value}',
          generation,
        )).entry['kind'],
        'sale',
      );
      final preview = await app.settings.previewStoreProfile(reset: true);
      await app.settings.applyStoreProfile(preview);
      expect((await app.finance.manualPolicy()).cashierFlags, 0);
      expect((await app.finance.summary()).opening?['cutoff_at'], cutoff);
      final historical = (await app.finance.journal(
        filter: FinanceHistoryFilter(category: id),
      )).entries.single;
      expect(historical['category_name'], 'Workshops');
      expect(
        (await app.finance.manualOptions(
          ManualFinanceKind.income,
        )).categories.map((item) => item['id']),
        isNot(contains(id)),
      );
      await app.finance.saveManualCategory(
        generation: generation,
        kind: ManualFinanceKind.income,
        id: id,
        name: 'Services',
        archived: false,
        revision: 2,
      );
      expect(
        (await app.finance.manualOptions(
          ManualFinanceKind.income,
        )).categories.map((item) => item['id']),
        contains(id),
      );
      await db.read(FinanceValidation.validate);
    },
  );

  test(
    'archive validation requires source, posting legs and audit in both directions',
    () async {
      db = open();
      final app = AppServices(db, clock: clock);
      await app.management.configure(
        'SYNTHETIC CORRUPTION',
        correctionPin,
        correctionPin,
      );
      await app.management.unlock(correctionPin);
      final account = await correctionAccount(app, 'Bank', 'bank');
      await correctionActivate(app, {account: 0});
      await enableManual(app);
      final input = manualInput(ManualFinanceKind.income, account);
      await app.finance.postManual(input, generation: db.generation);
      for (final (names, changes) in [
        (
          [
            'finance_manual_lines_no_delete',
            'finance_manual_postings_no_delete',
          ],
          [
            'DELETE FROM finance_manual_lines',
            'DELETE FROM finance_manual_postings',
          ],
        ),
        (
          ['finance_manual_transactions_no_delete'],
          ['DELETE FROM finance_manual_transactions'],
        ),
        (
          ['finance_manual_lines_no_delete'],
          ["DELETE FROM finance_manual_lines WHERE leg='counterpart'"],
        ),
        (
          ['finance_manual_lines_no_update'],
          ['UPDATE finance_manual_lines SET minor=2*minor'],
        ),
      ]) {
        await expectLater(
          db.transaction((sql) async {
            await sql.execute('PRAGMA defer_foreign_keys=ON');
            final definitions = <String>[];
            for (final name in names) {
              definitions.add(
                (await sql.rawQuery(
                      'SELECT sql FROM sqlite_master WHERE name=?',
                      [name],
                    )).single.values.single
                    as String,
              );
              await sql.execute('DROP TRIGGER $name');
            }
            for (final statement in changes) {
              await sql.execute(statement);
            }
            for (final definition in definitions) {
              await sql.execute(definition);
            }
            await FinanceValidation.validate(sql);
          }),
          throwsFormatException,
        );
      }
      await db.read(FinanceValidation.validate);
    },
  );

  test(
    'known negative archived cash residual is resolved in the opposite direction with stale protection',
    () async {
      db = open(73);
      final legacy = AppServices(db, clock: clock);
      await legacy.management.configure(
        'SYNTHETIC NEGATIVE RESIDUAL',
        correctionPin,
        correctionPin,
      );
      await legacy.management.unlock(correctionPin);
      final item = await correctionProduct(legacy);
      final sale = await correctionSale(legacy, item);
      final archived = await correctionAccount(
        legacy,
        'Original cash drawer',
        'drawer',
      );
      final active = await correctionAccount(
        legacy,
        'Current cash drawer',
        'drawer',
      );
      await correctionMap(legacy, archived);
      await correctionActivate(legacy, {archived: 0, active: 100000});
      final sold = (await legacy.saleReturns.lookup(sale.number)).items.single;
      final preview = await legacy.saleReturns.preview(sale.id, [
        SaleReturnSelection(sold.id, 1, SaleReturnCondition.good),
      ]);
      final returned = await legacy.saleReturns.post(
        preview,
        operationKey: correctionId(),
        reason: 'Historical refund',
      );
      await legacy.saleRefunds.settle(
        returned.id,
        const SaleRefundIntent(SaleRefundMethod.cash),
        operationKey: correctionId(),
      );
      await correctionMap(legacy, active);
      await legacy.finance.archive(
        generation: db.generation,
        id: archived,
        revision: 1,
        proof: await manualProof(legacy),
      );
      await db.close();
      db = open();
      final app = AppServices(db, clock: clock);
      await app.management.unlock(correctionPin);
      await enableManual(app);
      final generation = db.generation;
      final before = await app.finance.summary();
      final expected = -BigInt.from(100000000000);
      expect(before.archivedResiduals.single['id'], archived);
      expect(before.archivedRecordedTotal, expected);
      Future<void> resolve(ManualFinanceInput transfer) async =>
          app.finance.postManual(
            transfer,
            generation: generation,
            proof: await manualProof(app),
          );
      await expectLater(
        resolve(
          manualInput(
            ManualFinanceKind.transfer,
            archived,
            destination: active,
            residual: archived,
            balance: expected,
            confirmed: true,
          ),
        ),
        throwsA(isA<AppError>()),
      );
      final partial = manualInput(
        ManualFinanceKind.transfer,
        active,
        destination: archived,
        amount: 40000,
        residual: archived,
        balance: expected,
        confirmed: true,
      );
      await resolve(partial);
      await resolve(partial);
      await expectLater(
        resolve(
          manualInput(
            ManualFinanceKind.transfer,
            active,
            destination: archived,
            amount: 60000,
            residual: archived,
            balance: expected,
            confirmed: true,
          ),
        ),
        throwsA(isA<AppError>()),
      );
      final left = (await app.finance.summary()).archivedRecordedTotal;
      expect(left, -BigInt.from(60000000000));
      await resolve(
        manualInput(
          ManualFinanceKind.transfer,
          active,
          destination: archived,
          amount: 60000,
          residual: archived,
          balance: left,
          confirmed: true,
        ),
      );
      final after = await app.finance.summary();
      expect(after.archivedResiduals, isEmpty);
      expect(after.balance[archived], BigInt.zero);
      expect(after.balance[active], BigInt.zero);
      expect(
        after.accounts.singleWhere((row) => row['id'] == archived)['archived'],
        1,
      );
      await db.read(FinanceValidation.validate);
    },
  );

  test(
    'effective history spans store midnight independently of posted time',
    () async {
      db = open();
      var wall = DateTime.utc(2026, 12, 21, 16, 58);
      final local = StoreClock(now: () => wall, elapsedMilliseconds: () => 0);
      final app = AppServices(db, clock: local);
      await app.management.configure(
        'SYNTHETIC MIDNIGHT',
        correctionPin,
        correctionPin,
      );
      await app.management.unlock(correctionPin);
      final bank = await correctionAccount(app, 'Bank', 'bank');
      final cutoff = await correctionActivate(app, {bank: 0});
      await enableManual(app);
      wall = DateTime.utc(2026, 12, 21, 17, 5);
      final generation = db.generation;
      final before = CalendarDate('2026-12-21'),
          after = CalendarDate('2026-12-22');
      final justBefore = local
          .localMinute(before, 'Asia/Jakarta', 23, 59)
          .milliseconds;
      final justAfter = local
          .localMinute(after, 'Asia/Jakarta', 0, 0)
          .milliseconds;
      final earlier = manualInput(
        ManualFinanceKind.income,
        bank,
        effective: justBefore,
      );
      final later = manualInput(
        ManualFinanceKind.income,
        bank,
        effective: justAfter,
      );
      await app.finance.postManual(earlier, generation: generation);
      await app.finance.postManual(later, generation: generation);
      await expectLater(
        app.finance.postManual(
          manualInput(ManualFinanceKind.income, bank, effective: cutoff - 1),
          generation: generation,
        ),
        throwsA(isA<AppError>()),
      );
      await expectLater(
        app.finance.postManual(
          manualInput(
            ManualFinanceKind.income,
            bank,
            effective: local.milliseconds + 1,
          ),
          generation: generation,
        ),
        throwsA(isA<AppError>()),
      );
      for (final (day, id) in [
        (before, earlier.operation),
        (after, later.operation),
      ]) {
        final page = await app.finance.journal(
          filter: FinanceHistoryFilter(from: day, through: day, manual: true),
        );
        expect(page.entries.single['source_id'], id);
      }
      await app.settings.save(
        name: 'SYNTHETIC MIDNIGHT',
        zone: 'Asia/Makassar',
      );
      final record = (await app.finance.detail(
        'manual:${earlier.operation}',
        generation,
      )).manual!;
      expect(record['time_zone'], 'Asia/Jakarta');
      expect(record['effective_at'], justBefore);
      expect(record['posted_at'], local.milliseconds);
      await db.read(FinanceValidation.validate);
    },
  );
}
