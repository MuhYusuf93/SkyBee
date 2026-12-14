import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/management/application/management_service.dart'
    show LocalOwnerAccess;
import 'package:kasir_app/features/onboarding/domain/onboarding_draft.dart';
import 'package:kasir_app/features/printer/application/printer_settings_service.dart';
import 'package:kasir_app/features/printer/domain/printer_profile.dart';
import 'package:kasir_app/features/printer/presentation/cashier_printer_button.dart';
import 'package:kasir_app/features/printer/presentation/printer_settings_screen.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/features/settings/presentation/store_mode_comparison_values.dart';
import 'package:kasir_app/features/settings/presentation/store_profile_simulation.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m572_cashier_suite.dart';
import 'support/widget_database_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  AppServices open() => AppServices(
    DatabaseCoordinator(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    ),
  );
  Future<AppServices> configured() async {
    final directory = await Directory.systemTemp.createTemp('kasir_d2_');
    final app = AppServices(
      DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${directory.path}/cashier.db',
      ),
    );
    await app.management.configure('Synthetic D2 cashier', '0001', '0001');
    await app.management.unlock('0001');
    return app;
  }

  Future<void> cleanup(AppServices app) async {
    await app.database.close();
    await File(app.database.databasePath).parent.delete(recursive: true);
  }

  m572FavoriteSuite();
  m572CashierMenuSuite(
    configured,
    cleanup,
    platform: TargetPlatform.windows,
    authorize: (app) => app.management.unlock('0001'),
  );

  for (final mode in StoreProfileTemplate.values) {
    test(
      'D-01 ${mode.name} onboarding, preset/reset and shared matrix',
      () async {
        final custom = mode == StoreProfileTemplate.custom;
        final app = open();
        try {
          final draft = await app.onboarding.load(forWizard: true);
          final ready = await app.onboarding.save(
            OnboardingDraft(
              name: 'Synthetic ${mode.name}',
              profileTemplate: mode,
            ),
            step: 2,
            revision: draft.revision,
          );
          await app.onboarding.finishWithoutPin(ready.revision);
          await app.management.enterLocalOwner();
          var profile = await app.settings.storeProfile();
          expect(profile.origin, mode);
          expect(profile.values.ui.debts, custom);
          expect(profile.values.ui.returns, custom);
          expect(profile.values.ui.credit, isTrue);
          final matrix = storeModeComparisonValues(mode);
          final expected = custom ? 'm572SetupOn' : 'm572SetupOff';
          expect(matrix['m572ModeCreditShortcut'], expected);
          expect(matrix['m572ModeReturnsShortcut'], expected);

          final independent = profile.values.ui.copyWith(
            favorites: false,
            credit: false,
            qris: false,
            cashRecording: false,
          );
          await app.settings.saveStoreUiPreferences(
            independent.copyWith(debts: !custom, returns: !custom),
            expectedRevision: profile.revision,
          );
          await app.settings.applyStoreProfile(
            await app.settings.previewStoreProfile(template: mode),
          );
          profile = await app.settings.storeProfile();
          expect(profile.values.ui.debts, custom);
          expect(profile.values.ui.returns, custom);
          expect(profile.values.ui.favorites, isFalse);
          expect(profile.values.ui.checkoutFlags, independent.checkoutFlags);
          await app.settings.saveStoreUiPreferences(
            profile.values.ui.copyWith(debts: !custom, returns: !custom),
            expectedRevision: profile.revision,
          );
          await app.settings.applyStoreProfile(
            await app.settings.previewStoreProfile(reset: true),
          );
          profile = await app.settings.storeProfile();
          expect(profile.values.ui.debts, custom);
          expect(profile.values.ui.returns, custom);
          expect(profile.values.ui.favorites, isFalse);
          expect(profile.values.ui.checkoutFlags, independent.checkoutFlags);
        } finally {
          await app.database.close();
        }
      },
    );
  }

  testWidgets(
    'D-01 simulation renders primary defaults and both entries in More',
    (tester) async {
      for (final mode in StoreProfileTemplate.values) {
        await tester.pumpWidget(
          cashierTestApp(
            StoreProfileSimulation(
              key: ValueKey(mode),
              profile: StoreProfileValues.defaults(mode),
            ),
          ),
        );
        final context = tester.element(find.byType(StoreProfileSimulation));
        await tester.tap(
          find.widgetWithText(ChoiceChip, tr(context, 'cashier')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byType(Chip),
          findsNWidgets(mode == StoreProfileTemplate.custom ? 2 : 0),
        );
        await tester.tap(find.text(tr(context, 'm56More')));
        await tester.pumpAndSettle();
        expect(
          find.widgetWithText(ListTile, tr(context, 'debts')),
          findsOneWidget,
        );
        expect(
          find.widgetWithText(ListTile, tr(context, 'm54SaleReturnStock')),
          findsOneWidget,
        );
      }
    },
  );

  testWidgets('D-02 indicator uses selected live link, events, and lifecycle', (
    tester,
  ) async {
    final previousPlatform = debugDefaultTargetPlatformOverride;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final app = (await tester.runAsync(configured))!;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const device = '02:00:00:00:00:01';
    const usb = 'usb:t:01234567-89ab-cdef-abcd-0123456789ab:0';
    var live = <String, Object>{
      'available': true,
      'enabled': true,
      'connected': false,
    };
    Object? failure;
    final calls = <String>[];
    messenger.setMockMethodCallHandler(KasirPlatform.channel, (call) async {
      calls.add(call.method);
      switch (call.method) {
        case 'usbIdentity':
          return call.arguments['device'];
        case 'btStatus':
        case 'usbStatus':
          if (failure case final error?) throw error;
          return live;
        default:
          throw PlatformException(code: 'unexpected_test_operation');
      }
    });
    const events = EventChannel('kasir_app/printer_status');
    messenger.setMockMethodCallHandler(
      MethodChannel(events.name),
      (_) async => null,
    );
    Future<void> invalidate() => messenger.handlePlatformMessage(
      events.name,
      const StandardMethodCodec().encodeSuccessEnvelope(true),
      null,
    );
    final button = find.byType(CashierPrinterButton);
    Future<void> finishTransition() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
    }

    Future<void> expectStatus(String key) async {
      final context = tester.element(button);
      final expected =
          '${tr(context, 'm51PrinterTitle')} · ${tr(context, key)}';
      await drainWidgetDatabase(tester, () async {
        for (
          var attempt = 0;
          attempt < 180 && find.byTooltip(expected).evaluate().isEmpty;
          attempt++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 15));
        }
      });
      expect(find.byTooltip(expected), findsOneWidget);
    }

    try {
      await tester.pumpWidget(
        Provider<AppServices>.value(
          value: app,
          child: cashierTestApp(const Scaffold(body: CashierPrinterButton())),
        ),
      );
      await expectStatus('m572PrinterUnregistered');
      expect(find.byIcon(Icons.add), findsOneWidget);
      expect(calls, isEmpty);
      await tester.tap(button);
      await finishTransition();
      final setup = find.byType(PrinterSettingsScreen);
      expect(setup, findsOneWidget);
      await drainWidgetDatabase(tester, () async {
        await app.cashierPrinters.save(
          device,
          'Fixture BT',
          const PrinterProfile(),
        );
      });
      Navigator.of(tester.element(setup)).pop();
      await finishTransition();
      await expectStatus('m56PrinterDisconnected');
      expect(find.byType(Badge), findsOneWidget);

      live = {...live, 'connected': true, 'device': '02:00:00:00:00:02'};
      await invalidate();
      await expectStatus('m56PrinterDisconnected');
      live = {...live, 'connected': false, 'connectingDevice': device};
      await invalidate();
      await expectStatus('m5Connecting');
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      live = {
        'available': true,
        'enabled': true,
        'connected': true,
        'device': device,
      };
      await invalidate();
      await expectStatus('m5Connected');

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      await expectStatus('m572PrinterUnknown');
      final before = calls.length;
      live['connected'] = false;
      await invalidate();
      await tester.pump(const Duration(seconds: 2));
      expect(calls.length, before);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await expectStatus('m56PrinterDisconnected');
      live['enabled'] = false;
      await invalidate();
      await expectStatus('m5BluetoothDisabled');
      failure = PlatformException(code: 'platform_io_failed');
      await invalidate();
      await expectStatus('m572PrinterUnknown');
      expect(find.byType(Badge), findsNothing);
      failure = null;
      live = {'available': true, 'enabled': true, 'connected': false};
      await drainWidgetDatabase(tester, () async {
        await app.cashierPrinters.save(
          usb,
          'Fixture USB',
          const PrinterProfile(),
        );
      });
      await invalidate();
      await expectStatus('m56PrinterDisconnected');
      live = {...live, 'connected': true, 'device': usb};
      await invalidate();
      await expectStatus('m5Connected');
      await tester.tap(button);
      await finishTransition();
      expect(
        tester.widget<PrinterSettingsScreen>(setup).initialTransport,
        'usb',
      );
      Navigator.of(tester.element(setup)).pop();
      await finishTransition();
      live = {...live, 'connected': false};
      await invalidate();
      await expectStatus('m56PrinterDisconnected');
      await drainWidgetDatabase(tester, () async {
        await app.cashierPrinters.forget(usb);
        expectSync(
          (await app.cashierPrinters.selectedConnection()).state,
          PrinterConnectionState.unselected,
        );
      });
      await invalidate();
      await expectStatus('m572PrinterUnselected');
      expect(calls.toSet(), {'btStatus', 'usbStatus', 'usbIdentity'});
    } finally {
      await tester.pumpWidget(const SizedBox());
      debugDefaultTargetPlatformOverride = previousPlatform;
      await drainWidgetDatabase(tester, () => cleanup(app));
    }
  });
}
