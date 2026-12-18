import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m512_loyalty_fixture.dart';
import '../test/support/m512_loyalty_perf.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated retained fixture required');
  }

  testWidgets(
    'M512 isolated SQLCipher sale, settlement, return and restore',
    (tester) async {
      await tester.runAsync(() async {
        final nonce = DateTime.now().microsecondsSinceEpoch;
        final platform = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
        DatabaseCoordinator open(
          String path,
          int schema,
          String key, {
          void Function(Duration, Duration)? timing,
        }) => DatabaseCoordinator(
          factory: databaseFactory,
          databasePath: path,
          schemaVersion: schema,
          gate: const AndroidDatabaseGate(),
          onLeaseTiming: timing,
          encryption: EncryptedDatabase(path, keyName: key, platform: platform),
        );
        final parent = Directory(await databaseFactory.getDatabasesPath());
        if (const bool.fromEnvironment('KASIR_M512_PERF')) {
          final times = await m512LoyaltyPerf(
            parent,
            (path, timing) => open(path, 69, 'm512-perf', timing: timing),
            platform,
          );
          debugPrint('M512_LOYALTY_RESULT ${jsonEncode(times)}');
          return;
        }
        final result = await m512Fixture(
          parent,
          (p, s) => open(p, s, 'm512-source'),
          platform: platform,
          verifyLegacyArchive:
              const bool.fromEnvironment('KASIR_M512_LEGACY_ARCHIVE')
              ? (source, sale) => _verifyRestore(
                  source,
                  sale,
                  platform,
                  (p) => open(p, 69, 'm512-legacy-restore'),
                )
              : null,
          verifyArchive: const bool.fromEnvironment('KASIR_M512_SKIP_ARCHIVE')
              ? null
              : (source, sale) => _verifyRestore(
                  source,
                  sale,
                  platform,
                  (p) => open(p, 69, 'm512-target'),
                ),
        );
        debugPrint(
          'M512_LOYALTY_RESULT ${jsonEncode({...result, 'archive': const bool.fromEnvironment('KASIR_M512_SIMPLE_ARCHIVE') ? 'simple' : 'safe', 'legacyArchive': const bool.fromEnvironment('KASIR_M512_LEGACY_ARCHIVE')})}',
        );
      });
    },
    timeout: const Timeout(Duration(minutes: 6)),
  );
}

Future<void> _verifyRestore(
  AppServices source,
  EntityId sale,
  KasirPlatform platform,
  DatabaseCoordinator Function(String) open,
) async {
  final root = await File(
    source.database.databasePath,
  ).parent.createTemp('restore_');
  final target = open('${root.path}/restore.db');
  BackupInspection? inspection;
  try {
    final code = BackupService.newRecoveryCode();
    await platform.saveSecret(BackupMode.safe.keyName, code);
    final simple = const bool.fromEnvironment('KASIR_M512_SIMPLE_ARCHIVE');
    if (simple) {
      await source.backups.selectMode(BackupMode.simple, acknowledged: true);
    }
    final candidate = await source.backups.create();
    final app = AppServices(target, backupPlatform: platform);
    await app.management.configure('SYNTHETIC RESTORE', '0009', '0009');
    await app.management.unlock('0009');
    inspection = await app.backups.inspect(candidate.file, simple ? '' : code);
    await app.management.reauthenticate('0009', 'restore');
    await app.backups.restore(inspection, confirmReplaceAndDrafts: true);
    final before = await source.checkout.receipt(sale);
    final restored = AppServices(target, backupPlatform: platform);
    await restored.management.unlock('0001');
    final after = await restored.checkout.receipt(sale);
    expect(after.total.amountMinor, before.total.amountMinor);
    expect(after.loyaltyEarned, before.loyaltyEarned);
    expect(after.loyaltyDiscount, before.loyaltyDiscount);
    expect(after.items, before.items);
    final legacy = source.database.schemaVersion < 69;
    if (legacy) {
      final prior = await source.cart.open();
      final current = await restored.cart.open();
      expect(current.id, prior.id);
      expect(current.total.amountMinor, prior.total.amountMinor);
      expect(current.loyalty!.program.points.enabled, isFalse);
      expect(current.loyalty!.program.tiers.enabled, isFalse);
      expect(current.loyalty!.requested, 0);
    }
    for (final table in [
      'loyalty_accounts',
      'loyalty_ledger',
      'loyalty_lots',
      'loyalty_programs',
      'loyalty_sales',
      'loyalty_sale_progress',
      'loyalty_tier_history',
    ]) {
      expect(
        await target.read((sql) => sql.query(table)),
        unorderedEquals(
          legacy
              ? const []
              : await source.database.read((sql) => sql.query(table)),
        ),
        reason: table,
      );
    }
    await target.read(DatabaseValidation.integrity);
  } finally {
    await inspection?.dispose();
    await target.close();
    await root.delete(recursive: true);
  }
}
