import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/presentation/finance_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/settings/application/settings_search_index.dart';
import 'package:kasir_app/features/settings/domain/settings_registry.dart';
import 'package:kasir_app/features/settings/presentation/settings_screen.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m5131_settings_ui_fixture.dart';
import 'support/widget_database_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test('M515 real settings IDs and eligibility, shared tax results', () {
    final index = SettingsSearchIndex();
    List<String> search(String query, int schema, {bool web = false}) => index
        .search(query, (e) => e.available((schema: schema, web: web)))
        .map((e) => e.id)
        .toList();
    expect(search('saldo awal', 73).first, 'finance.opening');
    expect(search('opening balance', 73, web: true).first, 'finance.opening');
    expect(search('pending funds', 73).first, 'finance.mapping');
    expect(search('opening balance', 72), isNot(contains('finance.opening')));
    expect(search('pajak layanan', 73), contains('tax.fee'));
    expect(
      settingsEntries.where((e) => e.id.startsWith('finance.')),
      hasLength(4),
    );
  });

  testWidgets(
    'M515 owner search opens opening setup in Indonesian and English at 320 px and 2x text',
    (tester) async {
      final locale = ValueNotifier(const Locale('id'));
      final sessionKey = GlobalKey<NavigatorState>();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 740);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(locale.dispose);
      final fixture = (await tester.runAsync(() async {
        final directory = await Directory.systemTemp.createTemp('m515_ui_');
        final app = AppServices(
          DatabaseCoordinator(
            factory: databaseFactoryFfi,
            databasePath: '${directory.path}/ui.db',
          ),
          clock: StoreClock(elapsedMilliseconds: () => 0),
        );
        await app.management.configure('SYNTHETIC SETTINGS', '0001', '0001');
        await app.management.unlock('0001');
        return (directory, app);
      }))!;
      final (directory, app) = fixture;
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
              valueListenable: locale,
              builder: (_, language, _) => MaterialApp(
                navigatorKey: sessionKey,
                locale: language,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: const SettingsScreen(),
              ),
            ),
          ),
        );
        final search = find.byKey(settingsSearchKey);
        bool ready() =>
            search.evaluate().isNotEmpty &&
            tester
                    .widget<TextField>(
                      find.descendant(
                        of: search,
                        matching: find.byType(TextField),
                      ),
                    )
                    .enabled ==
                true;
        await waitSettings(tester, ready, 'owner search enabled');
        for (final (code, query, heading) in [
          ('id', 'saldo awal', 'Saldo awal'),
          ('en', 'opening balance', 'Opening balances'),
        ]) {
          locale.value = Locale(code);
          await tester.pump(const Duration(milliseconds: 400));
          await tester.enterText(search, query);
          await tester.pump(const Duration(milliseconds: 400));
          final result = find.byKey(
            const ValueKey('settings-result-finance.opening'),
          );
          await tester.ensureVisible(result);
          await waitSettings(
            tester,
            () => result.hitTestable().evaluate().isNotEmpty,
            'search result is visible for $code',
          );
          await tester.tap(result.hitTestable());
          await tester.pump(const Duration(milliseconds: 400));
          await waitSettings(
            tester,
            () =>
                find.byType(FinanceScreen).evaluate().isNotEmpty &&
                find
                    .textContaining(
                      code == 'id' ? 'Pratinjau posisi' : 'Positions previewed',
                    )
                    .evaluate()
                    .isNotEmpty,
            'authorized opening review for $code',
          );
          expect(
            find.descendant(
              of: find.byType(AppBar),
              matching: find.text(heading),
            ),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
          sessionKey.currentState!.pop();
          await tester.pump(const Duration(milliseconds: 400));
          await waitSettings(tester, ready, 'owner search resumed');
        }
        FinanceSummary? summary;
        await drainWidgetDatabase(tester, () async {
          summary = await app.finance.summary();
        });
        expect(summary!.opening, isNull);
        await drainWidgetDatabase(tester, () async {
          final preview = await app.finance.previewOpening();
          await app.management.reauthenticate('0001', financePurpose);
          await app.finance.activate(
            preview,
            {},
            proof: app.management.claimFresh(financePurpose),
          );
        });
        sessionKey.currentState!.push<void>(
          MaterialPageRoute(
            builder: (_) =>
                const FinanceScreen(section: FinanceSection.accounts),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
        final add = find.text('Add financial account');
        await waitSettings(
          tester,
          () => add.hitTestable().evaluate().isNotEmpty,
          'activated accounts screen',
        );
        await tester.tap(add);
        await tester.pumpAndSettle();
        final choice = find.byWidgetPredicate(
          (widget) =>
              widget is InputDecorator &&
              widget.decoration.labelText == 'Opening balances',
        );
        await tester.ensureVisible(choice);
        await tester.tap(choice);
        await tester.pumpAndSettle();
        expect(find.text('Confirmed zero'), findsOneWidget);
        expect(find.text('Opening amount'), findsOneWidget);
        expect(find.text('Balance unknown'), findsOneWidget);
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox());
        await drainWidgetDatabase(tester, app.database.close);
        await tester.runAsync(() async {
          await directory.delete(recursive: true);
        });
      }
    },
  );
}
