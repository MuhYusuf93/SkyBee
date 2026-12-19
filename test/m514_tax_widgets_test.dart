import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:kasir_app/app/app_services.dart';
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
