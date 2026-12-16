import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/pricing/presentation/adaptive_promotions_screen.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  final fixtures =
      <({Directory directory, DatabaseCoordinator db, AppServices app})>[];

  setUpAll(() async {
    for (final locale in ['id', 'en']) {
      final directory = await Directory.systemTemp.createTemp(
        'kasir_m510_widget_${locale}_',
      );
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${directory.path}/m5_regression_510.db',
      );
      final app = AppServices(db);
      await app.management.configure('SYNTHETIC PROMO UI', '0001', '0001');
      await app.management.unlock('0001');
      fixtures.add((directory: directory, db: db, app: app));
    }
  });

  for (final (language, brightness, add, simulation, save) in [
    ('id', Brightness.light, 'Tambah', 'Simulasi promo', 'Simpan aturan'),
    ('en', Brightness.dark, 'Add', 'Simulate promotion', 'Save rule'),
  ]) {
    testWidgets('M510 $language rule form at 320 px and 2×', (tester) async {
      final fixture = fixtures[language == 'id' ? 0 : 1];
      final app = fixture.app;
      try {
        tester.view
          ..physicalSize = const Size(320, 680)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AppServices>.value(value: app),
              ChangeNotifierProvider(
                create: (_) => ManagementSessionProvider(app.management),
              ),
            ],
            child: MaterialApp(
              locale: Locale(language),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: ThemeData(brightness: brightness),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(2)),
                child: child!,
              ),
              home: const AdaptivePromotionsScreen(),
            ),
          ),
        );
        final addButton = find.widgetWithText(FilledButton, add);
        for (var attempt = 0; attempt < 30; attempt++) {
          if (tester.widget<FilledButton>(addButton).onPressed != null) break;
          await tester.runAsync(
            () async => Future<void>.delayed(const Duration(milliseconds: 25)),
          );
          await tester.pump(const Duration(milliseconds: 30));
        }
        expect(tester.widget<FilledButton>(addButton).onPressed, isNotNull);
        await tester.tap(addButton);
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.widgetWithText(FilledButton, simulation),
          160,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.scrollUntilVisible(
          find.widgetWithText(FilledButton, save),
          160,
          scrollable: find.byType(Scrollable).first,
        );
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await tester.runAsync(() async {
          await fixture.db.close();
          await fixture.directory.delete(recursive: true);
        });
      }
    });
  }
}
