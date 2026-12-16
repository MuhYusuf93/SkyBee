import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m510_pricing_fixture.dart';

const _simpleArchive = bool.fromEnvironment('KASIR_M510_SIMPLE_ARCHIVE');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated retained fixture required');
  }
  testWidgets('M510 SQLCipher price, sale, returns and portable restore', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final nonce = DateTime.now().microsecondsSinceEpoch;
      final platform = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
      DatabaseCoordinator coordinator(
        String path,
        String key, {
        void Function(Duration, Duration)? timing,
      }) => DatabaseCoordinator(
        factory: databaseFactory,
        databasePath: path,
        gate: const AndroidDatabaseGate(),
        onLeaseTiming: timing,
        encryption: EncryptedDatabase(path, keyName: key, platform: platform),
      );
      final facts = await m510SaleFixture(
        databaseFactory,
        platform: platform,
        createCoordinator: (path, timing) =>
            coordinator(path, 'm510-source', timing: timing),
        verifyArchive: (source, sale) => _roundTrip(
          source,
          sale,
          platform,
          (path) => coordinator(path, 'm510-target'),
        ),
      );
      debugPrint(
        'M510_PRICING_RESULT ${jsonEncode({...facts, 'archiveMode': _simpleArchive ? 'simple' : 'safe'})}',
      );
    });
  });
}

/// Restore the requested archive mode onto a distinct SQLCipher workspace.
Future<void> _roundTrip(
  AppServices source,
  EntityId sale,
  KasirPlatform platform,
  DatabaseCoordinator Function(String path) openTarget,
) async {
  final root = await File(
    source.database.databasePath,
  ).parent.createTemp('restore_');
  final target = openTarget('${root.path}/fixture.db');
  BackupInspection? inspection;
  try {
    final recoveryCode = BackupService.newRecoveryCode();
    await platform.saveSecret(BackupMode.safe.keyName, recoveryCode);
    if (_simpleArchive) {
      await source.backups.selectMode(BackupMode.simple, acknowledged: true);
    }
    final archive = await source.backups.create();
    expect(
      await BackupEnvelope.peek(archive.file),
      _simpleArchive ? BackupEnvelope.portableSimple : BackupEnvelope.safeV2,
    );
    final app = AppServices(target, backupPlatform: platform);
    await app.management.configure('SYNTHETIC RESTORE M510', '0009', '0009');
    await app.management.unlock('0009');
    inspection = await app.backups.inspect(
      archive.file,
      _simpleArchive ? '' : recoveryCode,
    );
    await app.management.reauthenticate('0009', 'restore');
    await app.backups.restore(inspection, confirmReplaceAndDrafts: true);
    expect(app.management.isUnlocked, isFalse);
    final restored = AppServices(target, backupPlatform: platform);
    await restored.management.unlock('0001');
    final before = await source.checkout.receipt(sale);
    final after = await restored.checkout.receipt(sale);
    expect(after.total.amountMinor, before.total.amountMinor);
    expect(after.items, before.items);
    for (final table in [
      'pricing_categories',
      'pricing_category_rules',
      'pricing_promotions',
      'pricing_promotion_versions',
      'pricing_promotion_scopes',
      'pricing_wholesale_tiers',
    ]) {
      final before = await source.database.read((sql) => sql.query(table));
      final after = await target.read((sql) => sql.query(table));
      expect(after, unorderedEquals(before), reason: table);
    }
    await target.read((sql) async {
      expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      expect(
        (await sql.rawQuery('PRAGMA quick_check')).single.values.single,
        'ok',
      );
    });
  } finally {
    await inspection?.dispose();
    await target.close();
    await root.delete(recursive: true);
  }
}
