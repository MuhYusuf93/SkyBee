import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/backup/application/backup_retry_store.dart';
import 'package:kasir_app/features/backup/application/backup_scheduler.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/application/drive_authorization.dart';
import 'package:kasir_app/features/backup/application/drive_backup_service.dart';
import 'package:kasir_app/features/backup/application/scheduled_backup_signals.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';
import 'package:workmanager/workmanager.dart';

class _Wakeups extends Fake implements Workmanager {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class _ScheduledArchive implements ScheduledDriveBackup {
  _ScheduledArchive(
    this.backups,
    this.policies,
    this.code,
    this.sourceEntered,
    this.allowSource,
  );
  final BackupService backups;
  @override
  final DrivePolicyStore policies;
  final String code;
  final Completer<void> sourceEntered, allowSource;
  PortableBackup? archive;
  int calls = 0;

  @override
  Future<String> run({
    required String operationKey,
    bool headless = false,
    int? notBeforeTarget,
    String? expectedConsentGeneration,
    DatabaseGate? sourceActivity,
  }) async {
    final initial = await policies.read();
    expect(headless && initial.enabled && initial.connected, true);
    expect(expectedConsentGeneration, initial.generation);
    expect(notBeforeTarget, isNotNull);
    expect(sourceActivity, isNotNull);
    calls++;
    archive = await backups.create(
      code: code,
      headless: true,
      sourceActivity: _ObservedSource(
        sourceActivity!,
        sourceEntered,
        allowSource,
      ),
      verifyOutsideSourceLease: true,
      checkAuthorization: () async {
        expect((await policies.read()).generation, initial.generation);
      },
    );
    // Drive success is synthetic. The encrypted archive is real and checked
    // independently below, without consulting an account or sending any data.
    return archive!.manifest.id;
  }
}

class _ObservedSource implements DatabaseGate {
  _ObservedSource(this.gate, this.entered, this.proceed);
  final DatabaseGate gate;
  final Completer<void> entered, proceed;
  @override
  Future<T> run<T>(Future<T> Function() action) => gate.run(() async {
    entered.complete();
    await proceed.future;
    return action();
  });
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated backup scheduling fixture required');
  }
  const currentSchema = bool.fromEnvironment('KASIR_M5162_BACKUP');
  const targetSchema = currentSchema ? Schema.version : 67;

  test(
    'M5101 two scheduler engines honor snooze and preserve checkout and SQLCipher snapshot',
    () async {
      final root = await Directory(
        await getDatabasesPath(),
      ).createTemp('m5101-synthetic-');
      final platform = KasirPlatform(
        fixtureNamespace: 'test-m51-${DateTime.now().microsecondsSinceEpoch}',
      );
      final path = '${root.path}/fixture.db';
      DatabaseCoordinator open({int schema = targetSchema}) =>
          DatabaseCoordinator(
            factory: databaseFactory,
            databasePath: path,
            schemaVersion: schema,
            encryption: EncryptedDatabase(
              path,
              platform: platform,
              keyName: 'm5101-db',
            ),
            gate: AndroidDatabaseGate(platform),
          );

      var clockTime = DateTime.utc(2026, 12, 17, 14);
      final clock = StoreClock(now: () => clockTime);
      final legacy = open(schema: currentSchema ? targetSchema : 66);
      try {
        final previous = AppServices(
          legacy,
          clock: clock,
          backupPlatform: platform,
        );
        await previous.management.configure(
          'SYNTHETIC SCHEDULE',
          '0001',
          '0001',
        );
        await previous.management.unlock('0001');
        await previous.inventory.create(
          ProductInput(
            name: 'Synthetic stock',
            sku: 'SCHED1',
            sellingPrice: Rupiah(10000),
          ),
          stockTracking: false,
          referenceCost: CostAmount.fromRupiah(Rupiah(1000)),
        );
      } finally {
        await legacy.close();
      }

      final live = open();
      final worker = open();
      final paid = Completer<void>();
      final releasePayment = Completer<void>();
      final sourceHeld = Completer<void>();
      final allowExport = Completer<void>();
      final outside = Completer<void>();
      final finishArchive = Completer<void>();
      try {
        final app = AppServices(live, clock: clock, backupPlatform: platform);
        final job = AppServices(worker, clock: clock, backupPlatform: platform);
        final frontSignals = ScheduledBackupSignals.android(platform);
        final workerSignals = ScheduledBackupSignals.android(platform);
        final consent = KeystoreDrivePolicy(platform);
        await consent.write(
          const DrivePolicy(
            generation: 'fixture-m5101',
            accountId: 'synthetic-drive',
            email: 'synthetic@example.invalid',
            permissionId: 'synthetic-permission',
            enabled: true,
          ),
        );
        final backups = BackupService(
          worker,
          job.management,
          platform: platform,
          testStage: (stage) async {
            if (stage == 'snapshotExported') {
              outside.complete();
              await finishArchive.future;
            }
          },
        );
        final code = BackupService.newRecoveryCode();
        final archiveJob = _ScheduledArchive(
          backups,
          consent,
          code,
          sourceHeld,
          allowExport,
        );
        BackupScheduler schedule(
          DatabaseCoordinator coordinator,
          ScheduledBackupSignals signals,
        ) => BackupScheduler(
          coordinator,
          archiveJob,
          signals: signals,
          clock: clock,
          retries: KeystoreBackupRetryStore(platform),
          workmanager: _Wakeups(),
        );

        final foreground = schedule(live, frontSignals);
        final headless = schedule(worker, workerSignals);
        final marker = await frontSignals.enterForeground();
        expect(marker, isNotNull);
        final due = (await foreground.currentOccurrence())!;
        expect(
          due.deadline,
          DateTime.utc(2026, 12, 17, 17).millisecondsSinceEpoch,
        );
        expect(await headless.executeDue(), true);
        expect(archiveJob.calls, 0);
        expect(await foreground.choose(due, postpone: true), isNotNull);
        await frontSignals.leaveForeground(marker!);
        expect(await schedule(worker, workerSignals).executeDue(), true);
        expect(archiveJob.calls, 0);
        expect((await headless.currentOccurrence())!.deferred, isTrue);

        final product = (await app.search.scan('SCHED1')).id;
        var cart = await app.cart.open();
        cart = await app.cart.add(cart.id, product);
        final first = cart;
        clockTime = clockTime.add(const Duration(days: 1, hours: 3));
        final overdue = (await foreground.currentOccurrence())!;
        expect(overdue.expired, isTrue);
        expect(overdue.target, due.target);
        final activePayment = frontSignals.payment.run(() async {
          await app.checkout.submit(
            first.id,
            first.revision,
            const CheckoutInput(),
          );
          paid.complete();
          await releasePayment.future;
        });
        await paid.future;
        final pending = headless.executeDue();
        final stop = Stopwatch()..start();
        while (await frontSignals.execution.tryRun(() async {})) {
          expect(stop.elapsed, lessThan(const Duration(seconds: 10)));
          await Future<void>.delayed(const Duration(milliseconds: 25));
        }
        expect(archiveJob.calls, 0);
        expect(await foreground.executeDue(foreground: true), true);
        cart = await app.cart.next(first.id);
        cart = await app.cart.add(cart.id, product);
        final second = cart;
        releasePayment.complete();
        await activePayment;
        await sourceHeld.future.timeout(const Duration(seconds: 35));
        expect(await frontSignals.source.tryRun(() async {}), false);
        var settled = false;
        final queued = app.checkout
            .submit(second.id, second.revision, const CheckoutInput())
            .whenComplete(() => settled = true);
        expect(settled, false);
        allowExport.complete();
        await outside.future.timeout(const Duration(seconds: 55));
        expect(await workerSignals.source.tryRun(() async {}), true);
        expect(await frontSignals.running.tryRun(() async {}), false);
        final sale = await queued;
        final replay = await app.checkout.submit(
          second.id,
          second.revision,
          const CheckoutInput(),
        );
        expect(sale.id, replay.id);
        expect(sale.total.amountMinor, 10000);
        finishArchive.complete();
        expect(await pending, true);
        expect(await headless.executeDue(), true);
        expect(archiveJob.calls, 1);

        final archive = archiveJob.archive!;
        final unpacked = Directory('${root.path}/unpacked');
        final bytes = (await archive.file.length()) + (8 << 20);
        await BackupService.authenticateEnvelope(
          platform,
          archive.file,
          unpacked,
          BackupEnvelope.safeV2,
          code,
          bytes,
        );
        final key = await BackupService.portableDatabaseKey(
          code,
          archive.manifest.id,
          envelope: BackupEnvelope.safeV2,
        );
        final snapshot = await EncryptedDatabase.openFile(
          '${unpacked.path}/database.db',
          key,
          readOnly: true,
        );
        try {
          await EncryptedDatabase.envelopeIntegrity(snapshot);
          await DatabaseValidation.integrity(snapshot);
          expect((await snapshot.query('sale_transactions')).length, 1);
        } finally {
          await snapshot.close();
        }
        await live.read((db) async {
          await DatabaseValidation.integrity(db);
          expect((await db.query('sale_transactions')).length, 2);
          expect(await db.getVersion(), targetSchema);
        });
        await app.management.unlock('0001');
        expect((await app.reports.reconcile()).consistent, true);
        await app.backups.selectMode(BackupMode.simple, acknowledged: true);
        final simple = await app.backups.create();
        final inspected = await app.backups.inspect(simple.file, '');
        expect(inspected.envelope, BackupEnvelope.portableSimple);
        expect(inspected.manifest.id, simple.manifest.id);
        await inspected.dispose();
        debugPrint(
          'M510_PRICING_RESULT ${jsonEncode({'schema': targetSchema, 'fixture': 'scheduled-backup', 'safeArchiveVerified': true, 'simpleArchiveVerified': true, 'checkoutCount': 2, 'snoozeHonored': true, 'duplicatePrevented': true, 'driveTransport': 'synthetic'})}',
        );
      } finally {
        if (!releasePayment.isCompleted) releasePayment.complete();
        if (!allowExport.isCompleted) allowExport.complete();
        if (!finishArchive.isCompleted) finishArchive.complete();
        await worker.close();
        await live.close();
        await platform.removeSecret(KeystoreBackupRetryStore.name);
        await platform.removeSecret('drive-policy-v1');
        await platform.removeSecret('backup-mode-v2');
        await platform.removeSecret('backup-origin-v1');
        await root.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
