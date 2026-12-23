import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/settings/application/settings_search_index.dart';
import 'package:kasir_app/features/settings/domain/settings_registry.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m5152_settlement_fixture.dart';
import 'support/m5152_fee_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  test('preset defaults and real ID/EN search destinations apply at V77', () {
    expect(
      [
        for (final origin in ['simple', 'growing', 'advanced', 'custom'])
          FinanceSettlementCapability.defaults(origin),
      ],
      [0, 15, 127, 127],
    );
    final index = SettingsSearchIndex();
    for (final (query, id) in [
      ('pencairan', 'finance.payouts'),
      ('settlement', 'finance.payouts'),
      ('rekonsiliasi', 'finance.reconciliation'),
      ('reconciliation', 'finance.reconciliation'),
      ('penyedia', 'finance.settlementSettings'),
      ('cashier recovery', 'finance.recovery'),
    ]) {
      Iterable<String> matches(int version) => index
          .search(query, (e) => e.available((schema: version, web: false)))
          .map((e) => e.id);
      expect(matches(77), contains(id));
      expect(matches(76), isNot(contains(id)));
    }
    final v77 = settingsEntries
        .where((row) => row.available((schema: 77, web: false)))
        .length;
    final v76 = settingsEntries
        .where((row) => row.available((schema: 76, web: false)))
        .length;
    expect(v77 - v76, 4);
    // Kept in the acceptance evidence alongside the settings registry delta.
    debugPrint('M5152 settings Android=$v77 added=${v77 - v76}');
  });
  test(
    'canonical payout, reversal, unexplained residual, comparison and blocked recovery',
    () async {
      final folder = await Directory.systemTemp.createTemp('skybee_m5152_');
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${folder.path}/finance.db',
      );
      try {
        final app = AppServices(
          db,
          clock: StoreClock(
            now: () => DateTime.utc(2026, 12, 22, 12),
            elapsedMilliseconds: () => 0,
          ),
        );
        final source = await exerciseSettlement(app);
        final day = CalendarDate('2026-12-22');
        final overview = await app.finance.businessReport(
          BusinessReport.overview,
          (first: day, last: day),
        );
        final discrepancy = overview.rows.singleWhere(
          (row) => row.metric == BusinessMetric.supportedDifference,
        );
        expect(
          discrepancy.micros,
          BigInt.from(3000) * BigInt.from(CostAmount.scale),
        );
        final detail = await app.finance.businessDetails(
          overview,
          BusinessMetric.supportedDifference,
        );
        expect(detail.rows.single.source, source.prior);
        expect(detail.rows.single.micros, discrepancy.micros);
        final observations = await app.finance.businessDetails(
          overview,
          BusinessMetric.observed,
        );
        expect(observations.rows.single.kind, 'observation');
        expect(
          observations.rows.single.micros,
          BigInt.from(6980000) * BigInt.from(CostAmount.scale),
        );
      } finally {
        await db.close();
        await folder.delete(recursive: true);
      }
    },
  );
  test(
    'batch and partial allocation, already posted refund and fee clearing',
    () async {
      final folder = await Directory.systemTemp.createTemp('m5152_batch_');
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${folder.path}/finance.db',
      );
      try {
        final app = AppServices(
          db,
          clock: StoreClock(
            now: () => DateTime.utc(2026, 12, 22, 12),
            elapsedMilliseconds: () => 0,
          ),
        );
        debugPrint(
          'M5152 four checkout fixture ms=${await exerciseSettlementFees(app)}',
        );
      } finally {
        await db.close();
        await folder.delete(recursive: true);
      }
    },
  );
}
