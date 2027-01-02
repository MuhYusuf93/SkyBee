import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/theme.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/inventory/presentation/expiry_handling_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/settings/domain/appearance_preferences.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m574_expiry_scenarios.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  testWidgets(
    'Expiry screens at 320 px, ID/EN, all palettes and brightness modes',
    (tester) async {
      late Directory directory;
      late DatabaseCoordinator db;
      late AppServices app;
      late ManagementSessionProvider session;
      var now = DateTime.utc(2027, 1, 1);
      await tester.runAsync(() async {
        directory = await Directory.systemTemp.createTemp('m574_widget_');
        db = DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: '${directory.path}/m5_regression_57400002_1.db',
        );
        app = AppServices(db, clock: StoreClock(now: () => now));
        session = ManagementSessionProvider(app.management);
        await app.management.configure('Toko Uji', '8417', '8417');
        expect(await session.unlock('8417'), isTrue);
        await expiryProduct(app, 'Susu UHT 250 ml', 8, 8000, '2027-01-03');
        now = DateTime.utc(2027, 1, 3);
      });
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 700);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final semantics = tester.ensureSemantics();

      Future<void> waitFor(Finder target) async {
        final limit = Stopwatch()..start();
        while (target.evaluate().isEmpty && limit.elapsed.inSeconds < 10) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(target, findsAtLeastNWidgets(1));
      }

      Future<void> mount(
        AppearancePalette palette,
        Brightness brightness,
        String language,
      ) async {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider.value(value: app),
              ChangeNotifierProvider.value(value: session),
            ],
            child: MaterialApp(
              key: ValueKey((palette, brightness, language)),
              locale: Locale(language),
              theme: kasirTheme(palette: palette, brightness: brightness),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(1.25)),
                child: child!,
              ),
              home: const ExpiryHandlingScreen(),
            ),
          ),
        );
      }

      try {
        for (final palette in AppearancePalette.values) {
          for (final brightness in Brightness.values) {
            for (final language in ['id', 'en']) {
              await mount(palette, brightness, language);
              await waitFor(find.text('Susu UHT 250 ml'));
              final context = tester.element(find.byType(ExpiryHandlingScreen));
              final labels = AppLocalizations.of(context)!;
              expect(find.text(labels.m574SelectPage), findsOneWidget);
              expect(tester.takeException(), isNull);
              await expectLater(
                tester,
                meetsGuideline(labeledTapTargetGuideline),
              );
              await expectLater(
                tester,
                meetsGuideline(androidTapTargetGuideline),
              );
            }
          }
        }
        final context = tester.element(find.byType(ExpiryHandlingScreen));
        final labels = AppLocalizations.of(context)!;
        await tester.ensureVisible(find.text(labels.m574SelectPage));
        await tester.tap(find.text(labels.m574SelectPage));
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining(labels.m574RemoveStock));
        await waitFor(find.text(labels.m574ConfirmRemoval));
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, labels.m574ConfirmRemoval),
              )
              .onPressed,
          isNull,
        );
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      } finally {
        semantics.dispose();
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(() async {
          session.dispose();
          await db.close();
          await directory.delete(recursive: true);
        });
      }
    },
  );
}
