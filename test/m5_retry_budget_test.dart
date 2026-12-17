import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:workmanager/workmanager.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/features/backup/application/backup_scheduler.dart';
import 'package:kasir_app/features/backup/application/drive_backup_service.dart';
import 'package:kasir_app/features/backup/application/drive_authorization.dart';
import 'package:kasir_app/features/backup/application/drive_rest.dart';
import 'package:kasir_app/features/backup/application/backup_retry_store.dart';

class RetryPolicy implements DrivePolicyStore {
  DrivePolicy value = const DrivePolicy(
    generation: 'synthetic-generation',
    accountId: 'synthetic-account',
    email: 'synthetic@example.invalid',
    permissionId: 'synthetic-permission',
    enabled: true,
  );
  @override
  Future<DrivePolicy> read() async => value;
  @override
  Future<void> write(DrivePolicy policy) async {
    value = policy;
  }
}

class ScheduledBackupStub implements ScheduledDriveBackup {
  @override
  final policies = RetryPolicy();
  final attempts = <(String, bool, int?)>[];
  int get calls => attempts.length;
  DriveFailure? failure = const DriveFailure(
    'driveNetworkUnavailable',
    retryable: true,
  );
  @override
  Future<String> run({
    required String operationKey,
    bool headless = false,
    int? notBeforeTarget,
    String? expectedConsentGeneration,
    DatabaseGate? sourceActivity,
  }) async {
    attempts.add((operationKey, headless, notBeforeTarget));
    if (failure case final error?) throw error;
    return 'synthetic-verified-backup';
  }
}

class QuietWorkmanager extends Fake implements Workmanager {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  String? wrappedState;
  setUp(() {
    wrappedState = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('kasir_app/platform'), (
          call,
        ) async {
          expect(call.arguments['name'], 'backup-retry-v1');
          if (call.method == 'key') {
            if (wrappedState == null) {
              throw PlatformException(code: 'key_missing');
            }
            return wrappedState;
          }
          if (call.method == 'saveSecret') {
            wrappedState = call.arguments['secret'] as String;
            return true;
          }
          throw PlatformException(code: 'unexpected_fixture_call');
        });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('kasir_app/platform'),
          null,
        ),
  );
  test(
    'wrapped retry budget survives store reopen and resets only for a new target or consent generation',
    () async {
      const first = KeystoreBackupRetryStore();
      expect(await first.claim('generation-a', 100, 3), 1);
      expect(await first.claim('generation-a', 100, 3), 2);
      expect(
        await const KeystoreBackupRetryStore().claim('generation-a', 100, 3),
        3,
      );
      expect(
        await const KeystoreBackupRetryStore().claim('generation-a', 100, 3),
        isNull,
      );
      expect(await first.claim('generation-a', 200, 3), 1);
      expect(await first.claim('generation-b', 200, 3), 1);
      wrappedState =
          '{"generation":"generation-b","target":200,"attempts":999}';
      final invalid = wrappedState;
      await expectLater(
        first.claim('generation-b', 200, 3),
        throwsFormatException,
      );
      expect(wrappedState, invalid);
    },
  );

  test(
    'authorization failure completes the target without a retry or false success',
    () async {
      final folder = await Directory.systemTemp.createTemp('kasir_retry_auth_');
      final database = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${folder.path}/fixture.db',
      );
      try {
        await AppServices(
          database,
        ).management.configure('Synthetic auth status', '0001', '0001');
        final drive = ScheduledBackupStub()
          ..failure = const DriveFailure('driveNeedsAuthorization');
        final clock = StoreClock(now: () => DateTime.utc(2026, 10, 16, 14, 5));
        for (var call = 0; call < 3; call++) {
          expect(
            await BackupScheduler(
              database,
              drive,
              workmanager: QuietWorkmanager(),
              clock: clock,
            ).executeDue(),
            true,
          );
        }
        expect(drive.calls, 1);
        final row = (await database.read(
          (db) => db.query('backup_schedule'),
        )).single;
        expect(row['last_success'], isNull);
        expect(row['error_code'], 'driveNeedsAuthorization');
        expect(
          row['next_target'],
          DateTime.utc(2026, 10, 17, 14).millisecondsSinceEpoch,
        );
      } finally {
        await database.close();
        await folder.delete(recursive: true);
      }
    },
  );
  test(
    'successful automatic retry completes the same target exactly once',
    () async {
      final folder = await Directory.systemTemp.createTemp('kasir_retry_ok_');
      final database = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${folder.path}/fixture.db',
      );
      try {
        await AppServices(
          database,
        ).management.configure('Synthetic scheduled retry', '0001', '0001');
        final drive = ScheduledBackupStub();
        var currentTime = DateTime.utc(2026, 10, 16, 14, 5);
        final due = DateTime.utc(2026, 10, 16, 14).millisecondsSinceEpoch;
        BackupScheduler scheduler() => BackupScheduler(
          database,
          drive,
          workmanager: QuietWorkmanager(),
          clock: StoreClock(now: () => currentTime),
        );
        Future<Map<String, Object?>> scheduleRow() async =>
            (await database.read((db) => db.query('backup_schedule'))).single;

        expect(await scheduler().executeDue(), isFalse);
        final failed = await scheduleRow();
        expect(failed['last_success'], isNull);
        expect(failed['next_target'], due);
        expect(failed['error_code'], 'driveNetworkUnavailable');

        drive.failure = null;
        expect(await scheduler().executeDue(), isTrue);
        expect(drive.calls, 1);
        currentTime = currentTime.add(const Duration(minutes: 15));
        expect(await scheduler().executeDue(), isTrue);
        final completed = await scheduleRow();
        expect(completed['last_success'], currentTime.millisecondsSinceEpoch);
        expect(
          completed['next_target'],
          DateTime.utc(2026, 10, 17, 14).millisecondsSinceEpoch,
        );
        expect(completed['error_code'], isNull);
        expect(await scheduler().executeDue(), isTrue);
        final expectedAttempt = ('auto:$due:synthetic-generation', true, due);
        expect(drive.attempts, [expectedAttempt, expectedAttempt]);
      } finally {
        await database.close();
        await folder.delete(recursive: true);
      }
    },
  );
  test(
    'automatic daily retries stop after three failures across scheduler restarts',
    () async {
      final folder = await Directory.systemTemp.createTemp('kasir_retry_');
      final database = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${folder.path}/fixture.db',
      );
      try {
        await AppServices(
          database,
        ).management.configure('Synthetic retry budget', '0001', '0001');
        final drive = ScheduledBackupStub();
        var time = DateTime.utc(2026, 10, 16, 14, 5);
        final clock = StoreClock(now: () => time);
        for (var attempt = 0; attempt < 5; attempt++) {
          await BackupScheduler(
            database,
            drive,
            workmanager: QuietWorkmanager(),
            clock: clock,
          ).executeDue();
          time = time.add(const Duration(minutes: 15));
        }
        expect(drive.calls, 3);
        final row = (await database.read(
          (db) => db.query('backup_schedule'),
        )).single;
        expect(row['last_success'], isNull);
        expect(
          row['next_target'],
          DateTime.utc(2026, 10, 17, 14).millisecondsSinceEpoch,
        );
        expect(row['error_code'], 'driveRetryLimitReached');
      } finally {
        await database.close();
        await folder.delete(recursive: true);
      }
    },
  );
}
