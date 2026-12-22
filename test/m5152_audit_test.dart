import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m5152_audit_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  test(
    'V78 initial opening, bounded gross, mixed refund and large restricted payout',
    () async {
      final root = await Directory.systemTemp.createTemp('m5152-audit-');
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${root.path}/audit.db',
      );
      try {
        final app = AppServices(
          db,
          clock: StoreClock(
            now: () => DateTime.utc(2026, 12, 22, 12),
            elapsedMilliseconds: () => 0,
          ),
        );
        debugPrint('M5152 audit fixture ${await exerciseSettlementAudit(app)}');
        await db.transaction((sql) async {
          // Inflate declared gross and its durable request together. Journal
          // amounts, lines, allocation sums and audit identity still agree.
          final guards = await sql.rawQuery(
            '''SELECT name,sql FROM sqlite_master
            WHERE name IN('finance_settlements_no_update','finance_settlement_attempt_guard')''',
          );
          for (final guard in guards) {
            await sql.execute('DROP TRIGGER ${guard['name']}');
          }
          final row = (await sql.rawQuery(
            '''SELECT id,declared FROM finance_settlements
            WHERE reverses IS NULL ORDER BY sequence DESC LIMIT 1''',
          )).single;
          final raised = (row['declared'] as int) + 900000;
          await sql.update(
            'finance_settlements',
            {'declared': raised},
            where: 'id=?',
            whereArgs: [row['id']],
          );
          await sql.rawUpdate(
            r"""UPDATE finance_settlement_attempts SET payload=json_set(payload,'$[6]',?)
            WHERE id=?""",
            [raised, row['id']],
          );
          for (final guard in guards) {
            await sql.execute(guard['sql'] as String);
          }
        });
        await expectLater(
          db.read(FinanceValidation.validate),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              'backupFinanceInvalid',
            ),
          ),
        );
      } finally {
        await db.close();
        await root.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
