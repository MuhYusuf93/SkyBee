import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/attendance/application/attendance_service.dart';
import 'package:kasir_app/features/attendance/domain/work_attendance.dart';
import 'package:kasir_app/features/attendance/presentation/attendance_quick_screen.dart';
import 'package:kasir_app/features/barcode/presentation/barcode_scanner_screen.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m5171_physical_cards.dart';
import '../test/support/m517_employee_suite.dart' show employeeFeature;
import 'support/encrypted_fixture_factory.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive
    ..shouldPropagateDevicePointerEvents = true;
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('An isolated Android fixture is required.');
  }
  const cameraOnly = bool.fromEnvironment('KASIR_M5171_PHYSICAL_CAMERA_ONLY');
  const scannerOnly = bool.fromEnvironment('KASIR_M5171_PHYSICAL_SCANNER_ONLY');
  const cards = [
    if (!scannerOnly) (cameraFixtureCard, 'Fixture Camera'),
    if (!cameraOnly) (scannerFixtureCard, 'Fixture Scanner'),
  ];
  testWidgets(
    'A07 A08 R21 physical card input at the real attendance route',
    (tester) async {
      final root = await Directory(
        await databaseFactory.getDatabasesPath(),
      ).createTemp('m5171-physical-');
      final app = AppServices(
        DatabaseCoordinator(
          factory: EncryptedFixtureFactory(),
          databasePath: '${root.path}/m5_regression_517_1.db',
        ),
      );
      final neutral = TextEditingController();
      final timings = Stopwatch();
      var neutralEdits = 0;
      var neutralLastCharacterMs = 0;
      int? neutralEnterMs;
      var neutralLength = 0;
      var neutralExact = false;
      var attendanceExact = false;
      neutral.addListener(() {
        if (neutral.text.length == neutralLength) return;
        if (!timings.isRunning && neutral.text.isNotEmpty) timings.start();
        neutralLength = neutral.text.length;
        neutralLastCharacterMs = timings.elapsedMilliseconds;
        neutralEdits++;
      });
      try {
        await app.management.configure(
          'Synthetic physical attendance',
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
        for (final (card, name) in cards) {
          final person = await app.employees.create(
            const IdGenerator().next(),
            EmployeeInput(name: name),
          );
          await app.attendance.setCredential(
            person.id,
            pin: physicalFixturePin,
          );
          await app.database.transaction(
            (db) => db.update(
              'attendance_credentials',
              {'card': card},
              where: 'employee_id=?',
              whereArgs: [person.id],
            ),
          );
        }
        app.management.lock();
        for (final (card, name) in cards) {
          final check = await app.attendance.verifyQuick(
            identity: card,
            pin: physicalFixturePin,
          );
          expect(check.name, name);
          expect(check.actions, [AttendanceAction.arrive]);
          check.cancel();
        }
        await tester.pumpWidget(
          Provider<AppServices>.value(
            value: app,
            child: MaterialApp(
              locale: const Locale('id'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: scannerOnly
                  ? Builder(
                      builder: (context) => Scaffold(
                        appBar: AppBar(title: const Text('Uji scanner fisik')),
                        body: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              TextField(
                                autofocus: true,
                                controller: neutral,
                                autocorrect: false,
                                enableSuggestions: false,
                                decoration: const InputDecoration(
                                  labelText: 'Pindai kartu uji di sini',
                                ),
                                onSubmitted: (_) => neutralEnterMs =
                                    timings.elapsedMilliseconds,
                              ),
                              FilledButton(
                                onPressed: () {
                                  final value = neutral.text;
                                  neutralExact = value == scannerFixtureCard;
                                  debugPrint(
                                    'M5171_HID_NEUTRAL ${jsonEncode({'length': value.length, 'exact': neutralExact, 'missingLast': value == scannerFixtureCard.substring(0, 43), 'enterMs': neutralEnterMs, 'controllerUpdates': neutralEdits, 'lastCharacterMs': neutralLastCharacterMs})}',
                                  );
                                  Navigator.of(
                                    context,
                                  ).pushReplacement<void, void>(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const AttendanceQuickScreen(),
                                    ),
                                  );
                                },
                                child: const Text('Lanjut ke absensi'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : const AttendanceQuickScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(scannerOnly ? 'Lanjut ke absensi' : 'Verifikasi identitas'),
          findsOneWidget,
        );
        await binding.waitUntilFirstFrameRasterized;
        debugPrint('M5171_PHYSICAL_READY');
        final stopwatch = Stopwatch()..start();
        final observedArrivals = <String>{};
        var cameraDecoded = false;
        String? lastView;
        while (stopwatch.elapsed < const Duration(minutes: 10)) {
          if (!cameraDecoded &&
              find
                  .descendant(
                    of: find.byType(BarcodeScannerScreen),
                    matching: find.byWidgetPredicate(
                      (widget) =>
                          widget is SelectableText &&
                          widget.data == cameraFixtureCard,
                    ),
                  )
                  .evaluate()
                  .isNotEmpty) {
            cameraDecoded = true;
            debugPrint('M5171_PHYSICAL_CAMERA_DECODED');
          }
          final visibleFields = find.byType(TextField).evaluate().toList();
          if (visibleFields.length == 2) {
            final card =
                (visibleFields.first.widget as TextField).controller?.text;
            final pin =
                (visibleFields.last.widget as TextField).controller?.text;
            attendanceExact |= card == scannerFixtureCard;
            final view = jsonEncode({
              'cameraCard': card?.trim() == cameraFixtureCard,
              'scannerCard': card?.trim() == scannerFixtureCard,
              'pinEntered': pin?.length == physicalFixturePin.length,
              'verifying': find
                  .byType(LinearProgressIndicator)
                  .evaluate()
                  .isNotEmpty,
              'arriveVisible': find.text('Absen masuk').evaluate().isNotEmpty,
              'credentialError': find
                  .textContaining('kartu, atau PIN tidak sesuai')
                  .evaluate()
                  .isNotEmpty,
            });
            if (view != lastView) {
              debugPrint('M5171_PHYSICAL_VIEW $view');
              lastView = view;
            }
          }
          final punches = await app.database.read(
            (db) => db.rawQuery('''
          SELECT e.name,r.action,r.method FROM attendance_event_revisions r
          JOIN attendance_sessions s ON s.id=r.session_id JOIN employees e ON e.id=s.employee_id
          ORDER BY e.name
        '''),
          );
          for (final punch in punches) {
            final name = punch['name'];
            if (name is String && observedArrivals.add(name)) {
              expect(punch['action'], 'arrive');
              expect(punch['method'], 'card');
              debugPrint('M5171_PHYSICAL_ARRIVAL $name');
            }
          }
          if (punches.length >= cards.length) {
            expect(punches, [
              for (final (_, name) in cards)
                {'name': name, 'action': 'arrive', 'method': 'card'},
            ]);
            expect(app.management.isUnlocked, false);
            if (cameraOnly) {
              expect(
                cameraDecoded,
                true,
                reason: 'The physical camera must decode the test card.',
              );
              debugPrint(
                'M5171_PHYSICAL_RESULT {"cameraDecoded":true,"cameraCardArrival":true,"cashierGrantCreated":false}',
              );
            } else if (scannerOnly) {
              expect(neutralExact, true);
              expect(attendanceExact, true);
              debugPrint(
                'M5171_PHYSICAL_RESULT {"neutralExact":true,"attendanceExact":true,"scannerCardArrival":true,"ownerUnlocked":false}',
              );
            } else {
              debugPrint(
                'M5171_PHYSICAL_RESULT {"twoCardArrivals":true,"cashierGrantCreated":false}',
              );
            }
            return;
          }
          await Future<void>.delayed(const Duration(seconds: 1));
        }
        fail(
          'The expected physical card arrivals were not completed within the fixture window.',
        );
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        neutral.dispose();
        await app.database.close();
        await root.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 12)),
  );
}
