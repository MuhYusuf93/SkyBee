import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/attendance/domain/work_attendance.dart';
import 'package:kasir_app/features/attendance/presentation/attendance_quick_screen.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import 'm5171_physical_cards.dart';
import 'm517_employee_suite.dart' show employeeFeature;
import 'widget_database_fixture.dart';

void m5171QuickVerification(
  DatabaseFactory factory,
  Future<String> Function() path,
) {
  testWidgets(
    'R21 verifies HID input, expires at the service deadline and confirms one commit',
    (tester) async {
      late AppServices app;
      var elapsed = 0;
      var now = DateTime.utc(2026, 12, 28, 5);
      final wasRegistered = tester.testTextInput.isRegistered;
      if (!wasRegistered) tester.testTextInput.register();
      await tester.runAsync(() async {
        app = AppServices(
          DatabaseCoordinator(factory: factory, databasePath: await path()),
          clock: StoreClock(now: () => now, elapsedMilliseconds: () => elapsed),
        );
        await app.management.configure(
          'Synthetic verification',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
        await employeeFeature(app, true);
        await app.attendance.configure(
          await app.attendance.configuration(),
          flags: AttendanceFlags.attendance,
          mode: WorkMode.free,
          cardPin: true,
          cashierFlags: 0,
        );
        final employee = await app.employees.create(
          const IdGenerator().next(),
          const EmployeeInput(name: 'Synthetic verified staff'),
        );
        await app.attendance.setCredential(
          employee.id,
          pin: physicalFixturePin,
        );
        await app.database.transaction(
          (db) => db.update(
            'attendance_credentials',
            {'card': cameraFixtureCard},
            where: 'employee_id=?',
            whereArgs: [employee.id],
          ),
        );
        await app.cashDrawer.open(
          operationKey: const IdGenerator().next().value,
          expected: await app.cashDrawer.context(),
          reason: 'Synthetic open cash session',
        );
        app.management.lock();
      });
      try {
        await tester.pumpWidget(
          Provider.value(
            value: app,
            child: const MaterialApp(
              locale: Locale('id'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: AttendanceQuickScreen(),
            ),
          ),
        );
        final fields = find.byType(TextField);
        for (var tick = 0; tick < 800 && fields.evaluate().isEmpty; tick++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 15)),
          );
          await tester.pump(const Duration(milliseconds: 15));
        }
        await tester.enterText(
          fields.first,
          cameraFixtureCard.substring(0, 43),
        );
        await tester.testTextInput.receiveAction(TextInputAction.next);
        await tester.pump();
        expect(
          tester.widget<TextField>(fields.last).focusNode?.hasFocus,
          false,
        );
        expect(find.text('Synthetic verified staff'), findsNothing);
        expect(find.text('Absen masuk'), findsNothing);

        Future<void> waitForCommitOrVerification() async {
          await tester.pump();
          final pending = find.byType(LinearProgressIndicator);
          for (var tick = 0; tick < 800; tick++) {
            if (pending.evaluate().isEmpty) break;
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 15)),
            );
            await tester.pump(const Duration(milliseconds: 15));
          }
        }

        final banner = find.text('Berhasil absen masuk');
        final verified = find.text('Verifikasi berhasil');
        final button = find.text('Verifikasi identitas');
        await tester.enterText(fields.last, physicalFixturePin);
        await tester.tap(button);
        await waitForCommitOrVerification();
        expect(verified, findsNothing);
        expect(banner, findsNothing);

        Future<void> verifyCompleteCard({bool lateDigit = false}) async {
          final identity = fields.first;
          await tester.enterText(
            identity,
            lateDigit ? cameraFixtureCard.substring(0, 43) : cameraFixtureCard,
          );
          if (lateDigit) {
            await tester.testTextInput.receiveAction(TextInputAction.next);
            await tester.pump();
            tester.testTextInput.updateEditingValue(
              const TextEditingValue(
                text: cameraFixtureCard,
                selection: TextSelection.collapsed(offset: 44),
              ),
            );
            await tester.pump();
            expect(
              tester.widget<TextField>(identity).controller?.text,
              cameraFixtureCard,
            );
          }
          await tester.testTextInput.receiveAction(TextInputAction.next);
          await tester.pump();
          expect(
            tester.widget<TextField>(fields.last).focusNode?.hasFocus,
            true,
          );
          await tester.testTextInput.receiveAction(TextInputAction.done);
          await tester.pump();
          expect(verified, findsNothing);
          await tester.enterText(fields.last, physicalFixturePin);
          await tester.tap(button);
          await waitForCommitOrVerification();
        }

        await verifyCompleteCard(lateDigit: true);
        await waitForCommitOrVerification();
        expect(verified, findsOneWidget);
        expect(find.text('Berlaku selama 30 detik lagi'), findsOneWidget);
        expect(find.text('Synthetic verified staff'), findsOneWidget);
        expect(banner, findsNothing);

        final arrive = find.text('Absen masuk');
        elapsed = 29999;
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('Berlaku selama 1 detik lagi'), findsOneWidget);
        elapsed = 30000;
        await tester.pump(const Duration(milliseconds: 1));
        expect(
          find.text('Waktu verifikasi habis. Silakan verifikasi ulang.'),
          findsOneWidget,
        );
        expect(verified, findsNothing);
        expect(arrive, findsNothing);

        await verifyCompleteCard();
        await tester.ensureVisible(arrive);
        await tester.tap(arrive);
        await waitForCommitOrVerification();
        expect(banner.hitTestable(), findsOneWidget);
        expect(find.text('Sedang bekerja'), findsOneWidget);
        expect(arrive, findsNothing);
        expect(find.text('Synthetic verified staff'), findsNothing);
        expect(
          await tester.runAsync(
            () => app.database.read(
              (db) => db.query(
                'attendance_event_revisions',
                columns: ['action', 'method'],
              ),
            ),
          ),
          [
            {'action': 'arrive', 'method': 'card'},
          ],
        );
        expect(app.management.isUnlocked, false);
        await tester.pump(const Duration(seconds: 5));
        expect(banner, findsNothing);
        expect(
          tester.widget<TextField>(fields.first).controller?.text,
          isEmpty,
        );
        await tester.enterText(fields.first, 'OTHER-EMPLOYEE');
        await tester.pump();
        expect(banner, findsNothing);

        now = now.add(const Duration(hours: 6));
        await verifyCompleteCard();
        final leave = find.text('Absen pulang');
        await tester.ensureVisible(leave);
        await tester.tap(leave);
        await waitForCommitOrVerification();
        final departure = find.text('Berhasil absen pulang');
        final warning = find.textContaining(
          'Ada sesi kasir yang masih terbuka',
        );
        expect(departure, findsOneWidget);
        expect(warning, findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
        expect(departure, findsNothing);
        expect(warning, findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);

        await verifyCompleteCard();
        expect(verified, findsOneWidget);
        final generation = app.database.generation;
        // Exercise the same coordinator notification as a restore using
        // only the isolated fixture's database and a no-op maintenance body.
        await tester.runAsync(() => app.database.maintenance((_) async {}));
        await tester.pump();
        expect(app.database.generation, generation + 1);
        expect(verified, findsNothing);
        expect(find.text('Synthetic verified staff'), findsNothing);
        expect(arrive, findsNothing);
        expect(
          tester.widget<TextField>(fields.first).controller?.text,
          isEmpty,
        );
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await drainWidgetDatabase(tester, app.database.close);
        if (!wasRegistered) tester.testTextInput.unregister();
      }
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
