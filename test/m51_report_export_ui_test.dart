import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/reports/domain/report_models.dart';
import 'package:kasir_app/features/reports/presentation/report_export_screen.dart';
import 'package:kasir_app/l10n/localization.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late Directory directory;
  late DatabaseCoordinator db;
  late AppServices app;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('kasir_report_ui_');
    db = DatabaseCoordinator(
      factory: databaseFactoryFfi,
      databasePath: '${directory.path}/PUBLIC.db',
    );
    app = AppServices(db);
    await app.management.configure('PUBLIC report UI', '0001', '0001');
    await app.management.unlock('0001');
  });
  testWidgets(
    'cancel during report destination write signals native cancellation and never claims success',
    (tester) async {
      final writing = Completer<void>(), finish = Completer<bool>();
      var cancels = 0;
      final session = ManagementSessionProvider(app.management);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(KasirPlatform.channel, (call) async {
            switch (call.method) {
              case 'chooseReportExport':
                return 'PUBLIC-token';
              case 'writeReportExport':
                writing.complete();
                return finish.future;
              case 'cancelReportExport':
                cancels++;
                if (!finish.isCompleted) {
                  finish.completeError(
                    PlatformException(code: 'report_io_failed'),
                  );
                }
                return true;
            }
            throw PlatformException(code: 'unexpected-public-report-call');
          });
      Future<void> settle(bool Function() ready, String stage) async {
        for (var n = 0; n < 150 && !ready(); n++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(ready(), true, reason: stage);
      }

      try {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AppServices>.value(value: app),
              ChangeNotifierProvider<ManagementSessionProvider>.value(
                value: session,
              ),
            ],
            child: MaterialApp(
              locale: const Locale('id'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: ReportExportScreen(
                filter: ReportFilter(
                  start: UtcInstant.fromMilliseconds(
                    DateTime.utc(2026, 12, 8).millisecondsSinceEpoch,
                  ),
                  end: UtcInstant.fromMilliseconds(
                    DateTime.utc(2026, 12, 9).millisecondsSinceEpoch,
                  ),
                ),
              ),
            ),
          ),
        );
        final prepare = find.text('Siapkan dan pilih lokasi');
        await tester.ensureVisible(prepare);
        await tester.runAsync(() => tester.tap(prepare));
        await settle(
          () => find.text('Tulis berkas').evaluate().isNotEmpty,
          'Prepare report and return from destination selection',
        );
        final write = find.text('Tulis berkas');
        await tester.ensureVisible(write);
        await tester.tap(write);
        await settle(() => writing.isCompleted, 'Start destination write');
        final cancel = find.text('Batal').first;
        await tester.ensureVisible(cancel);
        await tester.tap(cancel);
        await tester.pump();
        expect(cancels, greaterThanOrEqualTo(1));
        await settle(
          () => find.text('Dibatalkan.').evaluate().isNotEmpty,
          'Show cancellation after the destination write fails',
        );
        expect(
          find.text('Laporan ditulis dan diverifikasi kembali.'),
          findsNothing,
        );
        final retry = find.ancestor(
          of: prepare,
          matching: find.byType(FilledButton),
        );
        await settle(
          () => tester.widget<FilledButton>(retry).onPressed != null,
          'Allow a new export after the canceled artifact is removed',
        );
        expect(tester.takeException(), isNull);
      } finally {
        if (writing.isCompleted && !finish.isCompleted) {
          finish.completeError(PlatformException(code: 'PUBLIC-cleanup'));
        }
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 80)),
        );
        await tester.pumpWidget(const SizedBox());
        session.dispose();
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(KasirPlatform.channel, null);
        var closed = false;
        Object? closeError;
        db.close().then<void>(
          (_) => closed = true,
          onError: (Object error, StackTrace _) {
            closeError = error;
            closed = true;
          },
        );
        await settle(() => closed, 'Drain fixture SQLite operations');
        if (closeError != null) throw closeError!;
        await tester.runAsync(() async {
          await databaseFactoryFfi.deleteDatabase(db.databasePath);
          await directory.delete();
        });
      }
    },
  );
}
