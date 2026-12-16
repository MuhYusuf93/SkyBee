import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/features/printer/application/receipt_layout.dart';
import 'package:kasir_app/features/printer/application/receipt_pdf.dart';
import 'package:kasir_app/features/printer/domain/printer_profile.dart';
import 'package:kasir_platform/kasir_platform.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated retained fixture required');
  }
  testWidgets(
    'M59 Android hands a synthetic PDF to the share chooser',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Text('SYNTHETIC M59 DIGITAL RECEIPT')),
        ),
      );
      await tester.pumpAndSettle();
      final handedOff = await tester.runAsync(() async {
        final layout = ReceiptLayout(
          const PrinterProfile(),
          List.generate(
            90,
            (i) => ReceiptLine('Synthetic Unicode · Kopi Ü $i — Rp 12.500'),
          ),
        );
        final bytes = await renderReceiptPdf(layout);
        expect(bytes.length, greaterThan(500));
        try {
          return await const KasirPlatform().call<bool>('shareReceiptPdf', {
            'name': 'struk-skybee-SYNTHETIC-20261216-120000.pdf',
            'bytes': bytes,
          });
        } finally {
          bytes.fillRange(0, bytes.length, 0);
        }
      });
      // This only asserts the Activity accepted ACTION_CHOOSER. The fixture
      // never selects an app, recipient or account and never sends the PDF.
      expect(handedOff, isTrue);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
