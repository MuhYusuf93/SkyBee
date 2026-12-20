import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/tax/application/tax_store.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/settings/presentation/settings_screen.dart';
import 'package:kasir_app/features/tax/presentation/tax_settings_screen.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'support/m5131_settings_ui_fixture.dart';
import 'support/widget_database_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  testWidgets(
    'M514 mode-only staging keeps the explicit rule in a cancellable review',
    (tester) async {
      final (root, app, sku) = (await tester.runAsync(() async {
        final root = await Directory.systemTemp.createTemp('m514_assignments_');
        final app = AppServices(
          DatabaseCoordinator(
            factory: databaseFactoryFfi,
            databasePath: '${root.path}/fixture.db',
          ),
        );
        await app.management.configure(
          'SYNTHETIC CLASSIFICATION',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
        final product = await app.inventory.create(
          ProductInput(
            name: 'Synthetic assigned item',
            sellingPrice: Rupiah(100000),
          ),
        );
        final owner = TaxSettings(app.paymentSettings);
        final p = await owner.load()
          ..enabled = true
          ..pkp = PkpStatus.nonPkp
          ..fallback = 'base'
          ..admin = 'outside';
        p.rules.add(
          const TaxRule('base', 'Fixture charge', TaxKind.custom, 500),
        );
        final edits = {
          'product:${product.value}': (rule: 'outside', inclusive: true),
        };
        await owner.confirm(p, edits, (await owner.preview(p, edits)).proof);
        return (root, app, product);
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
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: TaxSettingsScreen(product: sku.value),
            ),
          ),
        );
        final stage = find.widgetWithText(FilledButton, 'Apply (1)');
        await waitSettings(
          tester,
          () => stage.evaluate().isNotEmpty,
          'Classification editor',
        );
        await waitSettings(
          tester,
          () => find.textContaining('Saved rule').evaluate().isNotEmpty,
          'Saved classification',
        );
        expect(tester.widget<FilledButton>(stage).onPressed, isNull);
        final mode = find.byKey(
          const ValueKey<(String, String?)>((
            'Prices include tax (inclusive)',
            ':keep',
          )),
        );
        await tester.tap(mode);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Exclusive').last);
        await tester.pumpAndSettle();
        await tester.tap(stage);
        await tester.pumpAndSettle();
        final review = find.widgetWithText(FilledButton, 'Review changes');
        await tester.ensureVisible(review);
        await tester.tap(review);
        final dialog = find.byType(AlertDialog);
        await waitSettings(
          tester,
          () => dialog.evaluate().isNotEmpty,
          'Review',
        );
        expect(find.textContaining('Outside scope'), findsWidgets);
        expect(find.textContaining('Exclusive'), findsWidgets);
        await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
        await tester.pump(const Duration(milliseconds: 350));
        expect(dialog, findsNothing);
        expect(tester.widget<FilledButton>(review).onPressed, isNotNull);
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

  testWidgets('M514 bilingual search opens activation at 320px and 2x text', (
    tester,
  ) async {
    final (root, app) = (await tester.runAsync(() async {
      final root = await Directory.systemTemp.createTemp('m514_widgets_');
      final app = AppServices(
        DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: '${root.path}/fixture.db',
        ),
      );
      await app.management.configure('SYNTHETIC TAX', '0001', '0001');
      await app.management.unlock('0001');
      return (root, app);
    }))!;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 850);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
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
            locale: Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SettingsScreen(),
          ),
        ),
      );
      final search = find.byKey(settingsSearchKey);
      final editor = find.descendant(
        of: search,
        matching: find.byType(TextField),
      );
      await waitSettings(
        tester,
        () =>
            editor.evaluate().isNotEmpty &&
            tester.widget<TextField>(editor).enabled == true,
        'Enabled Settings search',
      );
      await tester.enterText(editor, 'tax activation');
      await tester.pump(const Duration(milliseconds: 350));
      const id = ValueKey('settings-result-tax.enabled');
      await waitSettings(
        tester,
        () => find.byKey(id).evaluate().isNotEmpty,
        'Tax activation alias',
      );
      await tester.ensureVisible(find.byKey(id));
      await tester.tap(find.byKey(id));
      final toggle = find.descendant(
        of: find.byType(TaxSettingsScreen),
        matching: find.widgetWithText(
          SwitchListTile,
          'Aktifkan manajemen pajak',
        ),
      );
      await waitSettings(
        tester,
        () => toggle.evaluate().isNotEmpty,
        'Tax settings destination',
      );
      expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
      expect(find.text('Konfigurasi pajak'), findsOneWidget);
      expect(find.text('Status pajak toko'), findsNothing);
      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );
      navigator.pop();
      await tester.pumpAndSettle();
      await tester.enterText(editor, 'pkp');
      await tester.pump(const Duration(milliseconds: 350));
      const profileResult = ValueKey('settings-result-tax.profile');
      await waitSettings(
        tester,
        () => find.byKey(profileResult).evaluate().isNotEmpty,
        'Store tax status search destination',
      );
      await tester.ensureVisible(find.byKey(profileResult));
      await tester.tap(find.byKey(profileResult));
      await waitSettings(
        tester,
        () => find
            .descendant(
              of: find.byType(TaxSettingsScreen),
              matching: find.text('Status pajak toko'),
            )
            .evaluate()
            .isNotEmpty,
        'Expanded tax configuration after search',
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
}
