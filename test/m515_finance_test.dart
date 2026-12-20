import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/finance_schema.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_pieces.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/tender_draft.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m515_finance_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test(
    'M515 populated journal uses a bounded keyset and full-account aggregation',
    () async {
      final dir = await Directory.systemTemp.createTemp('m515_journal_perf_');
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${dir.path}/fixture.db',
      );
      final app = AppServices(
        db,
        clock: StoreClock(elapsedMilliseconds: () => 0),
      );
      try {
        await app.management.configure('PUBLIC JOURNAL', '0001', '0001');
        await app.management.unlock('0001');
        final item = await app.inventory.create(
          ProductInput(
            name: 'Synthetic stock',
            sellingPrice: financeMoney(100),
          ),
          initialQuantity: 0,
        );
        final opening = await app.finance.previewOpening();
        await app.management.reauthenticate('0001', financePurpose);
        final at = await app.finance.activate(
          opening,
          {},
          proof: app.management.claimFresh(financePurpose),
        );
        const count = 10000;
        await db.transaction((sql) async {
          // Produce valid synthetic stock-history movements in one statement.
          // Equal source instants exercise the sequence tie-breaker.
          await sql.rawInsert(
            '''WITH RECURSIVE fixture(n) AS (
          SELECT 1 UNION ALL SELECT n+1 FROM fixture WHERE n<?)
          INSERT INTO stock_history(id,product_id,kind,quantity_delta,value_delta_micros,
            created_at,reason,currency_code,currency_scale,cost_complete)
          SELECT printf('51500000-0000-4000-8000-%012d',n),?,'adjustment',1,1250000,?,
            'Synthetic volume','IDR',0,1 FROM fixture''',
            [count, item.value, at],
          );
          await sql.update(
            'products',
            {
              'stock_quantity': count,
              'inventory_value_micros': 1250000 * count,
            },
            where: 'id=?',
            whereArgs: [item.value],
          );
        });
        final plans = await db.read(
          (sql) => sql.rawQuery(
            '''EXPLAIN QUERY PLAN SELECT *
        FROM finance_entries WHERE (source_at,sequence)<(?,?)
        ORDER BY source_at DESC,sequence DESC LIMIT 26''',
            [at, count],
          ),
        );
        expect(
          plans.map((row) => row['detail']).join(' '),
          contains('finance_entries_period'),
        );
        final timing = Stopwatch()..start();
        final summary = await app.finance.summary();
        final summaryUs = timing.elapsedMicroseconds;
        timing.reset();
        final first = await app.finance.journal();
        final second = await app.finance.journal(
          after: first.next,
          generation: first.generation,
        );
        final pageUs = timing.elapsedMicroseconds;
        expect(summary.balance['inventory'], financeMicros(12500));
        expect(first.entries, hasLength(25));
        expect(second.entries, hasLength(25));
        expect(
          first.entries
              .map((e) => e['id'])
              .toSet()
              .intersection(second.entries.map((e) => e['id']).toSet()),
          isEmpty,
        );
        // Candidate evidence reports the host and observed time, without a
        // threshold unrelated to the existing checkout acceptance gate.
        debugPrint(
          'M515 ledger volume=$count summary_us=$summaryUs two_pages_us=$pageUs',
        );
      } finally {
        await db.close();
        await dir.delete(recursive: true);
      }
    },
  );

  test(
    'M515 physical drawer deduplicates tender, tracks handover, and leaves counts as measurements',
    () async {
      final dir = await Directory.systemTemp.createTemp('m515_drawer_');
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${dir.path}/fixture.db',
      );
      final app = AppServices(
        db,
        clock: StoreClock(
          now: () => DateTime.utc(2026, 12, 20, 17, 1),
          elapsedMilliseconds: () => 0,
        ),
      );
      try {
        await app.management.configure('PUBLIC DRAWER', '0001', '0001');
        await app.management.unlock('0001');
        await app.finance.saveAccount(
          generation: db.generation,
          name: 'Fixture drawer',
          kind: 'drawer',
        );
        final account =
            (await app.finance.summary()).accounts.single['id'] as String;
        await app.management.reauthenticate('0001', financePurpose);
        await app.finance.map(
          generation: db.generation,
          method: 'cash',
          methodRevision: 0,
          previousEpoch: null,
          account: account,
          accountRevision: 1,
          proof: app.management.claimFresh(financePurpose),
        );
        final preview = await app.finance.previewOpening();
        await app.management.reauthenticate('0001', financePurpose);
        await app.finance.activate(preview, {
          account: 2000,
        }, proof: app.management.claimFresh(financePurpose));
        final policy = await app.cashDrawer.context();
        CashPieces cash(Map<int, int> pieces) =>
            CashPieces(policy.currency, pieces);
        final session = await app.cashDrawer.open(
          operationKey: 'finance-open-drawer',
          expected: policy,
          reason: 'Synthetic count',
          opening: cash({1000: 2}),
        );
        final item = await app.inventory.create(
          ProductInput(name: 'Public item', sellingPrice: financeMoney(93000)),
          initialQuantity: 1,
          unitCost: CostAmount.fromMoney(financeMoney(40000)),
        );
        final draft = await financeCart(app, item);
        final tender = TenderDraft(policy.currency)
          ..replaceCounts({50000: 1, 20000: 2, 5000: 1});
        final sale = await app.checkout.submit(
          draft.id,
          draft.revision,
          CheckoutInput(
            cash: true,
            tender: financeMoney(95000),
            tenderRaw: '95000',
            tenderDetails: tender.snapshot,
            drawerSessionId: session,
            changePieces: cash({1000: 2}),
          ),
        );
        final drawer = await app.cashDrawer.context();
        expect(drawer.session!.balance.pieces.total.amountMinor, 95000);
        expect(
          (await app.finance.summary()).balance[account],
          financeMicros(95000),
        );
        final journal = await app.finance.journal();
        expect(
          journal.entries.where((row) => row['kind'] == 'drawer'),
          isEmpty,
        );
        final posting = await app.finance.detail(
          'sale:${sale.id.value}',
          db.generation,
        );
        expect(
          posting.lines.singleWhere(
            (r) => r['account_key'] == account,
          )['minor'],
          93000,
        );
        final handover = await app.cashDrawer.journal(
          session: session,
          operationKey: const IdGenerator().next().value,
          pieces: cash({20000: 1}),
          incoming: false,
          handover: true,
          reason: 'Fixture handover',
        );
        final count = await app.cashDrawer.context();
        final observed = await app.cashDrawer.reconcile(
          session: session,
          revision: count.session!.balance.revision,
          operationKey: 'finance-recount',
          observed: cash({50000: 1, 20000: 1, 5000: 1}),
          reason: 'Synthetic measurement',
        );
        expect(
          (await app.finance.detail(
            'drawer:${observed.value}',
            db.generation,
          )).lines,
          isEmpty,
        );
        expect(
          (await app.finance.detail(
            'drawer:${handover.value}',
            db.generation,
          )).lines,
          hasLength(2),
        );
        expect(
          (await app.finance.summary()).balance[account],
          financeMicros(75000),
        );
        await db.read(FinanceValidation.validate);
      } finally {
        await db.close();
        await dir.delete(recursive: true);
      }
    },
  );

  test(
    'M515 populated V72 migration, cutover, source journal and restore validation',
    () async {
      final directory = await Directory.systemTemp.createTemp('m515_finance_');
      DatabaseCoordinator open(int version) => DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${directory.path}/finance.db',
        schemaVersion: version,
      );
      final clock = StoreClock(
        now: () => DateTime.utc(2026, 12, 20, 17, 1),
        elapsedMilliseconds: () => 0,
      );
      var database = open(72);
      try {
        final legacy = AppServices(database, clock: clock);
        final seed = await seedFinance(legacy);
        final before = await database.read(DatabaseValidation.fingerprint);
        await database.close();
        database = open(73);
        final after = await database.read(DatabaseValidation.fingerprint);
        final original = before['tables'] as Map;
        final migrated = after['tables'] as Map;
        expect({for (final key in original.keys) key: migrated[key]}, original);
        final app = AppServices(database, clock: clock);
        await exerciseFinance(app, seed);
        await database.close();
        database = open(73);
        final reopened = AppServices(database, clock: clock);
        await reopened.management.unlock('0001');
        final opening = (await reopened.finance.summary()).opening!;
        expect(
          clock
              .dateAt(
                opening['cutoff_at'] as int,
                opening['time_zone'] as String,
              )
              .iso,
          '2026-12-21',
        );
        expect(
          (await reopened.finance.summary()).balance['goods'],
          financeMicros(-100000),
        );
        await expectLater(
          database.transaction((db) async {
            await db.execute('DROP TRIGGER finance_lines_no_update');
            await db.rawUpdate(
              "UPDATE finance_lines SET account_key='admin' WHERE leg='goods'",
            );
            await db.execute(
              financeSchema.singleWhere(
                (statement) => statement.startsWith(
                  'CREATE TRIGGER finance_lines_no_update ',
                ),
              ),
            );
            await FinanceValidation.validate(db);
          }),
          throwsFormatException,
        );
        await database.read(FinanceValidation.validate);
      } finally {
        await database.close();
        await directory.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
