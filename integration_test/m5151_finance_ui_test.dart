import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/money/money_field.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/presentation/finance_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/settings/presentation/settings_screen.dart';
import 'package:kasir_app/features/tax/application/tax_store.dart';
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
      tester.testTextInput.register();
      final fixture = await tester.runAsync(() async {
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
          clock: StoreClock(
            now: () => DateTime.utc(2026, 12, 22, 16),
            elapsedMilliseconds: () => 0,
          ),
          backupPlatform: platform,
        );
        try {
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
          final cutoff = await correctionActivate(app, {drawer: 0});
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

          final opening = (operation: correctionId(), minor: 0);
          Future<void> addZero({bool authorized = true}) async =>
              app.finance.saveAccount(
                generation: generation,
                name: 'Zero bank',
                kind: 'bank',
                opening: opening,
                proof: authorized ? await manualProof(app) : null,
              );
          await expectLater(
            addZero(authorized: false),
            throwsA(isA<AppError>()),
          );
          await database.transaction(
            (db) => db.execute('''CREATE TRIGGER fixture_reject_opening
          BEFORE INSERT ON finance_entries WHEN NEW.kind='opening'
          BEGIN SELECT RAISE(ABORT,'fixture interrupted'); END'''),
          );
          await expectLater(addZero(), throwsA(anything));
          await database.transaction(
            (db) => db.execute('DROP TRIGGER fixture_reject_opening'),
          );
          expect((await app.finance.summary()).accounts, hasLength(1));
          await addZero();
          final unknown = (operation: correctionId(), minor: null);
          await app.finance.saveAccount(
            generation: generation,
            name: 'Unknown bank',
            kind: 'bank',
            opening: unknown,
            proof: await manualProof(app),
          );
          final balance = await app.finance.summary();
          expect(balance.opening?['cutoff_at'], cutoff);
          expect(balance.balance[opening.operation], BigInt.zero);
          expect(balance.balance[unknown.operation], isNull);

          final product = await correctionProduct(app);
          final tied = await correctionSale(app, product);
          final entry = await app.finance.detail(
            'sale:${tied.id.value}',
            generation,
          );
          expect(entry.entry['source_at'], cutoff);
          expect(entry.lines, isNotEmpty);
          final taxes = TaxSettings(app.paymentSettings);
          final schedule = await taxes.schedule();
          final tomorrow = schedule.date(
            app.management.clock.milliseconds + 86400000,
          );
          final midnight = schedule.midnight(tomorrow);
          expect(schedule.display(midnight), endsWith('00:00 · Asia/Jakarta'));
          expect(schedule.date(midnight - 1), isNot(tomorrow));
          final draft = await taxes.load()
            ..enabled = true
            ..pkp = PkpStatus.pkp
            ..fallback = 'scheduled'
            ..admin = 'outside';
          draft.rules.addAll([
            TaxRule(
              'scheduled',
              'Fixture',
              TaxKind.custom,
              300,
              until: midnight,
            ),
            TaxRule(
              'scheduled',
              'Fixture',
              TaxKind.custom,
              700,
              from: midnight,
            ),
          ]);
          final preview = await taxes.preview(draft, {});
          expect(
            preview.periods
                .singleWhere((period) => period.at == midnight)
                .examples,
            isNotEmpty,
          );
          return (
            root,
            app,
            {
              for (final value in measure.entries)
                value.key: settingsTimings(value.value),
            },
          );
        } catch (_) {
          await database.close();
          await root.delete(recursive: true);
          rethrow;
        }
      });
      if (fixture == null) return;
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
          await tester.sendKeyEvent(
            LogicalKeyboardKey.tab,
            physicalKey: PhysicalKeyboardKey.tab,
            platform: 'android',
          );
          await tester.sendKeyEvent(
            LogicalKeyboardKey.arrowDown,
            physicalKey: PhysicalKeyboardKey.arrowDown,
            platform: 'android',
          );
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
          () => find.byType(MoneyField).evaluate().isNotEmpty,
          'cashier entry form',
        );
        final amountField = find.descendant(
          of: find.byType(MoneyField),
          matching: find.byType(TextField),
        );
        expect(
          tester.widget<TextField>(amountField).decoration?.labelText,
          'Nominal (IDR)',
        );
        expect(find.textContaining('125.500'), findsNothing);
        expect(tester.takeException(), isNull);
        final screen = tester.view.physicalSize;
        debugPrint(
          'M5151_UI_RESULT ${jsonEncode({
            'schema': 75,
            'settingsRoutes': 2,
            'cashierBalanceHidden': true,
            'scheduledTaxPreview': true,
            'accountOpeningProofs': true,
            'cutoffTiePosted': true,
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
