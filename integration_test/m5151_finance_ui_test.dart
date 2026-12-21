import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/presentation/finance_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/settings/presentation/settings_screen.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m5131_settings_ui_fixture.dart';
import '../test/support/m5151_manual_fixture.dart';
import '../test/support/m515_correction_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated retained finance fixture required');
  }

  testWidgets(
    'M5.15.1 native finance routes and drawer grant visibility',
    (tester) async {
      final fixture = (await tester.runAsync(() async {
        final nonce = DateTime.now().microsecondsSinceEpoch;
        final platform = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
        final parent = Directory(await databaseFactory.getDatabasesPath());
        final root = await parent.createTemp('m5151_ui_');
        final path = '${root.path}/ui.db';
        final database = DatabaseCoordinator(
          factory: databaseFactory,
          databasePath: path,
          schemaVersion: manualFinanceVersion,
          gate: const AndroidDatabaseGate(),
          encryption: EncryptedDatabase(
            path,
            keyName: 'm5151-ui-$nonce',
            platform: platform,
          ),
        );
        final app = AppServices(
          database,
          clock: StoreClock(elapsedMilliseconds: () => 0),
          backupPlatform: platform,
        );
        await app.management.configure(
          'SYNTHETIC TV FINANCE',
          correctionPin,
          correctionPin,
        );
        await app.management.unlock(correctionPin);
        final drawer = await correctionAccount(
          app,
          'Public sample drawer for owner and cashier entry',
          'drawer',
        );
        await correctionMap(app, drawer);
        await correctionActivate(app, {drawer: 0});
        await enableManual(app, cashier: 1);
        final generation = database.generation;
        await app.finance.postManual(
          manualInput(ManualFinanceKind.income, drawer, amount: 17000),
          generation: generation,
        );
        final measure = <String, List<int>>{
          'summary': [],
          'history': [],
          'entry': [],
        };
        for (var sample = 0; sample <= 16; sample++) {
          final now = Stopwatch()..start();
          await app.finance.summary();
          if (sample > 0) measure['summary']!.add(now.elapsedMicroseconds);
          now.reset();
          await app.finance.journal(
            filter: const FinanceHistoryFilter(manual: true),
          );
          if (sample > 0) measure['history']!.add(now.elapsedMicroseconds);
          now.reset();
          await app.finance.postManual(
            manualInput(ManualFinanceKind.income, drawer, amount: 500),
            generation: generation,
          );
          if (sample > 0) measure['entry']!.add(now.elapsedMicroseconds);
        }
        return (
          root,
          app,
          {
            for (final value in measure.entries)
              value.key: settingsTimings(value.value),
          },
        );
      }))!;
      final (root, app, timings) = fixture;
      final navigator = GlobalKey<NavigatorState>();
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
              navigatorKey: navigator,
              locale: const Locale('id'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const SettingsScreen(),
            ),
          ),
        );
        final search = find.byKey(settingsSearchKey);
        bool searchReady() {
          if (search.evaluate().isEmpty) return false;
          final editor = find.descendant(
            of: search,
            matching: find.byType(TextField),
          );
          return editor.evaluate().isNotEmpty &&
              tester.widget<TextField>(editor).enabled == true;
        }

        await waitSettings(tester, searchReady, 'settings search');
        for (final (query, id, title) in [
          ('pemasukan lainnya', 'income', 'Pemasukan lainnya'),
          ('riwayat transaksi keuangan', 'history', 'Riwayat keuangan'),
        ]) {
          await tester.enterText(search, query);
          await tester.pump(const Duration(milliseconds: 400));
          final item = find.byKey(ValueKey('settings-result-finance.$id'));
          await waitSettings(
            tester,
            () => item.evaluate().isNotEmpty,
            'finance $id destination',
          );
          await tester.ensureVisible(item);
          await tester.tap(item);
          await tester.pump(const Duration(milliseconds: 400));
          await waitSettings(
            tester,
            () => find.text(title).evaluate().isNotEmpty,
            'finance $id content',
          );
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pump();
          expect(tester.takeException(), isNull);
          navigator.currentState!.pop();
          await tester.pump(const Duration(milliseconds: 400));
          await waitSettings(tester, searchReady, 'settings search resumed');
        }
        navigator.currentState!.push(
          MaterialPageRoute(
            builder: (_) => const ManualFinanceScreen(
              ManualFinanceKind.income,
              cashier: true,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
        await waitSettings(
          tester,
          () => find.text('Nominal').evaluate().isNotEmpty,
          'cashier entry form',
        );
        expect(find.textContaining('25.500'), findsNothing);
        expect(tester.takeException(), isNull);
        final screen = tester.view.physicalSize;
        debugPrint(
          'M5151_UI_RESULT ${jsonEncode({
            'schema': 75,
            'settingsRoutes': 2,
            'cashierBalanceHidden': true,
            'physicalPixels': [screen.width, screen.height],
            'timings': timings,
            'timingDataset': {'accounts': 1, 'manualRowsAtEnd': 18, 'warm': 16},
          })}',
        );
      } finally {
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(() async {
          await app.database.close();
          await root.delete(recursive: true);
        });
      }
    },
    timeout: const Timeout(Duration(minutes: 6)),
  );
}
