import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/settings/presentation/currency_selector.dart';
import 'package:kasir_app/features/settings/presentation/settings_provider.dart';
import 'package:kasir_app/features/settings/presentation/settings_screen.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';

import 'widget_database_fixture.dart';

/// Uses the real owner settings route with an already isolated database.
void m572SettingsExpansionSuite(
  Future<AppServices> Function() fixture,
  Future<void> Function(AppServices) disposeFixture,
) {
  testWidgets(
    'D-07 Settings hierarchy preserves identity across routes and rebuilds',
    (tester) async {
      final app = (await tester.runAsync(fixture))!;
      final navigator = GlobalKey<NavigatorState>();
      final presentation = ValueNotifier((const Locale('id'), ThemeMode.light));
      Future<void> frame() async {
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();
      }

      final errors = FlutterError.onError;
      var seenError = false;
      // Retain the first full framework exception before secondary build errors.
      FlutterError.onError = (details) {
        if (!seenError) {
          seenError = true;
          debugPrintSynchronously(
            'D07_FIRST_EXCEPTION\n${details.exceptionAsString()}\n${details.stack}',
          );
        }
        errors?.call(details);
      };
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
              valueListenable: presentation,
              builder: (_, current, _) => MaterialApp(
                navigatorKey: navigator,
                locale: current.$1,
                themeMode: current.$2,
                darkTheme: ThemeData.dark(),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: const Scaffold(),
              ),
            ),
          ),
        );
        unawaited(
          navigator.currentState!.push<void>(
            MaterialPageRoute(builder: (_) => const SettingsScreen()),
          ),
        );
        await frame();
        final state = tester
            .element(find.byType(CurrencySelector, skipOffstage: false))
            .read<SettingsProvider>();
        await drainWidgetDatabase(tester, () async {
          while (state.busy) {
            await Future<void>.delayed(const Duration(milliseconds: 20));
          }
        });
        await frame();

        BuildContext settings() => tester.element(find.byType(SettingsScreen));
        final settingsRoute = ModalRoute.of(settings())!;
        Finder text(String key) => find.text(tr(settings(), key));
        final list = find
            .descendant(
              of: find.byType(SettingsScreen),
              matching: find.byType(Scrollable),
            )
            .first;
        Finder nameField() => find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.labelText == tr(settings(), 'storeName'),
        );
        Future<void> tap(Finder target) async {
          if (target.evaluate().isEmpty) {
            await tester.scrollUntilVisible(target, 180, scrollable: list);
          }
          await tester.ensureVisible(target);
          await tester.pump();
          await tester.tap(target.hitTestable());
          await frame();
        }

        await tap(text('settingsStoreOperations'));
        expect(tester.takeException(), isNull);
        const draft = 'Synthetic unsaved shop name';
        await tester.ensureVisible(nameField());
        await tester.enterText(nameField(), draft);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await frame();
        for (var index = 0; index < 3; index++) {
          await tap(text('settingsStoreOperations'));
          expect(nameField().hitTestable(), findsNothing);
          await tap(text('settingsStoreOperations'));
          expect(tester.widget<TextField>(nameField()).controller!.text, draft);
        }
        await drainWidgetDatabase(tester, state.load);
        presentation.value = (const Locale('en'), ThemeMode.dark);
        await frame();
        expect(tester.widget<TextField>(nameField()).controller!.text, draft);

        for (final group in [
          'm56CheckoutSettings',
          'settingsCustomersLoyalty',
          'settingsPricingPromotions',
          'settingsReceiptsPrinters',
        ]) {
          await tap(text(group));
        }
        for (final route in [
          'm56Shortcuts',
          'm571RequireMember',
          'storeProfileIdentity',
          'm52LowPriceSettings',
          'm53CashPolicy',
          'm54CashRounding',
          if (app.database.schemaVersion >= 70) ...[
            'm513Methods',
            'm513Admin',
          ] else
            'm54QrisImageTitle',
          'm53ReceiptPolicy',
        ]) {
          final destination = find.byKey(ValueKey('settings-$route'));
          if (destination.evaluate().isEmpty) {
            await tester.scrollUntilVisible(destination, 160, scrollable: list);
          }
          // Invoke the actual enabled tile so route coverage is independent of
          // the transient platform scroll/focus animation after each return.
          final open = tester.widget<ListTile>(destination).onTap;
          expect(open, isNotNull, reason: 'Enable $route');
          open!();
          await frame();
          expect(settingsRoute.isCurrent, isFalse, reason: 'Open $route');
          if (route == 'm513Methods') {
            await drainWidgetDatabase(tester, () async {
              await app.paymentSettings.readMethods();
            });
            await frame();
            final qris = find.byWidgetPredicate(
              (widget) =>
                  widget is ListTile &&
                  widget.title is Text &&
                  (widget.title as Text).data == 'QRIS',
            );
            expect(qris, findsOneWidget);
            tester.widget<ListTile>(qris).onTap!();
            await frame();
            final image = find.widgetWithText(ListTile, 'QRIS image');
            if (image.evaluate().isEmpty) {
              await tester.scrollUntilVisible(
                image,
                160,
                scrollable: find.byType(Scrollable).last,
              );
            }
            tester.widget<ListTile>(image).onTap!();
            await frame();
            expect(find.text('Store QRIS image'), findsOneWidget);
            navigator.currentState!.pop();
            await frame();
            navigator.currentState!.pop();
            await frame();
          }
          navigator.currentState!.pop();
          await frame();
          await tester.ensureVisible(nameField());
          expect(tester.widget<TextField>(nameField()).controller!.text, draft);
          expect(tester.takeException(), isNull);
        }
        expect(settingsRoute.isCurrent, isTrue);

        await navigator.currentState!.maybePop();
        await frame();
        expect(find.byType(AlertDialog), findsOneWidget);
        await tester.tap(
          find.byWidgetPredicate(
            (widget) =>
                widget is TextButton &&
                widget.child is Text &&
                (widget.child as Text).data ==
                    tr(
                      tester.element(find.byType(AlertDialog)),
                      'm52KeepEditing',
                    ),
          ),
        );
        await frame();
        await tap(text('saveSettings'));
        Object? savedName;
        await drainWidgetDatabase(tester, () async {
          while (state.busy) {
            await Future<void>.delayed(const Duration(milliseconds: 20));
          }
          savedName = (await app.settings.load())['name'];
        });
        expect(savedName, draft);
        await tap(text('settingsCatalogInventory'));
        await frame();
        expect(tester.takeException(), isNull);
      } finally {
        FlutterError.onError = errors;
        await tester.pumpWidget(const SizedBox());
        presentation.dispose();
        await drainWidgetDatabase(tester, () => disposeFixture(app));
      }
    },
  );
}
