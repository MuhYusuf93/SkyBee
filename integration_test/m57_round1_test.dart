import 'package:crypto/crypto.dart' as hashes;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kasir_app/features/backup/application/drive_backup_service.dart';
import 'package:kasir_app/features/backup/application/drive_rest.dart';
import '../test/m5_drive_transport_test.dart'
    show PolicyStore, Tokens, Sessions;
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/security/recovery_mnemonic.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/application/completed_snapshot_auth.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/management/domain/session_policy.dart';
import 'package:kasir_app/features/management/presentation/management_gate.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m53_onboarding_widgets_suite.dart';
import '../test/support/m56_redesign_suite.dart';
import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('M5.7 requires an isolated package with paused work');
  }

  test(
    'M57 native safe/simple, authenticated marker, legacy and replacement',
    () async {
      final nonce = DateTime.now().microsecondsSinceEpoch;
      final platform = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
      final foreign = KasirPlatform(fixtureNamespace: 'test-m51-${nonce + 1}');
      final root = await Directory(
        '${await getDatabasesPath()}/m57_backup_$nonce',
      ).create();
      final path = '${root.path}/fixture.db';
      final db = DatabaseCoordinator(
        factory: databaseFactory,
        databasePath: path,
        encryption: EncryptedDatabase(
          path,
          keyName: 'm57-sql',
          platform: platform,
        ),
      );
      final app = AppServices(db, backupPlatform: platform);
      final other = BackupService(db, app.management, platform: foreign);
      const publicPin = '0001';
      final syntheticCode = 'ab' * 32;
      try {
        await app.management.configure(
          'PUBLIC M57 ARCHIVE',
          publicPin,
          publicPin,
        );
        await app.management.unlock(publicPin);
        expect(await app.backups.selectedMode(), BackupMode.safe);
        await platform.saveSecret(BackupMode.safe.keyName, syntheticCode);
        final safe = await app.backups.create();
        expect(await BackupEnvelope.peek(safe.file), BackupEnvelope.safe);

        await app.backups.selectMode(BackupMode.simple);
        final simple = await app.backups.create();
        expect(await BackupEnvelope.peek(simple.file), BackupEnvelope.simple);
        await expectLater(
          app.backups.inspect(safe.file, 'cd' * 32),
          throwsA(anything),
        );
        await expectLater(
          other.inspect(simple.file, ''),
          throwsA(
            isA<FormatException>().having(
              (error) => error.message,
              'reason',
              'm57SimpleKeyUnavailable',
            ),
          ),
        );
        final qr = RecoveryMnemonic.recoveryQr(
          storeId: safe.manifest.storeId,
          entropy: syntheticCode,
        );
        final scanned = await app.backups.inspect(safe.file, qr);
        expect(scanned.summary['name'], 'PUBLIC M57 ARCHIVE');
        await scanned.dispose();
        final typed = await app.backups.inspect(safe.file, syntheticCode);
        expect(typed.manifest.id, safe.manifest.id);

        // Even with the correct recovery key, rewriting Code B fails AEAD.
        final bytes = await safe.file.readAsBytes();
        final altered = File('${root.path}/altered.kasirbackup');
        bytes[15] = 66;
        await altered.writeAsBytes(bytes);
        expect(await BackupEnvelope.peek(altered), BackupEnvelope.simple);
        await expectLater(
          platform.call<bool>('unpackArchive', {
            'input': altered.path,
            'output': '${root.path}/tampered',
            'key': syntheticCode,
            'codeB': 'B',
            'budget': 8 * 1024 * 1024,
          }),
          throwsA(anything),
        );
        expect(await Directory('${root.path}/tampered').exists(), isFalse);
        bytes[13] = 50;
        await altered.writeAsBytes(bytes);
        await expectLater(
          app.backups.inspect(altered, syntheticCode),
          throwsFormatException,
        );

        final raw = '${root.path}/legacy-source';
        await platform.call<bool>('unpackArchive', {
          'input': safe.file.path,
          'output': raw,
          'key': syntheticCode,
          'codeB': 'A',
          'budget': 8 * 1024 * 1024,
        });
        final legacy = File('${root.path}/legacy.kasirbackup');
        await platform.call<bool>('packArchive', {
          'output': legacy.path,
          'key': syntheticCode,
          'manifest': jsonEncode(safe.manifest.values),
          'files': {'database.db': '$raw/database.db'},
        });
        expect(await BackupEnvelope.peek(legacy), BackupEnvelope.legacy);
        final previous = await app.backups.inspect(legacy, syntheticCode);
        expect(previous.manifest.id, safe.manifest.id);
        await previous.dispose();
        await typed.dispose();

        // Use the real Drive downloader with synthetic HTTP responses. Transport
        // verifies digests and keeps the encrypted envelope byte for byte.
        final policy = PolicyStore();
        final remote = {'safe': safe, 'simple': simple};
        final drive = DriveBackupService(
          db,
          app.management,
          app.backups,
          policies: policy,
          transport: () => DriveRest(
            policy,
            Tokens(),
            sessions: Sessions(),
            client: MockClient((request) async {
              if (request.url.path.endsWith('/about')) {
                return http.Response(
                  jsonEncode({
                    'user': {
                      'emailAddress': policy.policy.email,
                      'permissionId': policy.policy.permissionId,
                    },
                  }),
                  200,
                );
              }
              final archive = remote[request.url.pathSegments.last]!;
              final bytes = await archive.file.readAsBytes();
              if (request.url.queryParameters['alt'] == 'media') {
                return http.Response.bytes(bytes, 200);
              }
              return http.Response(
                jsonEncode({
                  'size': '${bytes.length}',
                  'md5Checksum': hashes.md5.convert(bytes).toString(),
                  'appProperties': {
                    'namespace': DriveRest.namespace,
                    'storeId': archive.manifest.storeId,
                    'originId': archive.manifest.originId,
                    'complete': '1',
                    'sha256': hashes.sha256.convert(bytes).toString(),
                  },
                }),
                200,
              );
            }),
          ),
        );
        final driveSafe = await drive.download('safe');
        final driveSimple = await drive.download('simple');
        for (final selection in [driveSafe, driveSimple]) {
          await selection.candidate.release();
        }
        final remoteSafe = await app.backups.inspect(driveSafe.file, qr);
        expect(remoteSafe.manifest.id, safe.manifest.id);
        await remoteSafe.dispose();
        await driveSafe.file.delete();

        final copy = driveSimple.file;
        await CompletedSnapshotAuthenticator(db, platform).authenticate(
          copy,
          simple.manifest,
          authorize: app.management.authorizeCurrent,
        );
        await app.backups.selectMode(BackupMode.safe);
        final candidate = await app.backups.inspect(copy, '');
        expect(candidate.mode, BackupMode.simple);
        await app.management.reauthenticate(publicPin, 'restore');
        await expectLater(
          app.backups.restore(candidate, confirmReplaceAndDrafts: false),
          throwsStateError,
        );
        await app.backups.restore(candidate, confirmReplaceAndDrafts: true);
        expect(app.management.isUnlocked, isFalse);
        await candidate.dispose();
        await app.management.unlock(publicPin);
        expect(await app.settings.storeName(), 'PUBLIC M57 ARCHIVE');
      } finally {
        await db.close();
        for (final alias in [
          'm57-sql',
          'backup-origin-v1',
          'backup-mode-v1',
          BackupMode.safe.keyName,
          BackupMode.simple.keyName,
          'drive-policy-v1',
        ]) {
          await platform.removeSecret(alias);
        }
        await root.delete(recursive: true);
      }
    },
  );

  final factory = EncryptedFixtureFactory();
  group('M57 onboarding', () => m53OnboardingWidgetsSuite(factory));
  group('M57 settings', () => m56RedesignSuite(factory));

  if (const bool.fromEnvironment('KASIR_M57_PHYSICAL_LIFECYCLE')) {
    testWidgets('M57 physical notification shade and timed background', (
      tester,
    ) async {
      final dir = await Directory.systemTemp.createTemp('kasir_m57_lifecycle_');
      final db = DatabaseCoordinator(
        factory: factory,
        databasePath:
            '${dir.path}/m5_regression_${DateTime.now().microsecondsSinceEpoch}.db',
      );
      final app = AppServices(db);
      final probe = _LifecycleProbe();
      try {
        await tester.runAsync(() async {
          await app.management.configure('PUBLIC LIFECYCLE', '0001', '0001');
          await app.management.unlock('0001');
        });
        final session = ManagementSessionProvider(app.management);
        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: session,
            child: const MaterialApp(
              home: ManagementGate(
                child: Scaffold(body: Text('M57_NATIVE_LIFECYCLE_VISIBLE')),
              ),
            ),
          ),
        );
        WidgetsBinding.instance.addObserver(probe);
        Future<void> waitFor(bool Function() condition) async {
          final timeout = Stopwatch()..start();
          while (!condition() &&
              timeout.elapsed < const Duration(seconds: 35)) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 80)),
            );
            await tester.pump();
            expect(
              find.byKey(const ValueKey('management-locked')),
              findsNothing,
            );
          }
          expect(condition(), isTrue);
        }

        debugPrint('M57_PHYSICAL_SHADE_READY');
        await waitFor(
          () =>
              probe.states.contains(AppLifecycleState.inactive) &&
              probe.states.last == AppLifecycleState.resumed &&
              session.unlocked,
        );
        expect(probe.states, isNot(contains(AppLifecycleState.paused)));
        debugPrint(
          'M57_PHYSICAL_SHADE ${probe.states.map((s) => s.name).join(",")}',
        );
        await tester.runAsync(() async {
          await app.management.reauthenticate('0001', 'security');
          await app.management.saveSessionPolicy(SessionPolicy.oneMinute);
        });
        probe.states.clear();
        debugPrint('M57_PHYSICAL_HOME_READY');
        await waitFor(
          () =>
              probe.states.contains(AppLifecycleState.paused) &&
              probe.states.last == AppLifecycleState.resumed &&
              session.unlocked,
        );
        expect(find.text('M57_NATIVE_LIFECYCLE_VISIBLE'), findsOneWidget);
        debugPrint(
          'M57_PHYSICAL_HOME ${probe.states.map((s) => s.name).join(",")}',
        );
        await tester.pumpWidget(const SizedBox());
        session.dispose();
      } finally {
        WidgetsBinding.instance.removeObserver(probe);
        await tester.runAsync(() async {
          await db.close();
          await factory.deleteDatabase(db.databasePath);
          await dir.delete(recursive: true);
        });
      }
    });
  }
}

class _LifecycleProbe with WidgetsBindingObserver {
  final states = <AppLifecycleState>[];

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => states.add(state);
}
