import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/theme.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/installation_identity.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/cashier/presentation/cashier_screen.dart';
import 'package:kasir_app/features/management/application/management_service.dart';
import 'package:kasir_app/features/management/presentation/management_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/management/presentation/pin_screen.dart';
import 'package:kasir_app/features/management/presentation/security_settings_screen.dart';
import 'package:kasir_app/features/settings/domain/appearance_preferences.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:kasir_platform/kasir_platform.dart';

import '../test/support/m5131_settings_ui_fixture.dart' show waitSettings;
import '../test/support/widget_database_fixture.dart';
import 'support/encrypted_fixture_factory.dart';

const _ownerPin = '8041';
const _warehousePin = '3062';
const _uiOnly = bool.fromEnvironment('KASIR_PIN_FREE_UI_ONLY');

Future<AppError?> _appError(Future<void> action) async {
  try {
    await action;
    return null;
  } on AppError catch (error) {
    return error;
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Requires the isolated Android integration package');
  }

  for (final language in ['id', 'en']) {
    testWidgets('independent routine access and fresh PIN ($language)', (
      tester,
    ) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      const channel = KasirPlatform.channel;
      // Suppress the completed tour without writing to the retained fixture's
      // device preferences. All other calls still go to the Android plugin.
      messenger.setMockMessageHandler(channel.name, (message) async {
        if (message != null &&
            channel.codec.decodeMethodCall(message).method == 'storeUiRead') {
          return channel.codec.encodeSuccessEnvelope(1);
        }
        return await messenger.delegate.send(channel.name, message);
      });
      addTearDown(() => messenger.setMockMessageHandler(channel.name, null));
      final labels = lookupAppLocalizations(Locale(language));
      final factory = EncryptedFixtureFactory();
      final navigator = GlobalKey<NavigatorState>();
      final boundary = GlobalKey();
      final observer = RouteObserver<ModalRoute<dynamic>>();
      if (language == 'en') {
        tester.view.physicalSize = Size(
          320 * tester.view.devicePixelRatio,
          tester.view.physicalSize.height,
        );
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      }
      late DatabaseCoordinator database;
      late AppServices app;
      late String root;

      Finder label(String key) => find.text(localizedMessage(labels, key));
      Future<void> show(Finder finder) async {
        if (finder.evaluate().isEmpty &&
            find.byType(AlertDialog).evaluate().isEmpty) {
          final securityList = find.descendant(
            of: find.byType(SecuritySettingsScreen),
            matching: find.byType(Scrollable),
          );
          if (securityList.hitTestable().evaluate().length == 1) {
            tester
                .state<ScrollableState>(securityList.hitTestable())
                .position
                .jumpTo(0);
            await tester.pump();
          }
        }
        await waitSettings(
          tester,
          () => finder.evaluate().isNotEmpty,
          '$finder',
        );
        if (finder.hitTestable().evaluate().isEmpty) {
          await tester.ensureVisible(finder.first);
        }
        await tester.pump(const Duration(milliseconds: 400));
        expect(finder.hitTestable(), findsWidgets);
      }

      Future<void> tap(Finder finder) async {
        await show(finder);
        await tester.tap(finder.hitTestable().first);
        await tester.pump();
      }

      Future<void> enterPin(String pin) async {
        final screen = find.byType(PinScreen);
        await waitSettings(
          tester,
          () => screen.evaluate().isNotEmpty,
          'PIN screen',
        );
        for (final digit in pin.split('')) {
          await tap(find.byKey(ValueKey('pin-key-$digit')));
        }
        await waitSettings(
          tester,
          () => screen.evaluate().isEmpty,
          'PIN accepted',
        );
        await tester.pump(const Duration(milliseconds: 400));
      }

      Future<void> openRole(String key, {String? pin}) async {
        await tap(find.byTooltip(localizedMessage(labels, 'manage')));
        await tap(label(key));
        if (pin != null) await enterPin(pin);
        await waitSettings(
          tester,
          () => find.byType(ManagementScreen).evaluate().isNotEmpty,
          'role destination',
        );
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(PinScreen), findsNothing);
      }

      Future<void> back() async {
        navigator.currentState!.pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }

      Future<void> openSecurity() async {
        final settings = find.widgetWithText(
          ListTile,
          localizedMessage(labels, 'storeSettings'),
        );
        if (settings.evaluate().isEmpty) {
          final managementList = find.descendant(
            of: find.byType(ManagementScreen),
            matching: find.byType(Scrollable),
          );
          await tester.scrollUntilVisible(
            settings,
            180,
            scrollable: managementList.first,
            maxScrolls: 20,
          );
        }
        await tap(settings);
        await tap(find.byKey(const ValueKey('settings-group-security')));
        await tap(find.byKey(const ValueKey('settings-m51Security')));
        await waitSettings(
          tester,
          () => find.byType(SecuritySettingsScreen).evaluate().isNotEmpty,
          'security settings',
        );
      }

      Future<void> changePolicy(
        String action,
        String next, {
        bool enable = true,
      }) async {
        await tap(label(action));
        if (enable) {
          await tap(
            find.descendant(
              of: find.byType(AlertDialog),
              matching: label('continueAction'),
            ),
          );
        }
        await enterPin(_ownerPin);
        await show(label(next));
      }

      Future<void> capture(String state) async {
        await tester.pump(const Duration(milliseconds: 400));
        final render =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final frame = await render.toImage(pixelRatio: 1.5);
          try {
            final png = (await frame.toByteData(
              format: ui.ImageByteFormat.png,
            ))!;
            final stamp = DateTime.now().microsecondsSinceEpoch;
            final name = 'pin-free-$language-$state-$stamp.png';
            await File('$root/$name').writeAsBytes(
              png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
            );
            debugPrint('PIN_FREE_SCREENSHOT $name');
          } finally {
            frame.dispose();
          }
        });
      }

      await drainWidgetDatabase(tester, () async {
        root = await factory.getDatabasesPath();
        final path =
            '$root/m5_regression_${DateTime.now().microsecondsSinceEpoch}.db';
        final previous = DatabaseCoordinator(
          factory: factory,
          databasePath: path,
          schemaVersion: 92,
          gate: const AndroidDatabaseGate(),
        );
        final existing = AppServices(previous);
        await existing.management.configure('Fixture', _ownerPin, _ownerPin);
        await existing.management.reauthenticate(_ownerPin, 'security');
        await existing.management.setTaskPattern(
          3,
          warehousePin: _warehousePin,
          confirmation: _warehousePin,
        );
        await previous.close();
        database = DatabaseCoordinator(
          factory: factory,
          databasePath: path,
          gate: const AndroidDatabaseGate(),
        );
        app = AppServices(database);
        expectSync(
          await app.management.allowsPinFreeRoleEntry(ManagementRole.owner),
          isFalse,
        );
        expectSync(
          await app.management.allowsPinFreeRoleEntry(ManagementRole.warehouse),
          isFalse,
        );
      });

      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          RepaintBoundary(
            key: boundary,
            child: MultiProvider(
              providers: [
                Provider.value(value: app),
                Provider<RouteObserver<ModalRoute<dynamic>>>.value(
                  value: observer,
                ),
                ChangeNotifierProvider(
                  create: (_) => ManagementSessionProvider(app.management),
                ),
              ],
              child: MaterialApp(
                navigatorKey: navigator,
                navigatorObservers: [observer],
                locale: Locale(language),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                theme: kasirTheme(
                  palette: language == 'id'
                      ? AppearancePalette.emerald
                      : AppearancePalette.plum,
                  brightness: language == 'id'
                      ? Brightness.light
                      : Brightness.dark,
                ),
                debugShowCheckedModeBanner: false,
                home: const CashierScreen(),
              ),
            ),
          ),
        );

        await openRole('m53OwnerRole', pin: _ownerPin);
        await openSecurity();
        for (final key in [
          'managementOwnerStartWithoutPin',
          'managementWarehouseStartWithoutPin',
        ]) {
          final control = find.widgetWithText(
            ListTile,
            localizedMessage(labels, key),
          );
          await show(control);
          expect(tester.getSize(control).height, greaterThanOrEqualTo(48));
          expect(
            find.bySemanticsLabel(RegExp(localizedMessage(labels, key))),
            findsWidgets,
          );
        }
        await show(label('managementWarehouseStartWithoutPin'));
        await capture('initial');
        await tap(label('managementOwnerStartWithoutPin'));
        await tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: label('cancel'),
          ),
        );
        await show(label('managementOwnerStartWithoutPin'));
        expect(find.byType(PinScreen), findsNothing);

        await changePolicy(
          'managementWarehouseStartWithoutPin',
          'managementWarehouseRequirePin',
        );
        expect(label('managementOwnerStartWithoutPin'), findsOneWidget);
        await back();
        await back();
        await back();
        await openRole('m53WarehouseRole');
        expect(app.management.role, ManagementRole.warehouse);
        expect(label('storeSettings'), findsNothing);
        await drainWidgetDatabase(tester, () async {
          await app.management.authorizeCurrent(
            capability: ManagementCapability.inventory,
          );
          expectSync(
            await _appError(app.management.authorizeCurrent()),
            isA<AppError>(),
          );
        });
        app.management.lock();
        await tap(label('storeProfileContinueLocal'));
        await waitSettings(
          tester,
          () => app.management.role == ManagementRole.warehouse,
          'warehouse PIN-free reentry',
        );
        expect(find.byType(PinScreen), findsNothing);
        await back();

        await openRole('m53OwnerRole', pin: _ownerPin);
        await openSecurity();
        await changePolicy(
          'managementOwnerStartWithoutPin',
          'managementOwnerRequirePin',
        );
        await show(label('managementWarehouseRequirePin'));
        await capture('both-enabled');
        await back();
        await back();
        await back();
        await openRole('m53OwnerRole');
        expect(app.management.role, ManagementRole.owner);
        await drainWidgetDatabase(tester, () async {
          await app.management.evaluateResume();
          expectSync(app.management.isUnlocked, isTrue);
          expectSync(
            (await _appError(
              app.management.setPinFreeRoleEntry(
                ManagementRole.warehouse,
                false,
              ),
            ))?.message,
            'm51FreshAuthenticationRequired',
          );
        });
        await openSecurity();
        await changePolicy(
          'managementWarehouseRequirePin',
          'managementWarehouseStartWithoutPin',
          enable: false,
        );
        expect(label('managementOwnerRequirePin'), findsOneWidget);
        await back();
        await back();
        await back();
        await openRole('m53WarehouseRole', pin: _warehousePin);
        await back();
        await openRole('m53OwnerRole');
        await drainWidgetDatabase(tester, () async {
          // Android restore changes this pointer before activating the database.
          await database.transaction(
            (sql) => InstallationIdentity.restored(
              sql,
              DateTime.now().millisecondsSinceEpoch,
            ),
          );
          expectSync(
            await app.management.allowsPinFreeRoleEntry(ManagementRole.owner),
            isFalse,
          );
          expectSync(
            await _appError(app.management.authorizeCurrent()),
            isA<AppError>(),
          );
          await app.management.unlock(_ownerPin);
          expectSync(app.management.role, ManagementRole.owner);
          await app.management.reauthenticate(_ownerPin, 'security');
          await app.management.setTaskPattern(1);
          await app.management.reauthenticate(_ownerPin, 'security');
          await app.management.enableLocalOwnerMode();
          await app.management.enterLocalOwner();
          await app.management.evaluateResume();
          expectSync(app.management.usesLocalOwnerGrant, isTrue);
        });
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
        await tester.pumpWidget(const SizedBox());
        await drainWidgetDatabase(tester, database.close);
      }
    });
  }
  if (!_uiOnly) {
    test(
      'portable Android restore retains both PINs and clears PIN-free entry',
      () async {
        final nonce = DateTime.now().microsecondsSinceEpoch;
        final root = await getDatabasesPath();
        final platform = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
        Future<DatabaseCoordinator> openFixture(String role) async {
          final directory = await Directory(
            '$root/m5_pin_free_backup_${nonce}_$role',
          ).create();
          final path = '${directory.path}/fixture.db';
          return DatabaseCoordinator(
            factory: databaseFactory,
            databasePath: path,
            gate: const AndroidDatabaseGate(),
            encryption: EncryptedDatabase(
              path,
              platform: platform,
              keyName: 'test-backup-$role-$nonce',
            ),
          );
        }

        final sourceDb = await openFixture('source');
        final targetDb = await openFixture('target');
        final source = AppServices(sourceDb);
        final target = AppServices(targetDb);
        final backup = BackupService(
          sourceDb,
          source.management,
          platform: platform,
        );
        final restore = BackupService(
          targetDb,
          target.management,
          platform: platform,
        );
        PortableBackup? archive, safety;
        BackupInspection? incoming;
        try {
          await source.management.configure(
            'Fixture source',
            _ownerPin,
            _ownerPin,
          );
          await source.management.reauthenticate(_ownerPin, 'security');
          await source.management.setTaskPattern(
            3,
            warehousePin: _warehousePin,
            confirmation: _warehousePin,
          );
          for (final role in ManagementRole.values) {
            await source.management.reauthenticate(
              _ownerPin,
              PinFreeRoleAccess.freshPurpose,
            );
            await source.management.setPinFreeRoleEntry(role, true);
            expect(
              await source.management.allowsPinFreeRoleEntry(role),
              isTrue,
            );
          }
          final code = 'ab' * 32;
          await source.management.reauthenticate(_ownerPin, 'recovery');
          await backup.confirmRecovery(code, code);
          archive = await backup.create();
          expect(archive.manifest.schema, Schema.version);

          const targetPin = '5926';
          await target.management.configure(
            'Fixture target',
            targetPin,
            targetPin,
          );
          await target.management.reauthenticate(targetPin, 'restore');
          incoming = await restore.inspect(archive.file, code);
          safety = await restore.restore(
            incoming,
            confirmReplaceAndDrafts: true,
          );
          expect(
            await targetDb.read((db) => db.query('management_pin_free_entry')),
            isEmpty,
          );
          for (final role in ManagementRole.values) {
            expect(
              await target.management.allowsPinFreeRoleEntry(role),
              isFalse,
            );
            await target.management.unlock(
              role == ManagementRole.owner ? _ownerPin : _warehousePin,
              role: role,
            );
            expect(target.management.role, role);
          }
        } finally {
          await incoming?.dispose();
          await sourceDb.close();
          await targetDb.close();
          for (final db in [sourceDb, targetDb]) {
            await deleteDatabase(db.databasePath);
          }
          for (final snapshot in [archive, safety]) {
            if (snapshot != null && await snapshot.file.exists()) {
              await snapshot.file.delete();
            }
          }
        }
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }
  tearDownAll(
    () => debugPrint(
      'PIN_FREE_RESULT {"languages":2,"migrationFrom":92,"migrationTo":${Schema.version},"portableRestore":${!_uiOnly}}',
    ),
  );
}
