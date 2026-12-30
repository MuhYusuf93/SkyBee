import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/payroll/application/payroll_service.dart';
import 'package:kasir_app/features/payroll/domain/payroll.dart';
import 'package:sqflite/sqflite.dart';

import 'm5173_payroll_finance_test.dart' as finance;
import 'support/encrypted_fixture_factory.dart';
import 'support/m5172_benchmark.dart';
import 'support/m5172_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated Android fixture required');
  }
  finance.main();
  test(
    'Realme SQLCipher payroll finance scale',
    () async {
      final root = await databaseFactory.getDatabasesPath();
      final filename =
          '$root/m5_regression_517_3_${DateTime.now().millisecondsSinceEpoch}.db';
      final factory = EncryptedFixtureFactory();
      var leaseCount = 0, holdUs = 0, waitUs = 0;
      final db = DatabaseCoordinator(
        factory: factory,
        databasePath: filename,
        onLeaseBreakdown: (sample) {
          leaseCount++;
          holdUs += sample.held.inMicroseconds;
          waitUs +=
              sample.processWait.inMicroseconds +
              sample.gateWait.inMicroseconds;
        },
      );
      final app = AppServices(
        db,
        clock: StoreClock(
          now: () => DateTime.utc(2027, 1, 5, 11),
          elapsedMilliseconds: () => 0,
        ),
      );
      try {
        final result = await payrollBenchmark(
          app,
          100,
          12,
          finalizationsPerPeriod: 5,
          progress: (phase, elapsed) =>
              debugPrint('M5173_BENCH_STAGE $phase ${elapsed}ms'),
        );
        expect(result['slips'], 1200);
        expect(result['finalized'], 60);
        await app.finance.saveAccount(
          generation: db.generation,
          name: 'Synthetic benchmark reserve',
          kind: 'reserve',
        );
        final opening = await app.finance.previewOpening();
        final account = opening.accounts.singleWhere(
          (row) => row['name'] == 'Synthetic benchmark reserve',
        );
        await app.management.reauthenticate('0001', financePurpose);
        await app.finance.activate(opening, {
          for (final row in opening.accounts) row['id'] as String: 1000000000,
        }, proof: app.management.claimFresh(financePurpose));
        await app.management.reauthenticate('0001', 'payroll');
        final proof = app.management.claimFresh('payroll');
        final timer = Stopwatch()..start();
        final payroll = app.payroll;
        const ids = IdGenerator();
        final preview = await payroll.previewPayrollCutover();
        expect(preview.positions, hasLength(60));
        await payroll.confirmPayrollCutover(
          preview,
          ids.next().value,
          'Synthetic benchmark opening',
          proof,
        );
        final cutoverUs = timer.elapsedMicroseconds;
        final periods = await payroll.periods();
        final recent = periods.first['id'] as String;
        final eligible = (await payroll.slips(
          recent,
          state: PayrollState.finalized,
        )).rows;
        final adjusted = (await payroll.slips(
          recent,
          state: PayrollState.adjusted,
        )).rows;
        final batch = ids.next().value;
        final funds = (
          account: account['id'] as String,
          revision: account['revision'] as int,
          session: null,
          pieces: null,
        );
        timer.reset();
        await payroll.preparePayrollPayments(
          recent,
          batch,
          [
            for (final slip in [...eligible, ...adjusted])
              (
                slip: slip.id,
                revision: slip.revision,
                amount: slip.outstanding!,
              ),
          ],
          CalendarDate('2027-01-05'),
          funds,
          PayrollMethod.cash,
          'Synthetic pay run',
          proof,
        );
        final recorded = await payroll.recordPayrollPayments(batch, proof);
        final batchUs = timer.elapsedMicroseconds;
        expect(recorded, hasLength(5));
        expect(recorded.every((item) => item.error == null), isTrue);
        app.management.releaseClaim(proof);
        final january = CalendarDate('2027-01-05');
        final analysisSamples = <int>[];
        final journalSamples = <int>[];
        for (var i = 0; i < 7; i++) {
          timer.reset();
          final analytics = await payroll.employeeAnalytics(
            CalendarDate('2026-01-05'),
            january,
          );
          analysisSamples.add(timer.elapsedMicroseconds);
          expect(analytics.finalized, 60);
          timer.reset();
          final journal = await app.finance.journal(
            filter: const FinanceHistoryFilter(kind: 'payrollOpening'),
          );
          journalSamples.add(timer.elapsedMicroseconds);
          expect(journal.entries, isNotEmpty);
        }
        final cashier = await checkPayrollCashier(app);
        debugPrint(
          'M5173_BENCH_RESULT ${jsonEncode({'employees': 100, 'slips': 1200, 'finalized': 60, 'cutoverUs': cutoverUs, 'batch5Us': batchUs, 'analyticsUs': analysisSamples, 'journalUs': journalSamples, 'leaseCount': leaseCount, 'holdUs': holdUs, 'waitUs': waitUs, 'rssBytes': ProcessInfo.currentRss, 'cashier': cashier})}',
        );
      } finally {
        await db.close();
        await factory.deleteDatabase(filename);
      }
    },
    timeout: const Timeout(Duration(minutes: 24)),
  );
}
