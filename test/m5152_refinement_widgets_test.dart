import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/presentation/finance_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m5131_settings_ui_fixture.dart';
import 'support/m5151_manual_fixture.dart';
import 'support/m515_correction_fixture.dart';
import 'support/m515_finance_fixture.dart';
import 'support/widget_database_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  testWidgets(
    'V79 disabled settlement displays the recorded obligation and readable receipt',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 740);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final (root, app, number) = (await tester.runAsync(() async {
        final root = await Directory.systemTemp.createTemp(
          'm5152-refinement-ui-',
        );
        final db = DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: '${root.path}/fixture.db',
        );
        final app = AppServices(
          db,
          clock: StoreClock(elapsedMilliseconds: () => 0),
        );
        await app.management.configure(
          'Synthetic UI',
          correctionPin,
          correctionPin,
        );
        await app.management.unlock(correctionPin);
        final pending = await correctionAccount(app, 'Fixture QRIS', 'pending');
        final empty = await correctionAccount(
          app,
          'Fixture empty provider',
          'pending',
        );
        final bank = await correctionAccount(app, 'Fixture bank', 'bank');
        await correctionMap(app, pending, method: 'qris');
        await correctionActivate(app, {pending: 0, empty: null, bank: 0});
        for (final account in [pending, empty]) {
          await app.finance.saveSettlementProvider(
            account,
            bank,
            revision: 0,
            generation: db.generation,
            proof: await manualProof(app),
          );
        }
        final product = await correctionProduct(app);
        final cart = await financeCart(app, product);
        final method = (await app.checkout.paymentMethods()).singleWhere(
          (row) => row.id == 'qris',
        );
        final receipt = await app.checkout.submit(
          cart.id,
          cart.revision,
          CheckoutInput(
            cash: true,
            tender: financeMoney(0),
            tenderRaw: '0',
            nonCash: NonCashTender(
              NonCashMethod.qris,
              financeMoney(100000),
              instrumentId: method.id,
              instrumentRevision: method.revision,
            ).confirm(cart.id, cart.revision, 100000, 100000, 0),
          ),
        );
        expect(await app.finance.settlementFlags(), 0);
        return (root, app, receipt.number);
      }))!;

      final locale = ValueNotifier(const Locale('en'));
      addTearDown(locale.dispose);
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
              builder: (_, value, _) => MaterialApp(
                locale: value,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                home: const FinanceScreen(section: FinanceSection.payouts),
              ),
            ),
          ),
        );
        final provider = find.text('Fixture QRIS');
        await waitSettings(
          tester,
          () => provider.hitTestable().evaluate().isNotEmpty,
          'recorded provider obligation',
        );
        expect(find.text('Fixture empty provider'), findsNothing);
        await tester.tap(provider.hitTestable());
        await tester.pump(const Duration(milliseconds: 450));
        await waitSettings(
          tester,
          () => find
              .text('Complete an existing payout obligation')
              .evaluate()
              .isNotEmpty,
          'restricted payout path',
        );
        final bankReceipt = find.text('$number · QRIS');
        final list = find.byType(Scrollable).first;
        for (
          var step = 0;
          step < 10 && bankReceipt.evaluate().isEmpty;
          step++
        ) {
          final position = tester.state<ScrollableState>(list).position;
          position.jumpTo(
            (position.pixels + 120).clamp(0.0, position.maxScrollExtent),
          );
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(bankReceipt, findsOneWidget);
        locale.value = const Locale('id');
        await tester.pump(const Duration(milliseconds: 400));
        expect(bankReceipt, findsOneWidget);
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await drainWidgetDatabase(tester, app.database.close);
        await tester.runAsync(() => root.delete(recursive: true));
      }
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
