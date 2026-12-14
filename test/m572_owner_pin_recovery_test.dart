import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/features/management/application/owner_pin_recovery_sheet.dart';
import 'package:kasir_app/features/management/presentation/owner_pin_recovery.dart';
import 'package:kasir_app/l10n/app_localizations.dart';
import 'package:kasir_app/l10n/app_localizations_id.dart';

const _code = '0123456789ABCDEF0123456789ABCDEF';
const _store = 'Toko Sintetis M5.7.2';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('email draft contains guidance and metadata only', () {
    final sheet = OwnerPinRecoverySheet(
      AppLocalizationsId(),
      _store,
      '14 Desember 2026 10.30',
      _code,
    );
    expect(sheet.subject, 'Kode Pemulihan PIN SkyBee Kasir — $_store');
    expect(sheet.emailBody, contains(_store));
    expect(sheet.emailBody, contains('14 Desember 2026 10.30'));
    expect(sheet.emailBody, contains('pilih Lupa PIN'));
    expect(
      sheet.emailBody,
      contains('berbeda dengan kode pemulihan Backup Aman'),
    );
    expect(sheet.emailBody, contains('yang Anda pilih untuk dilampirkan'));
    expect(sheet.emailBody, isNot(contains(_code)));
    expect(sheet.printLines, contains(_code));
  });

  testWidgets('printable PDF has one A4 image and a valid xref', (
    tester,
  ) async {
    final sheet = OwnerPinRecoverySheet(
      AppLocalizationsId(),
      _store,
      '14 Desember 2026 10.30',
      _code,
    );
    final bytes = (await tester.runAsync(() async {
      final font = FontLoader('Roboto')
        ..addFont(rootBundle.load('assets/fonts/Roboto-Regular.ttf'));
      await font.load();
      return sheet.pdf();
    }))!;
    final document = latin1.decode(bytes);
    expect(document, startsWith('%PDF-1.4\n'));
    expect(document, contains('/Count 1'));
    expect(document, contains('/MediaBox [0 0 595 842]'));
    final xref = int.parse(
      RegExp(r'startxref\n(\d+)\n').firstMatch(document)![1]!,
    );
    expect(document.substring(xref), startsWith('xref\n0 6\n'));
    final capture = Platform.environment['M572_CAPTURE_SYNTHETIC_PDF'];
    if (capture != null) File(capture).writeAsBytesSync(bytes);
  });

  testWidgets('confirm copy, hide recovery on background and require reveal', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          calls.add(call);
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: SingleChildScrollView(
            child: OwnerPinRecovery(
              code: _code,
              store: _store,
              created: DateTime(2026, 12, 14, 10, 30),
              acknowledgment: (ready) => FilledButton(
                onPressed: ready ? () {} : null,
                child: const Text('Acknowledge'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(_code), findsOneWidget);
    await tester.tap(find.text('Salin'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(_code), findsNothing);
    expect(calls.where((call) => call.method == 'Clipboard.setData'), isEmpty);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salin'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text(AppLocalizationsId().continueAction));
    await tester.pumpAndSettle();
    expect(
      calls.where((call) => call.method == 'Clipboard.setData'),
      hasLength(1),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.text(_code), findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text(_code), findsNothing);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Acknowledge'),
          )
          .onPressed,
      isNull,
    );
    await tester.tap(find.text(AppLocalizationsId().m53SetupShowRecovery));
    await tester.pump();
    expect(find.text(_code), findsOneWidget);
  });
}
