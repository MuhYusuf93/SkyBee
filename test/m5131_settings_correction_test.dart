import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/money/money_field.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/backup/application/drive_authorization.dart';
import 'package:kasir_app/features/backup/presentation/backup_settings_screen.dart';
import 'package:kasir_app/features/labels/presentation/product_label_screen.dart';
import 'package:kasir_app/features/loyalty/domain/loyalty_models.dart';
import 'package:kasir_app/features/loyalty/presentation/loyalty_settings_screen.dart';
import 'package:kasir_app/features/management/application/management_service.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/management/presentation/security_settings_screen.dart';
import 'package:kasir_app/features/payments/domain/payment_rules.dart';
import 'package:kasir_app/features/payments/presentation/payment_settings_screen.dart';
import 'package:kasir_app/features/printer/domain/printer_profile.dart';
import 'package:kasir_app/features/printer/domain/receipt_content.dart';
import 'package:kasir_app/features/printer/presentation/receipt_content_screen.dart';
import 'package:kasir_app/features/settings/presentation/settings_screen.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m5131_settings_ui_fixture.dart';
import 'support/widget_database_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  testWidgets(
    'Drive schedule waits for state, reports failure once, retries and focuses the control',
    (tester) async {
      final firstRead = Completer<String>();
      var reads = 0;
      String? policy;
      await _withSettings(
        tester,
        (ui) async {
          final before = await ui.read(ui.app.backups.overview);
          for (final query in ['jad', 'jadwal backup', 'scheduled backup']) {
            await ui.enter(query);
          }
          expect(reads, 0, reason: 'Typing never loads a Drive account');

          await ui.open(
            'jadwal cadangan',
            'backup.schedule',
            BackupSettingsScreen,
          );
          await waitSettings(tester, () => reads == 1, 'Drive read in flight');
          expect(
            ui.text('scheduledBackupSettings').hitTestable(),
            findsNothing,
          );
          firstRead.completeError(
            PlatformException(code: 'fixture_read_failed'),
          );
          await ui.visible(ui.text('settingsBackupDriveRetry'));
          await tester.pump(const Duration(seconds: 2));
          expect(reads, 1, reason: 'An error must require an explicit retry');
          await tester.tap(ui.text('tryAgain').hitTestable());
          await ui.visible(ui.text('settingsBackupScheduleNeedsDrive'));
          expect(
            ui.text('scheduledBackupSettings').hitTestable(),
            findsNothing,
          );
          expect(ui.text('m5ChooseAccount').hitTestable(), findsOneWidget);
          await ui.back();

          policy = jsonEncode(
            const DrivePolicy(
              generation: 'synthetic',
              accountId: 'fixture',
              email: 'fixture@example.test',
              permissionId: 'fixture',
            ).toJson(),
          );
          await ui.open(
            'backup schedule',
            'backup.schedule',
            BackupSettingsScreen,
          );
          await ui.visible(
            find.ancestor(
              of: ui.text('scheduledBackupSettings'),
              matching: find.byType(ListTile),
            ),
          );
          expect(ui.text('settingsBackupScheduleNeedsDrive'), findsNothing);
          expect(find.byType(Dialog), findsNothing);
          await ui.back();
          await ui.open('restore', 'backup.restore', BackupSettingsScreen);
          await ui.visible(ui.text('m57BackupRestoreFile'));
          await ui.back();
          expect(await ui.read(ui.app.backups.overview), before);
          expect(ui.platformActions, isEmpty);
        },
        driveRead: () {
          reads++;
          if (reads == 1) return firstRead.future;
          if (policy case final value?) return Future.value(value);
          throw PlatformException(code: 'key_missing');
        },
      );
    },
  );

  testWidgets(
    'Owner PIN navigation follows both authorized modes without changing security',
    (tester) async {
      await _withSettings(tester, (ui) async {
        await ui.open(
          'set up PIN',
          'security.owner.pinSetup',
          SecuritySettingsScreen,
        );
        await ui.visible(ui.text('settingsOwnerPinConfigured'));
        expect(
          ui.text('changePinOrRenewRecoveryCode').hitTestable(),
          findsOneWidget,
        );
        expect(ui.text('storeProfileSetupPin').hitTestable(), findsNothing);
        expect(find.byType(Dialog), findsNothing);
        await ui.back();
        await drainWidgetDatabase(tester, () async {
          expect(await ui.app.management.localOwnerMode, isFalse);
          await ui.app.management.reauthenticate('0001', 'security');
          await ui.app.management.enableLocalOwnerMode();
        });
        expect(find.byKey(const ValueKey('management-locked')), findsOneWidget);
        expect(ui.search.hitTestable(), findsNothing);
        await drainWidgetDatabase(tester, ui.session.enterLocalOwner);
        await ui.open(
          'tanpa pin',
          'security.owner.pinSetup',
          SecuritySettingsScreen,
        );
        await ui.visible(ui.text('storeProfileSetupPin'));
        expect(ui.text('storeProfileUseWithoutPin'), findsNothing);
        expect(find.byType(Dialog), findsNothing);
        await ui.back();
        await ui.enter('ubah pin');
        expect(ui.result('security.pin'), findsNothing);
        expect(ui.result('security.owner.pinSetup'), findsOneWidget);
        expect(await ui.read(() => ui.app.management.localOwnerMode), isTrue);
      }, locale: const Locale('id'));
    },
  );

  testWidgets(
    'Administration fields and prerequisite selector are visible in both modes at 320 px and 2×',
    (tester) async {
      tester.view.physicalSize = const Size(320, 920);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _withSettings(tester, (ui) async {
        const route = AdministrationSettingsScreen;
        await ui.open('admin fee', 'payments.admin', route);
        final activation = find.byType(SwitchListTile).hitTestable();
        await ui.visible(activation);
        expect(tester.widget<SwitchListTile>(activation).value, isFalse);
        await ui.back();
        for (final (query, id, label) in [
          ('fixed admin fee', 'fixed', 'm513Fixed'),
          ('tarif biaya admin', 'rate', 'settingsAdminNeedsPercent'),
          ('fee calculation type', 'rule', 'settingsAdminType'),
          ('minimum biaya admin', 'minimum', 'm513Minimum'),
          ('maximum admin fee', 'maximum', 'm513Maximum'),
          ('cakupan biaya admin', 'scope', 'settingsAdminScope'),
          ('nama biaya admin', 'label', 'm513AdminLabel'),
        ]) {
          await ui.open(query, 'payments.admin.$id', route);
          switch (id) {
            case 'rule' || 'scope':
              await ui.visible(ui.dropdown<bool>(label), query);
            case 'rate':
              await ui.visible(ui.text(label), query);
            case 'label':
              await ui.visible(ui.field(label), query);
            default:
              final money = ui.label(label);
              await ui.visible(
                find.byWidgetPredicate(
                  (widget) => widget is MoneyField && widget.label == money,
                ),
                query,
              );
          }
          expect(find.byType(Dialog), findsNothing);
          await ui.back();
        }
        await drainWidgetDatabase(tester, () async {
          final data = await ui.app.paymentSettings.readAdmin();
          expect(data.rule, isNull);
          await ui.app.paymentSettings.saveAdmin(
            AdminRule(
              revision: 0,
              enabled: true,
              label: 'Synthetic charge',
              currency: data.currency,
              rate: 25000,
              minimum: 2000,
              maximum: 5000,
            ),
            generation: ui.app.database.generation,
          );
        });
        final before = await ui.read(
          () async => (await ui.app.paymentSettings.readAdmin()).rule!.encode(),
        );
        await ui.open('fixed admin fee', 'payments.admin.fixed', route);
        await ui.visible(ui.text('settingsAdminNeedsFixed'));
        await ui.back();
        await ui.open('percentage admin fee', 'payments.admin.rate', route);
        await ui.visible(ui.field('m513Rate'));
        await ui.back();
        expect(
          await ui.read(
            () async =>
                (await ui.app.paymentSettings.readAdmin()).rule!.encode(),
          ),
          before,
        );
        await ui.enter('MDR');
        expect(ui.result('payments.methods.mdr'), findsOneWidget);
      });
    },
  );

  testWidgets(
    'Loyalty promo, grace and conditional period open actual controls without saving',
    (tester) async {
      await _withSettings(tester, (ui) async {
        const route = LoyaltySettingsScreen;
        await ui.open('points with promo', 'customers.loyalty.promo', route);
        await ui.visible(ui.text('m512AllowPromo'));
        await ui.back();
        await ui.open(
          'masa tenggang tingkatan',
          'customers.loyalty.grace',
          route,
        );
        await ui.visible(ui.field('m512Grace'));
        await ui.back();
        await ui.open(
          'rolling tier duration',
          'customers.loyalty.rollingMonths',
          route,
        );
        await ui.visible(ui.dropdown<int>('settingsLoyaltyRollingDuration'));
        await ui.back();
        await ui.open(
          'maximum redemption amount',
          'customers.loyalty.field.MaxAmount',
          route,
        );
        await ui.visible(ui.field('m512MaxAmount'));
        await ui.back();
        await ui.open(
          'batas persen tukar poin',
          'customers.loyalty.field.MaxPercent',
          route,
        );
        await ui.visible(ui.field('m512MaxPercent'));
        await ui.back();
        await drainWidgetDatabase(tester, () async {
          final data = await ui.app.loyalty.read();
          expect(data.revision, 0);
          await ui.app.loyalty.save(
            data.revision,
            data.points,
            const TierRules(period: TierPeriod.calendarYear),
          );
        });
        await ui.open(
          'durasi periode bergulir',
          'customers.loyalty.rollingMonths',
          route,
        );
        await ui.visible(ui.text('settingsLoyaltyNeedsRolling'));
        expect(ui.text('settingsLoyaltyRollingDuration'), findsNothing);
        expect(
          find.byType(DropdownButtonFormField<TierPeriod>).hitTestable(),
          findsOneWidget,
        );
        await ui.back();
        final current = await ui.read(ui.app.loyalty.read);
        expect(current.revision, 1);
        expect(current.points.enabled, isFalse);
        expect(current.points.allowPromo, isFalse);
        expect(current.tiers.enabled, isFalse);
        expect(current.tiers.period, TierPeriod.calendarYear);
      }, locale: const Locale('id'));
    },
  );

  testWidgets(
    'Label dimensions find a meaningful prerequisite or a saved printer selector',
    (tester) async {
      await _withSettings(tester, (ui) async {
        await ui.open(
          'jarak antarlabel',
          'receipts.labels',
          ProductLabelScreen,
        );
        await ui.visible(ui.text('m53LabelPrinterMissing'));
        expect(find.byKey(const ValueKey('label-save')), findsNothing);
        await ui.back();
        const device = '00:11:22:33:44:55';
        await drainWidgetDatabase(tester, () async {
          await ui.app.printers.save(
            device,
            'Synthetic printer',
            const PrinterProfile(),
          );
        });
        await ui.open(
          'label dimensions',
          'receipts.labels',
          ProductLabelScreen,
        );
        final printer = find.byType(DropdownButtonFormField<String>);
        await ui.visible(printer);
        expect(find.byKey(const ValueKey('label-widthMm')), findsNothing);
        tester.widget<DropdownButtonFormField<String>>(printer).onChanged!(
          device,
        );
        await waitSettings(
          tester,
          () =>
              find
                  .byKey(const ValueKey('label-save'), skipOffstage: false)
                  .evaluate()
                  .isNotEmpty ||
              find.byKey(const ValueKey('label-widthMm')).evaluate().isNotEmpty,
          'saved printer profile',
        );
        expect(find.byKey(const ValueKey('label-print')), findsNothing);
        await ui.back();
        await drainWidgetDatabase(tester, () async {
          expect(
            await ui.app.database.read((db) => db.query('print_jobs')),
            isEmpty,
          );
          expect(
            await ui.app.database.read((db) => db.query('products')),
            isEmpty,
          );
        });
      });
    },
  );

  testWidgets(
    'Postal code discovery focuses its address prerequisite without editing',
    (tester) async {
      await _withSettings(tester, (ui) async {
        await drainWidgetDatabase(tester, () async {
          final receipt = await ui.app.receiptContent.load();
          await ui.app.receiptContent.save(
            receipt.preferences.withVisibility(
              ReceiptContentOption.address,
              false,
            ),
            expectedMask: receipt.preferences.mask,
            expectedGeneration: receipt.generation,
          );
        });
        await ui.open(
          'include postal code',
          'receipts.visibility.postalCode',
          ReceiptContentScreen,
        );
        await ui.visible(ui.text('settingsReceiptPostalNeedsAddress'));
        expect(
          find.byKey(const ValueKey('receipt-content-postalCode')),
          findsNothing,
        );
        await ui.back();
        final receipt = await ui.read(ui.app.receiptContent.load);
        expect(
          receipt.preferences.includes(ReceiptContentOption.address),
          isFalse,
        );
      });
    },
  );
}

Future<void> _withSettings(
  WidgetTester tester,
  Future<void> Function(_SettingsUi) exercise, {
  Locale locale = const Locale('en'),
  Future<String> Function()? driveRead,
}) async {
  final platformActions = <String>[];
  final history = <Object?, Object?>{};
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(KasirPlatform.channel, (call) async {
    final args = call.arguments as Map<Object?, Object?>?;
    switch (call.method) {
      case 'protectedScreen' || 'storeUiRead':
        return null;
      case 'settingsHistoryRead':
        return history[args?['scope']];
      case 'settingsHistoryWrite':
        history[args?['scope']] = args?['value'];
        return true;
      case 'key':
        if (args?['name'] == 'drive-policy-v1' && driveRead != null) {
          return driveRead();
        }
        throw PlatformException(code: 'key_missing');
      default:
        platformActions.add(call.method);
        throw PlatformException(code: 'unexpected_fixture_action');
    }
  });
  final (root, app) = (await tester.runAsync(() async {
    final root = await Directory.systemTemp.createTemp('m5131_correction_');
    final app = AppServices(
      DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${root.path}/settings.db',
      ),
    );
    await app.management.configure('Synthetic Settings', '0001', '0001');
    await app.management.unlock('0001');
    return (root, app);
  }))!;
  final session = ManagementSessionProvider(app.management);
  try {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppServices>.value(value: app),
          ChangeNotifierProvider<ManagementSessionProvider>.value(
            value: session,
          ),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SettingsScreen(),
        ),
      ),
    );
    final ui = _SettingsUi(tester, app, session, platformActions);
    await waitSettings(
      tester,
      () =>
          ui.search.hitTestable().evaluate().isNotEmpty &&
          tester.widget<TextField>(ui.search).enabled == true,
      'owner Settings ready',
    );
    await exercise(ui);
    expect(tester.takeException(), isNull);
  } finally {
    await tester.pumpWidget(const SizedBox());
    session.dispose();
    await drainWidgetDatabase(tester, () async {
      await app.database.close();
      await root.delete(recursive: true);
    });
    messenger.setMockMethodCallHandler(KasirPlatform.channel, null);
  }
}

class _SettingsUi {
  _SettingsUi(this.tester, this.app, this.session, this.platformActions);
  final WidgetTester tester;
  final AppServices app;
  final ManagementSessionProvider session;
  final List<String> platformActions;
  Type? page;

  Finder get search => find.descendant(
    of: find.byKey(settingsSearchKey),
    matching: find.byType(TextField),
  );
  Finder result(String id) => find.byKey(ValueKey('settings-result-$id'));
  String label(String key) =>
      tr(tester.element(find.byType(page ?? SettingsScreen)), key);
  Finder text(String key) => find.descendant(
    of: find.byType(page ?? SettingsScreen),
    matching: find.text(label(key)),
  );
  Finder field(String key) {
    final expected = label(key);
    return find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.labelText == expected,
    );
  }

  Finder dropdown<T>(String key) {
    final expected = label(key);
    return find.ancestor(
      of: find.byWidgetPredicate(
        (widget) =>
            widget is InputDecorator && widget.decoration.labelText == expected,
      ),
      matching: find.byType(DropdownButtonFormField<T>),
    );
  }

  Future<void> visible(Finder finder, [String? purpose]) => waitSettings(
    tester,
    () => finder.hitTestable().evaluate().isNotEmpty,
    purpose ?? 'visible $finder',
  );

  Future<T> read<T>(Future<T> Function() query) async {
    late T result;
    await drainWidgetDatabase(tester, () async => result = await query());
    return result;
  }

  Future<void> enter(String query) async {
    await tester.enterText(search, query);
    await tester.pump();
  }

  Future<void> open(String query, String id, Type route) async {
    await enter(query);
    final row = result(id);
    expect(row, findsOneWidget, reason: query);
    await tester.ensureVisible(row);
    await tester.tap(row);
    await tester.pump();
    await waitSettings(
      tester,
      () => find.byType(route).evaluate().isNotEmpty,
      query,
    );
    await tester.pump(const Duration(milliseconds: 350));
    page = route;
  }

  Future<void> back() async {
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 350));
    await visible(search);
    page = null;
    expect(find.byType(AlertDialog), findsNothing);
  }
}
