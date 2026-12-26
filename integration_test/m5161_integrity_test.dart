import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m515_correction_fixture.dart';
import '../test/support/m5153_business_report_fixture.dart';
import '../test/support/m515_finance_fixture.dart';
import '../test/support/m5161_integrity_fixture.dart';
import '../test/support/m5161_refinement_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const nonce = String.fromEnvironment('SKYBEE_INTEGRITY_FIXTURE');
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !RegExp(r'^\d{10}$').hasMatch(nonce)) {
    throw StateError('Isolated business integrity fixture required');
  }
  testWidgets(
    'native business integrity and restore',
    (tester) async {
      final started = Stopwatch()..start();
      await tester.runAsync(() async {
        final platform = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
        final root = await Directory(
          '${await databaseFactory.getDatabasesPath()}/integrity-$nonce',
        ).create();
        var now = DateTime.utc(2026, 12, 23);
        final clock = StoreClock(now: () => now, elapsedMilliseconds: () => 0);
        final leaseWaits = <int>[];
        final leaseExecutions = <int>[];
        var measureReport = false;
        AppServices open(String name, {int version = Schema.version}) {
          final path = '${root.path}/$name.db';
          return AppServices(
            DatabaseCoordinator(
              factory: databaseFactory,
              databasePath: path,
              schemaVersion: version,
              gate: const AndroidDatabaseGate(),
              onLeaseTiming: (wait, execution) {
                if (measureReport) {
                  leaseWaits.add(wait.inMilliseconds);
                  leaseExecutions.add(execution.inMilliseconds);
                }
              },
              encryption: EncryptedDatabase(
                path,
                keyName: 'integrity-$nonce-$name',
                platform: platform,
              ),
            ),
            clock: clock,
            backupPlatform: platform,
          );
        }

        final donor = open('donor'), target = open('target');
        try {
          final legacy = open('target', version: 83);
          await legacy.management.configure(
            'Synthetic V83 target',
            correctionPin,
            correctionPin,
          );
          final baseline = await legacy.database.read(
            (db) => db.query('store_settings'),
          );
          await legacy.database.close();
          final migrated = await target.database.read((db) async {
            expect(await db.getVersion(), Schema.version);
            return db.query('store_settings');
          });
          expect(migrated, baseline);
          final close = await exerciseBusinessIntegrity(
            donor,
            (value) => now = value,
            checkpoint: (stage) => debugPrint('M5161_STAGE $stage'),
          );
          final functional = started.elapsedMilliseconds;
          debugPrint('M5161_STAGE simple archive and restore');
          await donor.backups.selectMode(BackupMode.simple, acknowledged: true);
          final backup = await donor.backups.create();
          await target.management.unlock(correctionPin);
          final inspection = await target.backups.inspect(backup.file, '');
          await target.management.reauthenticate(correctionPin, 'restore');
          await target.backups.restore(
            inspection,
            confirmReplaceAndDrafts: true,
          );
          await target.management.unlock(correctionPin);
          final current = await target.finance.businessReport(
            BusinessReport.overview,
            businessPeriod,
          );
          expect(
            (await target.finance.closedBusinessPeriod(current))?.closeId,
            close,
          );
          expect(
            (await target.finance.recordedTaxSources()).single.remaining,
            4000,
          );
          debugPrint('M5161_STAGE safe archive and restore');
          final recovery = BackupService.newRecoveryCode();
          final safe = await donor.backups.create(
            mode: BackupMode.safe,
            code: recovery,
          );
          final validated = await target.backups.inspect(safe.file, recovery);
          await target.management.reauthenticate(correctionPin, 'restore');
          await target.backups.restore(
            validated,
            confirmReplaceAndDrafts: true,
          );
          await target.management.unlock(correctionPin);
          final safeCurrent = await target.finance.businessReport(
            BusinessReport.overview,
            businessPeriod,
          );
          expect(
            (await target.finance.closedBusinessPeriod(safeCurrent))?.closeId,
            close,
          );
          debugPrint('M5161_STAGE sale after restore');
          // The app rebuilds its service graph on DatabaseReplacement. The
          // previous cart service deliberately rejects the new generation.
          final restored = AppServices(
            target.database,
            clock: clock,
            backupPlatform: platform,
          );
          await restored.cashierLock.load();
          await restored.management.unlock(correctionPin);
          final item = await restored.inventory.create(
            ProductInput(
              name: 'Synthetic post-restore item',
              sellingPrice: financeMoney(110000),
            ),
            initialQuantity: 1,
            unitCost: CostAmount.fromMoney(financeMoney(60000)),
          );
          final member = await target.database.read(
            (sql) async => EntityId(
              (await sql.query(
                    'customers',
                    columns: ['id'],
                    limit: 1,
                  )).single['id']
                  as String,
            ),
          );
          var cart = await restored.cart.open();
          if (cart.completedId != null) {
            cart = await restored.cart.next(cart.id);
          }
          cart = await restored.cart.add(cart.id, item);
          final sale = await restored.checkout.submit(
            cart.id,
            cart.revision,
            CheckoutInput(
              mode: PaymentMode.debt,
              customer: CustomerChoice(id: member),
              taxReview: cart.tax!.review,
            ),
          );
          expect(sale.outstanding, 110000);
          await restored.backups.create(mode: BackupMode.safe, code: recovery);
          final samples = <int>[];
          measureReport = true;
          for (var i = 0; i < 10; i++) {
            final query = Stopwatch()..start();
            await target.finance.businessReport(
              BusinessReport.overview,
              businessPeriod,
            );
            samples.add(query.elapsedMilliseconds);
          }
          measureReport = false;
          samples.sort();
          int percentile95(List<int> times) {
            times.sort();
            return times[((times.length * 95 + 99) ~/ 100) - 1];
          }

          expect(leaseWaits.length, greaterThanOrEqualTo(samples.length));
          debugPrint('M5161_STAGE temporal and collective tax');
          final refined = open('refined-tax');
          late final Map<String, int> collective;
          try {
            collective = await exerciseTaxRefinement(
              refined,
              (value) => now = value,
              measureLoad: true,
            );
          } finally {
            await refined.database.close();
          }
          debugPrint(
            'M5161_REFINED_RESULT ${jsonEncode({'schema': Schema.version, 'functionalMs': functional, 'totalMs': started.elapsedMilliseconds, 'restore': true, 'taxMinor': 4000, 'stockLossMinor': 75000, 'overviewP95Ms': samples.last, 'overviewSamples': samples, 'overviewLeaseCount': leaseWaits.length, 'overviewLeaseWaitP95Ms': percentile95(leaseWaits), 'overviewLeaseExecutionP95Ms': percentile95(leaseExecutions), 'migration83To84': true, 'safeRestore': true, 'saleAndBackupAfterRestore': true, 'collective': collective})}',
          );
        } finally {
          await donor.database.close();
          await target.database.close();
        }
      });
    },
    timeout: const Timeout(Duration(minutes: 25)),
  );
}
