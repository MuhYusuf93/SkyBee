import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/cashier/domain/tender_draft.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:kasir_app/features/reports/domain/report_models.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m515_correction_fixture.dart';
import '../test/support/m515_finance_fixture.dart';
import '../test/support/m5164_store_oracle.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('M5.16.4 requires an isolated Android SQLCipher fixture');
  }

  test(
    'exact store oracle, detached CSV failure and both staged restores',
    () async {
      final nonce = DateTime.now().millisecondsSinceEpoch;
      final platform = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
      final root = await Directory(
        await databaseFactory.getDatabasesPath(),
      ).createTemp('m5164_release_');
      var now = DateTime.utc(2026, 12, 23);
      final clock = StoreClock(now: () => now, elapsedMilliseconds: () => 0);
      final coordinators = <DatabaseCoordinator>[];

      AppServices open(String name, {int schema = Schema.version}) {
        final path = '${root.path}/$name.db';
        final database = DatabaseCoordinator(
          factory: databaseFactory,
          databasePath: path,
          schemaVersion: schema,
          gate: const AndroidDatabaseGate(),
          encryption: EncryptedDatabase(
            path,
            keyName: 'm5164-$nonce-$name',
            platform: platform,
          ),
        );
        coordinators.add(database);
        return AppServices(database, clock: clock, backupPlatform: platform);
      }

      final donor = open('donor');
      try {
        debugPrint('M5164_STAGE post oracle');
        final ids = await postStoreOracle(donor, (value) => now = value);
        debugPrint('M5164_STAGE verify exact oracle and documents');
        await verifyStoreOracle(donor, ids);
        final filter = ReportFilter(
          start: UtcInstant(DateTime.utc(2026, 12, 23, 17)),
          end: UtcInstant(DateTime.utc(2026, 12, 24, 17)),
        );

        for (final failure in ['cancel', 'io', 'lock']) {
          debugPrint('M5164_STAGE detached report $failure');
          final control = ReportExportControl();
          await expectLater(
            donor.reportExport.create(
              filter,
              xlsx: false,
              control: control,
              testPage: () async {
                switch (failure) {
                  case 'cancel':
                    control.cancel();
                  case 'io':
                    throw const FileSystemException(
                      'Synthetic destination failure',
                    );
                  case 'lock':
                    donor.management.lock();
                }
              },
            ),
            throwsA(
              failure == 'cancel'
                  ? isA<ReportExportCancelled>()
                  : anyOf(isA<Exception>(), isA<StateError>()),
            ),
          );
          expect(
            await root
                .list()
                .where((file) => file.path.contains('m51_report_'))
                .isEmpty,
            isTrue,
          );
          if (failure == 'lock') await donor.management.unlock(correctionPin);
        }
        final retry = await donor.reportExport.create(
          filter,
          xlsx: false,
          control: ReportExportControl(),
        );
        try {
          expect(await retry.file.length(), greaterThan(0));
          expect(
            await Directory('${retry.directory.path}/snapshot').exists(),
            isFalse,
          );
        } finally {
          await retry.dispose();
        }

        final recovery = BackupService.newRecoveryCode();
        debugPrint('M5164_STAGE create both archives');
        final safe = await donor.backups.create(
          mode: BackupMode.safe,
          code: recovery,
        );
        await donor.backups.selectMode(BackupMode.simple, acknowledged: true);
        final simple = await donor.backups.create();
        final before = open('target', schema: 83);
        await before.management.configure(
          'Synthetic migration target',
          correctionPin,
          correctionPin,
        );
        await before.database.close();
        final target = open('target');
        expect(
          await target.database.read((db) => db.getVersion()),
          Schema.version,
        );
        await target.management.unlock(correctionPin);
        final generation = target.database.generation;
        debugPrint('M5164_STAGE reject invalid archives');
        final settings = await target.database.read(
          (db) => db.query('store_settings'),
        );
        await expectLater(
          target.backups.inspect(safe.file, BackupService.newRecoveryCode()),
          throwsA(isA<Exception>()),
        );
        final damaged = File('${root.path}/truncated.kasirbackup');
        final header = await safe.file
            .openRead(0, 64)
            .expand((bytes) => bytes)
            .toList();
        await damaged.writeAsBytes(header);
        await expectLater(
          target.backups.inspect(damaged, recovery),
          throwsA(isA<Exception>()),
        );
        expect(target.database.generation, generation);
        expect(
          await target.database.read((db) => db.query('store_settings')),
          settings,
        );

        var restored = target;
        for (final (archive, code) in [(safe, recovery), (simple, '')]) {
          debugPrint(
            'M5164_STAGE verify restored oracle ${code.isEmpty ? 'simple' : 'safe'}',
          );
          final inspection = await restored.backups.inspect(archive.file, code);
          await restored.management.reauthenticate(correctionPin, 'restore');
          await restored.backups.restore(
            inspection,
            confirmReplaceAndDrafts: true,
          );
          restored = AppServices(
            target.database,
            clock: clock,
            backupPlatform: platform,
          );
          await restored.management.unlock(correctionPin);
          await verifyStoreOracle(restored, ids);
        }
        final cart = await financeCart(restored, ids.product);
        final drawer = (await restored.cashDrawer.context()).session!;
        final tender = TenderDraft(CurrencyPolicy.forCode('IDR'))
          ..replaceCounts({1000: 10});
        final after = await restored.checkout.submit(
          cart.id,
          cart.revision,
          CheckoutInput(
            cash: true,
            tender: financeMoney(10000),
            tenderRaw: tender.raw,
            tenderDetails: tender.snapshot,
            drawerSessionId: drawer.id,
          ),
        );
        expect(after.total.amountMinor, 10000);
        expect((await restored.inventory.detail(ids.product)).quantity, 5);
        expect((await restored.reports.summary(filter)).saleCount, 2);
        debugPrint(
          'M5164_RELEASE_RESULT {"oracle":true,"archiveModes":2,"invalidArchivesRejected":2,"csvFailureCases":3,"schema":${Schema.version}}',
        );
      } finally {
        for (final coordinator in coordinators.reversed) {
          await coordinator.close();
        }
        await root.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}
