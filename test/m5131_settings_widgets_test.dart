import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/theme.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/labels/presentation/product_label_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/management/presentation/task_pattern_screen.dart';
import 'package:kasir_app/features/payments/presentation/payment_settings_screen.dart';
import 'package:kasir_app/features/printer/domain/printer_profile.dart';
import 'package:kasir_app/features/settings/domain/settings_registry.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:kasir_app/features/printer/domain/receipt_content.dart';
import 'package:kasir_app/features/settings/presentation/settings_screen.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m5131_settings_ui_fixture.dart';
import 'support/widget_database_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  Future<({Directory root, AppServices app})> fixture() async {
    final root = await Directory.systemTemp.createTemp('m5131_settings_');
    final app = AppServices(
      DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${root.path}/settings.db',
      ),
    );
    await app.management.configure('SYNTHETIC SETTINGS SEARCH', '0001', '0001');
    await app.management.unlock('0001');
    return (root: root, app: app);
  }

  testWidgets('Settings hierarchy shows eleven outlined icons in menu order', (
    tester,
  ) async {
    const expected = {
      SettingsGroup.store: Icons.storefront_outlined,
      SettingsGroup.payments: Icons.point_of_sale_outlined,
      SettingsGroup.taxes: Icons.account_balance_outlined,
      SettingsGroup.catalog: Icons.inventory_2_outlined,
      SettingsGroup.pricing: Icons.local_offer_outlined,
      SettingsGroup.customers: Icons.groups_outlined,
      SettingsGroup.receipts: Icons.print_outlined,
      SettingsGroup.devices: Icons.devices_outlined,
      SettingsGroup.security: Icons.shield_outlined,
    };
    final (app: app, root: root) = (await tester.runAsync(fixture))!;
    final layout = ValueNotifier((const Locale('id'), Brightness.light));
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 920);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(layout.dispose);

    Finder groupTile(SettingsGroup group) =>
        find.byKey(ValueKey('settings-group-${group.name}'));

    void checkIcon(Widget? leading, IconData symbol) {
      expect(leading, isA<Icon>());
      final icon = leading! as Icon;
      expect(icon.icon, symbol);
      expect(icon.size, 24);
      expect(icon.semanticLabel, isNull);
    }

    try {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AppServices>.value(value: app),
            ChangeNotifierProvider(
              create: (_) => ManagementSessionProvider(app.management),
            ),
          ],
          child: ValueListenableBuilder(
            valueListenable: layout,
            builder: (_, mode, _) => MaterialApp(
              locale: mode.$1,
              theme: kasirTheme(brightness: mode.$2),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const SettingsScreen(),
            ),
          ),
        ),
      );
      final about = find.ancestor(
        of: find.byWidgetPredicate(
          (w) => w is Icon && w.icon == Icons.info_outline,
        ),
        matching: find.byType(ListTile),
      );
      final danger = find.byKey(const ValueKey('settings-m53ResetTitle'));
      await waitSettings(
        tester,
        () => tester.widget<ListTile>(danger).onTap != null,
        'owner menu ready',
      );
      for (final language in ['id', 'en']) {
        for (final brightness in Brightness.values) {
          layout.value = (Locale(language), brightness);
          await tester.pumpAndSettle();
          final tiles = tester.widgetList<ExpansionTile>(
            find.byType(ExpansionTile),
          );
          expect(tiles.map((tile) => tile.key), [
            for (final group in expected.keys)
              ValueKey('settings-group-${group.name}'),
          ]);
          for (final MapEntry(key: group, value: symbol) in expected.entries) {
            final finder = groupTile(group);
            final tile = tester.widget<ExpansionTile>(finder);
            checkIcon(tile.leading, symbol);
            expect(
              (tile.title as Text).data,
              tr(tester.element(finder), group.label),
            );
            expect(tile.controller!.isExpanded, isFalse);
          }
          checkIcon(tester.widget<ListTile>(about).leading, Icons.info_outline);
          checkIcon(
            tester.widget<ListTile>(danger).leading,
            Icons.warning_amber_outlined,
          );
          expect(
            (tester.widget<ListTile>(danger).leading as Icon).color,
            Theme.of(tester.element(danger)).colorScheme.error,
          );
          expect(tester.takeException(), isNull);
        }
      }
      tester.view.physicalSize = const Size(720, 320);
      await tester.pumpAndSettle();
      final payments = groupTile(SettingsGroup.payments);
      final paymentsTitle = find.text(
        tr(tester.element(payments), SettingsGroup.payments.label),
      );
      await tester.ensureVisible(paymentsTitle);
      await tester.tap(paymentsTitle.hitTestable());
      await tester.pumpAndSettle();
      expect(
        tester.widget<ExpansionTile>(payments).controller!.isExpanded,
        isTrue,
      );
      final methods = find.byKey(const ValueKey('settings-m513Methods'));
      await tester.ensureVisible(methods);
      await tester.tap(methods);
      await tester.pump();
      await waitSettings(
        tester,
        () => find.byType(PaymentSettingsScreen).evaluate().isNotEmpty,
        'payment methods via group menu',
      );
      await tester.binding.handlePopRoute();
      tester.view.physicalSize = const Size(320, 920);
      await tester.pumpAndSettle();
      expect(
        tester.widget<ExpansionTile>(payments).controller!.isExpanded,
        isTrue,
      );
      await tester.ensureVisible(paymentsTitle);
      await tester.pump();
      await tester.tap(paymentsTitle.hitTestable());
      await tester.pumpAndSettle();
      expect(
        tester.widget<ExpansionTile>(payments).controller!.isExpanded,
        isFalse,
      );
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox());
      await drainWidgetDatabase(tester, () async {
        await app.database.close();
        await root.delete(recursive: true);
      });
    }
  });

  testWidgets(
    'Settings search keeps hierarchy and dirty identity at 320 px and text 2',
    (tester) async {
      tester.view.physicalSize = const Size(320, 920);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final memory = <String, String>{};
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        KasirPlatform.channel,
        (call) async {
          final args = call.arguments as Map<Object?, Object?>?;
          final scope = args?['scope'] as String?;
          switch (call.method) {
            case 'settingsHistoryRead':
              return memory[scope];
            case 'settingsHistoryWrite':
              memory[scope!] = args!['value'] as String;
              return true;
            default:
              return null;
          }
        },
      );
      final (app: app, root: root) = (await tester.runAsync(fixture))!;
      try {
        await exerciseSettingsUi(tester, app, recordPerformance: false);
      } finally {
        await drainWidgetDatabase(tester, () async {
          await app.database.close();
          await root.delete(recursive: true);
        });
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          KasirPlatform.channel,
          null,
        );
      }
    },
  );

  test(
    'footer compare-and-swap preserves concurrent identity edits and visibility',
    () async {
      final (app: app, root: root) = await fixture();
      try {
        final schemaBefore = await app.database.read((sql) => sql.getVersion());
        final before = await app.receiptContent.load();
        final visible = before.preferences.includes(
          ReceiptContentOption.footer,
        );
        await app.settings.save(
          name: 'Synthetic identity edit',
          zone: 'Asia/Jakarta',
          preserveReceiptFooter: true,
        );
        await app.receiptContent.save(
          before.preferences,
          expectedMask: before.preferences.mask,
          expectedGeneration: before.generation,
          footerChange: (expected: before.footer, value: 'Synthetic greeting'),
        );
        expect(await app.settings.storeName(), 'Synthetic identity edit');
        final after = await app.receiptContent.load();
        expect(after.footer, 'Synthetic greeting');
        expect(
          after.preferences.includes(ReceiptContentOption.footer),
          visible,
        );
        await expectLater(
          app.receiptContent.save(
            before.preferences,
            expectedMask: before.preferences.mask,
            expectedGeneration: before.generation,
            footerChange: (expected: before.footer, value: 'Stale greeting'),
          ),
          throwsA(isA<AppError>()),
        );
        await app.settings.save(
          name: 'Synthetic second edit',
          zone: 'Asia/Jakarta',
          preserveReceiptFooter: true,
        );
        expect((await app.receiptContent.load()).footer, 'Synthetic greeting');
        expect(
          await app.database.read((sql) => sql.getVersion()),
          schemaBefore,
        );
      } finally {
        await app.database.close();
        await root.delete(recursive: true);
      }
    },
  );

  test('stock warning and notification edits preserve each other', () async {
    final (app: app, root: root) = await fixture();
    try {
      await app.alerts.configure(enabled: true, days: 5);
      await app.alerts.configure(days: 12);
      expect((await app.alerts.settings())['notifications_enabled'], 1);
      await app.alerts.configure(enabled: false);
      final current = await app.alerts.settings();
      expect(current['notifications_enabled'], 0);
      expect(current['expiry_warning_days'], 12);
    } finally {
      await app.database.close();
      await root.delete(recursive: true);
    }
  });

  testWidgets(
    'Label profile settings save without selecting a product or preparing a print job',
    (tester) async {
      const device = '00:11:22:33:44:55';
      final (app: app, root: root) = (await tester.runAsync(() async {
        final data = await fixture();
        await data.app.printers.save(
          device,
          'Synthetic label printer',
          const PrinterProfile(),
        );
        return data;
      }))!;
      try {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AppServices>.value(value: app),
              ChangeNotifierProvider(
                create: (_) => ManagementSessionProvider(app.management),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: ProductLabelScreen.profiles(),
            ),
          ),
        );
        final printer = find.byType(DropdownButtonFormField<String>);
        await waitSettings(
          tester,
          () => printer.evaluate().isNotEmpty,
          'saved printer selector',
        );
        expect(find.byKey(const ValueKey('label-save')), findsNothing);
        tester.widget<DropdownButtonFormField<String>>(printer).onChanged!(
          device,
        );
        await tester.pump();
        final save = find.byKey(const ValueKey('label-save'));
        final list = find
            .descendant(
              of: find.byType(ProductLabelScreen),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(save, 280, scrollable: list);
        await tester.ensureVisible(save);
        await tester.tap(save);
        await tester.pump();
        await drainWidgetDatabase(tester, () async {
          expect((await app.labels.printer(device)).revision, 1);
          for (final table in ['products', 'print_jobs']) {
            expect(await app.database.read((db) => db.query(table)), isEmpty);
          }
        });
        expect(find.byKey(const ValueKey('label-print')), findsNothing);
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox());
        await drainWidgetDatabase(tester, () async {
          await app.database.close();
          await root.delete(recursive: true);
        });
      }
    },
  );

  testWidgets(
    'Settings drops stale results on replacement and reloads when owner returns',
    (tester) async {
      final (app: app, root: root) = (await tester.runAsync(fixture))!;
      final session = ManagementSessionProvider(app.management);
      try {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AppServices>.value(value: app),
              ChangeNotifierProvider.value(value: session),
            ],
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: SettingsScreen(),
            ),
          ),
        );
        final search = find.byKey(settingsSearchKey);
        final field = find.descendant(
          of: search,
          matching: find.byType(TextField),
        );
        bool ready() =>
            field.evaluate().isNotEmpty &&
            tester.widget<TextField>(field).enabled == true;
        await waitSettings(tester, ready, 'initial owner settings');
        await tester.enterText(field, 'restore');
        await tester.pump();
        final old = find.byKey(
          const ValueKey('settings-result-backup.restore'),
        );
        expect(old, findsOneWidget);
        final initialGeneration = app.database.generation;
        session.lock();
        await drainWidgetDatabase(
          tester,
          () => app.database.maintenance((_) async {}),
        );
        expect(app.database.generation, initialGeneration + 1);
        expect(old, findsNothing);
        await drainWidgetDatabase(tester, () async {
          expect(await session.unlock('0001'), isTrue);
        });
        await waitSettings(tester, ready, 'owner settings after replacement');
        expect(tester.widget<TextField>(field).controller!.text, isEmpty);
        await tester.enterText(field, 'restore');
        await tester.pump();
        expect(old, findsOneWidget);
      } finally {
        await tester.pumpWidget(const SizedBox());
        session.dispose();
        await drainWidgetDatabase(tester, () async {
          await app.database.close();
          await root.delete(recursive: true);
        });
      }
    },
  );

  testWidgets(
    'The operating-model tour opens Store and Operations and finishes in the role editor',
    (tester) async {
      final (app: app, root: root) = (await tester.runAsync(fixture))!;
      var completions = 0;
      try {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AppServices>.value(value: app),
              ChangeNotifierProvider(
                create: (_) => ManagementSessionProvider(app.management),
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: SettingsScreen(
                completeOperatingModelTour: () async {
                  completions++;
                  return true;
                },
              ),
            ),
          ),
        );
        final entry = find.byKey(const ValueKey('settings-m53TaskPattern'));
        await waitSettings(
          tester,
          () =>
              entry.evaluate().isNotEmpty &&
              tester.widget<ListTile>(entry).onTap != null,
          'tour target',
        );
        for (final group in SettingsGroup.values) {
          final tile = tester.widget<ExpansionTile>(
            find.byKey(ValueKey('settings-group-${group.name}')),
          );
          expect(tile.controller!.isExpanded, group == SettingsGroup.store);
        }
        final rootContext = tester.element(find.byType(SettingsScreen));
        final advance = find.text(tr(rootContext, 'm57TourNext'));
        await tester.ensureVisible(advance);
        await tester.tap(advance);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        final editor = find.byType(TaskPatternScreen);
        await waitSettings(
          tester,
          () => editor.evaluate().isNotEmpty,
          'role editor',
        );
        final done = find.text(tr(tester.element(editor), 'm57TourDone'));
        await tester.ensureVisible(done);
        await tester.tap(done);
        await tester.pump();
        expect(completions, 1);
        expect(done, findsNothing);
      } finally {
        await tester.pumpWidget(const SizedBox());
        await drainWidgetDatabase(tester, () async {
          await app.database.close();
          await root.delete(recursive: true);
        });
      }
    },
  );
}
