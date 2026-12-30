import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/management/domain/management_role.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/management/presentation/pin_screen.dart';
import 'package:kasir_app/features/payroll/application/payroll_service.dart';
import 'package:kasir_app/features/payroll/domain/payroll.dart';
import 'package:kasir_app/features/payroll/presentation/payroll_screen.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../integration_test/support/m5172_fixture.dart';
import 'widget_database_fixture.dart';

void payrollWidgetSuite(
  DatabaseFactory factory,
  Future<String> Function() path, {
  void Function()? completed,
  Future<bool> Function()? secureFlag,
  bool exerciseSettlement = false,
  bool verifyExport = false,
  bool exerciseCashier = false,
  bool exerciseBatch = false,
  bool exerciseCorrection = false,
  bool exerciseAnalytics = false,
}) {
  testWidgets(
    'P20 P24 P25 production payroll routes hide pay after role replacement',
    (tester) async {
      final textInputWasRegistered = tester.testTextInput.isRegistered;
      if ((exerciseSettlement || exerciseBatch || exerciseCorrection) &&
          !textInputWasRegistered) {
        tester.testTextInput.register();
        addTearDown(tester.testTextInput.unregister);
      }
      late AppServices app;
      late String draftId;
      late String advanceId;
      await tester.runAsync(() async {
        app = AppServices(
          DatabaseCoordinator(factory: factory, databasePath: await path()),
          clock: StoreClock(
            now: () => DateTime.utc(2026, 12, 30, 11),
            elapsedMilliseconds: () => 0,
          ),
        );
        await app.management.configure(
          'Synthetic payroll widget',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
        if (exerciseCorrection) {
          final exact = await seedExactPaidPayroll(app);
          draftId = exact.slip.id;
          advanceId = exact.advance;
        } else {
          draftId = (await seedPayrollFixture(
            app,
            archiveEmployee: false,
          )).draft;
        }
        if (exerciseCashier) await checkPayrollCashier(app);
        if (verifyExport || exerciseBatch) {
          await app.employees.create(
            const IdGenerator().next(),
            const EmployeeInput(
              name: 'Synthetic additional worker',
              startsOn: '2026-12-01',
            ),
          );
        }
        await app.management.reauthenticate('0001', 'security');
        await app.management.setTaskPattern(
          3,
          warehousePin: '4444',
          confirmation: '4444',
        );
        await app.management.unlock('0001');
      });
      final session = ManagementSessionProvider(app.management);
      final messenger = tester.binding.defaultBinaryMessenger;
      var selections = 0;
      var writes = 0;
      var cancelled = 0;
      if (verifyExport) {
        messenger.setMockMethodCallHandler(KasirPlatform.channel, (call) async {
          switch (call.method) {
            case 'protectedScreen':
              return true;
            case 'chooseReportExport':
              expect(call.arguments['reportPdf'], true);
              expect(
                call.arguments['displayName'],
                startsWith('skybee-payroll-'),
              );
              return ++selections == 1 ? null : 'synthetic-document';
            case 'writeReportBytes':
              expect(selections, greaterThanOrEqualTo(2));
              expect(call.arguments['token'], 'synthetic-document');
              expect(call.arguments['bytes'].take(4), [37, 80, 68, 70]);
              writes++;
              if (selections != 3) return true;
              session.lock();
              return false;
            case 'cancelReportExport':
              expect(call.arguments['token'], 'synthetic-document');
              cancelled++;
              return true;
            default:
              throw StateError('Unexpected export call ${call.method}');
          }
        });
      }
      Future<void> see(Finder finder) async {
        for (var i = 0; i < 600 && finder.evaluate().isEmpty; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 12)),
          );
          await tester.pump(const Duration(milliseconds: 18));
        }
        expect(finder, findsWidgets);
      }

      try {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider.value(value: app),
              ChangeNotifierProvider.value(value: session),
            ],
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('en'),
              home: const PayrollScreen(),
            ),
          ),
        );
        if (exerciseAnalytics) {
          final shell = tester.element(find.byType(PayrollScreen));
          Navigator.of(shell).push<void>(
            MaterialPageRoute(builder: (_) => const EmployeeAnalyticsScreen()),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          await see(find.text('Labor costs'));
          final payments = find.widgetWithText(ChoiceChip, 'Payments');
          await tester.ensureVisible(payments);
          await tester.tap(payments.hitTestable());
          await tester.pump();
          final details = find.widgetWithText(TextButton, 'View details');
          await tester.ensureVisible(details);
          await tester.tap(details.hitTestable());
          await tester.pump(const Duration(milliseconds: 350));
          await see(find.text('Payroll reconciliation recap'));
          final modal = find.byType(AlertDialog);
          final values = find.descendant(
            of: modal,
            matching: find.byType(ListTile),
          );
          final amount = find.descendant(
            of: modal,
            matching: find.textContaining('Synthetic payee'),
          );
          for (var i = 0; i < 600 && values.evaluate().isEmpty; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 12)),
            );
            await tester.pump(const Duration(milliseconds: 18));
          }
          expect(
            values,
            findsWidgets,
            reason: tester
                .widgetList<Text>(
                  find.descendant(of: modal, matching: find.byType(Text)),
                )
                .map((widget) => widget.data)
                .join(' | '),
          );
          await see(amount);
          await see(
            find.descendant(
              of: modal,
              matching: find.textContaining('IDR 3,300,000'),
            ),
          );
          await tester.tap(
            find.widgetWithText(TextButton, 'Close').hitTestable(),
          );
          await tester.pump(const Duration(milliseconds: 350));
          await tester.pageBack();
          await tester.pump(const Duration(milliseconds: 350));
        }
        if (verifyExport || exerciseBatch) {
          Future<void> select(Finder finder) async {
            await see(finder.hitTestable());
            await tester.tap(finder.hitTestable());
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 360));
          }

          final add = find.byWidgetPredicate(
            (widget) =>
                widget is FloatingActionButton &&
                widget.tooltip == 'Add' &&
                widget.onPressed != null,
          );
          await select(find.byTooltip('Pay components'));
          await select(add);
          final dialogFields = find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextField),
          );
          await see(dialogFields);
          await tester.enterText(dialogFields.first, 'Synthetic UI meal');
          await tester.enterText(dialogFields.last, 'Synthetic configuration');
          await select(find.widgetWithText(FilledButton, 'Save'));
          await see(find.text('Synthetic UI meal'));
          await tester.pageBack();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 360));
          await select(add);
          await see(find.text('Create period'));
          await select(find.widgetWithText(FilledButton, 'Save'));
          await select(find.text('2026-12-30 / 2026-12-30'));
          await see(find.text('No records yet.'));
          await select(find.text('Create drafts'));
          await select(find.text('Synthetic additional worker'));
          await select(find.text('Synthetic Payroll Zoë'));
          if (exerciseBatch) {
            final proceed = find.text('Continue (2)').hitTestable();
            await see(proceed);
            await tester.tap(proceed);
            await see(find.text('1 / 2'));
          } else {
            await select(find.text('Continue (2)'));
          }
          await see(
            find.textContaining('Synthetic additional worker · Draft saved'),
          );
          await see(find.textContaining('Synthetic Payroll Zoë · Draft saved'));
          await select(find.widgetWithText(TextButton, 'Close'));
          await tester.pageBack();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 360));
        }
        final date = exerciseCorrection ? '2026-12-05' : '2026-12-04';
        final period = find.text('$date / $date');
        await see(period);
        await tester.tap(period);
        await tester.pump(const Duration(milliseconds: 350));
        final workerName = exerciseCorrection
            ? 'Synthetic payee'
            : 'Synthetic Payroll Zoë';
        final worker = find.text(workerName);
        await see(worker);
        await tester.tap(worker);
        await tester.pump(const Duration(milliseconds: 350));
        await see(find.text('Payslip'));
        await see(find.text('Net pay'));
        expect(find.byTooltip('PDF'), findsOneWidget);
        if (secureFlag != null) {
          expect(await tester.runAsync(secureFlag), isTrue);
        }
        if (exerciseCorrection) {
          final action = find.text('Correct advance deduction');
          await tester.scrollUntilVisible(
            action,
            160,
            scrollable: find.byType(Scrollable).last,
          );
          await tester.ensureVisible(action);
          await tester.pumpAndSettle();
          await tester.tap(action.hitTestable());
          await tester.pump(const Duration(milliseconds: 350));
          final fields = find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextField),
          );
          await see(fields);
          await tester.enterText(fields.first, '100000');
          await tester.enterText(fields.last, 'Synthetic owner correction');
          await tester.tap(
            find.widgetWithText(FilledButton, 'Save').hitTestable(),
          );
          await tester.pump(const Duration(milliseconds: 350));
          final editor = find.byKey(const ValueKey('management-pin-editor'));
          await see(editor);
          await tester.ensureVisible(editor);
          await tester.tap(editor);
          await tester.pumpAndSettle();
          for (final digit in [0, 0, 0, 1]) {
            final button = find.byKey(ValueKey('pin-key-$digit'));
            await tester.ensureVisible(button);
            await tester.tap(button);
            await tester.pump();
          }
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 300)),
          );
          await tester.pump(const Duration(milliseconds: 350));
          await see(find.text('Partially paid'));
          await see(find.text('IDR 150,000'));
          await drainWidgetDatabase(tester, () async {
            final effective = await app.payroll.detail(draftId);
            expectSync(effective.totals.gross, 3650000);
            expectSync(effective.totals.net, 3450000);
            expectSync(effective.paid, 3300000);
            expectSync(effective.outstanding, 150000);
            final advance = (await app.payroll.advances()).singleWhere(
              (row) => row['id'] == advanceId,
            );
            expectSync(
              (advance['amount'] as int) - (advance['allocated'] as int),
              900000,
            );
            expectSync(
              (await app.payroll.allocationHistory(draftId)).single['reason'],
              'Synthetic owner correction',
            );
          });
          final previous = find.text('View previous revision');
          final livePage = find
              .ancestor(
                of: find.text('Partially paid'),
                matching: find.byType(Scaffold),
              )
              .first;
          final list = find
              .descendant(of: livePage, matching: find.byType(Scrollable))
              .first;
          await tester.scrollUntilVisible(previous, -150, scrollable: list);
          await tester.ensureVisible(previous);
          await tester.pump(const Duration(milliseconds: 200));
          await tester.tap(previous.hitTestable());
          await tester.pump(const Duration(milliseconds: 500));
          await see(find.text('Historical revision'));
          expect(find.text('Correct advance deduction'), findsNothing);
          expect(find.text('Record payment'), findsNothing);
          final historicalPage = find
              .ancestor(
                of: find.text('Historical revision'),
                matching: find.byType(Scaffold),
              )
              .first;
          expect(
            find.descendant(of: historicalPage, matching: find.text('Balance')),
            findsNothing,
          );
        }
        if (exerciseSettlement) {
          final recalculate = find.text('Recalculate');
          await tester.scrollUntilVisible(
            recalculate,
            220,
            scrollable: find.byType(Scrollable).last,
          );
          await tester.tap(recalculate);
          PayrollSlip? refreshed;
          await drainWidgetDatabase(tester, () async {
            for (var i = 0; i < 100; i++) {
              refreshed = await app.payroll.detail(draftId);
              if (refreshed!.revision == 2) return;
              await Future<void>.delayed(const Duration(milliseconds: 30));
            }
          });
          expect(refreshed?.revision, 2);
          expect(refreshed?.review, isEmpty);
          await tester.pump(const Duration(milliseconds: 200));
          final finalize = find.widgetWithText(FilledButton, 'Finalize pay');
          await tester.scrollUntilVisible(
            finalize,
            220,
            scrollable: find.byType(Scrollable).last,
          );
          await see(
            find.byWidgetPredicate(
              (widget) =>
                  widget is FilledButton &&
                  widget.onPressed != null &&
                  widget.child is Text &&
                  (widget.child as Text).data == 'Finalize pay',
            ),
          );
          await tester.tap(finalize);
          await tester.pump(const Duration(milliseconds: 400));
          await see(find.text('Open management'));
          final editor = find.byKey(const ValueKey('management-pin-editor'));
          await tester.ensureVisible(editor);
          await tester.tap(editor);
          await tester.pumpAndSettle();
          for (final digit in [0, 0, 0, 1]) {
            final button = find.byKey(ValueKey('pin-key-$digit'));
            await tester.ensureVisible(button);
            await tester.tap(button);
            await tester.pump();
          }
          for (
            var i = 0;
            i < 950 && find.byType(PinScreen).evaluate().isNotEmpty;
            i++
          ) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 12)),
            );
            await tester.pump(const Duration(milliseconds: 18));
          }
          expect(
            find.byType(PinScreen),
            findsNothing,
            reason: 'Owner approved',
          );
          PayrollSlip? approved;
          await drainWidgetDatabase(tester, () async {
            for (var i = 0; i < 180; i++) {
              approved = await app.payroll.detail(draftId);
              if (approved!.state == PayrollState.finalized) return;
              await Future<void>.delayed(const Duration(milliseconds: 24));
            }
          });
          expect(approved?.state, PayrollState.finalized);
          final recordPayment = find.text('Record payment');
          await tester.scrollUntilVisible(
            recordPayment,
            180,
            scrollable: find.byType(Scrollable).last,
          );
          await see(
            find.byWidgetPredicate(
              (widget) =>
                  widget is FilledButton &&
                  widget.onPressed != null &&
                  widget.child is Text &&
                  (widget.child as Text).data == 'Record payment',
            ),
          );
          await tester.ensureVisible(recordPayment);
          await tester.pumpAndSettle();
          await tester.tap(recordPayment.hitTestable());
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          final form = find.byType(AlertDialog);
          await see(form);
          final amount = find.descendant(
            of: form,
            matching: find.byType(TextField),
          );
          await see(amount);
          await tester.ensureVisible(amount.first);
          await tester.enterText(amount.first, '125000');
          expect(
            tester.widget<TextField>(amount.first).controller?.text,
            '125000',
          );
          final save = find.widgetWithText(FilledButton, 'Save').hitTestable();
          await see(save);
          await tester.tap(save);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          PayrollSlip? result;
          await drainWidgetDatabase(tester, () async {
            for (var i = 0; i < 180; i++) {
              result = await app.payroll.detail(draftId);
              if (result!.paid == 125000) return;
              await Future<void>.delayed(const Duration(milliseconds: 24));
            }
          });
          expect(result?.state, PayrollState.finalized);
          expect(result?.paid, 125000);
          expect(result?.paymentState, PayrollPaymentState.partial);
          if (verifyExport) await see(find.text('Partially paid'));
        }
        if (verifyExport) {
          Future<void> approvePdfOptions() async {
            final save = find
                .widgetWithText(FilledButton, 'Save')
                .hitTestable();
            await see(save);
            await tester.tap(save);
            await tester.pump();
          }

          Future<void> exportPdf(int selected) async {
            final button = find.byWidgetPredicate(
              (widget) => widget is IconButton && widget.tooltip == 'PDF',
            );
            await tester.tap(button);
            await tester.pump();
            await approvePdfOptions();
            for (var i = 0; i < 600; i++) {
              await tester.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 12)),
              );
              await tester.pump(const Duration(milliseconds: 18));
              if (selections == selected &&
                  tester.widget<IconButton>(button).onPressed != null) {
                return;
              }
            }
            fail('Payslip export did not return from document selection');
          }

          await exportPdf(1);
          expect(writes, 0);
          await exportPdf(2);
          expect(writes, 1);
          await tester.tap(find.byTooltip('PDF'));
          await tester.pump();
          await approvePdfOptions();
          await see(find.byKey(const ValueKey('management-locked')));
          await tester.pump();
          expect(selections, 3);
          expect(cancelled, isPositive);
        }
        await drainWidgetDatabase(tester, () async {
          await session.unlock('4444', role: ManagementRole.warehouse);
        });
        await see(find.byKey(const ValueKey('management-locked')));
        expect(find.text(workerName, skipOffstage: false), findsNothing);
        expect(find.byTooltip('PDF'), findsNothing);
        expect(app.management.role, ManagementRole.warehouse);
        completed?.call();
      } finally {
        if (verifyExport) {
          messenger.setMockMethodCallHandler(KasirPlatform.channel, null);
        }
        await tester.pumpWidget(const SizedBox.shrink());
        session.dispose();
        await drainWidgetDatabase(tester, app.database.close);
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
