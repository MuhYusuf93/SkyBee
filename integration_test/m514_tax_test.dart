import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m514_tax_fixture.dart';
import '../test/support/m513_payment_perf.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated retained fixture required');
  }

  testWidgets(
    'M514 SQLCipher sales, tax returns and both backup formats',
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
          onLeaseTiming: timing,
          gate: const AndroidDatabaseGate(),
          encryption: EncryptedDatabase(path, keyName: key, platform: platform),
        );
        final parent = Directory(await databaseFactory.getDatabasesPath());
        if (const bool.fromEnvironment('KASIR_M514_PERF')) {
          final results = await m513PaymentPerf(
            parent,
            (path, schema, timing) =>
                open(path, schema, 'm514-perf', timing: timing),
            platform,
            taxBenchmark: true,
            // Each mode fits within Flutter's Android log chunks.
            onTaxSample: (mode, timings) => debugPrint(
              'M510_SAMPLE ${jsonEncode({'mode': mode, 'timings': timings})}',
            ),
          );
          final header = {
            for (final key in ['catalog', 'history', 'order'])
              key: results[key],
            'repetitions': results['samples'],
            'samples': 3,
          };
          debugPrint('M514_TAX_RESULT ${jsonEncode(header)}');
          return;
        }
        Future<void> roundtrip(
          AppServices source,
          SaleReceipt sale, {
          required bool legacy,
          bool simple = false,
        }) async {
          final root = await File(
            source.database.databasePath,
          ).parent.createTemp('m514_restore_');
          final target = open(
            '${root.path}/restore.db',
            72,
            legacy
                ? 'm514-v71'
                : simple
                ? 'm514-simple'
                : 'm514-safe',
          );
          final app = AppServices(target, backupPlatform: platform);
          BackupInspection? inspection;
          try {
            final safeCode = BackupService.newRecoveryCode();
            await platform.saveSecret(BackupMode.safe.keyName, safeCode);
            if (simple) {
              await source.backups.selectMode(
                BackupMode.simple,
                acknowledged: true,
              );
            }
            final candidate = await source.backups.create();
            await app.management.configure('SYNTHETIC RESTORE', '0009', '0009');
            await app.management.unlock('0009');
            inspection = await app.backups.inspect(
              candidate.file,
              simple ? '' : safeCode,
            );
            await app.management.reauthenticate('0009', 'restore');
            await app.backups.restore(
              inspection,
              confirmReplaceAndDrafts: true,
            );
            final restored = AppServices(target, backupPlatform: platform);
            await restored.management.unlock('0001');
            final receipt = await restored.checkout.receipt(sale.id);
            expect(receipt.total.amountMinor, sale.total.amountMinor);
            expect(receipt.adminAmount, sale.adminAmount);
            expect(receipt.paymentNames, sale.paymentNames);
            expect(receipt.taxes, sale.taxes);
            final taxRows = await target.read((db) => db.query('return_taxes'));
            expect(taxRows.length, legacy ? 0 : 3);
            if (!legacy) {
              expect(
                taxRows.fold<int>(0, (total, r) => total + (r['added'] as int)),
                33002,
              );
            }
          } finally {
            await inspection?.dispose();
            await target.close();
            await root.delete(recursive: true);
          }
        }

        final result = await m514Fixture(
          parent,
          (path, schema) => open(path, schema, 'm514-source'),
          platform: platform,
          archive: (app, sale, legacy) async {
            await roundtrip(app, sale, legacy: legacy);
            debugPrint('M514 safe restored legacy=$legacy');
            if (!legacy) {
              await roundtrip(app, sale, legacy: false, simple: true);
            }
          },
        );
        result['archives'] = ['safe71', 'safe72', 'simple72'];
        debugPrint('M514_TAX_RESULT ${jsonEncode(result)}');
      });
    },
    timeout: const Timeout(Duration(minutes: 12)),
  );
}
