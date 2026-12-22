import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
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
      } finally {
        await db.close();
        await root.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
