import 'dart:convert';
import 'dart:typed_data' show BytesBuilder;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/labels/application/qr_label_layout.dart';
import 'package:kasir_app/features/labels/domain/product_label.dart';
import 'package:kasir_app/features/printer/application/printer_document.dart';
import 'package:kasir_app/features/printer/domain/printer_profile.dart';

import 'm51_security_test.dart' show nativeWindowPrivacyProbe;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated label raster fixture required');
  }
  nativeWindowPrivacyProbe();
  testWidgets(
    'native ZXing reads the Code128 inside the requested TSPL label layout',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: Text('SkyBee label fixture'))),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        const code = '0012345678901';
        final snapshot = ProductLabelSnapshot(
          product: EntityId('12345678-1234-4abc-8def-123456789abc'),
          productRevision: 1,
          name: 'PUBLIC GAP LABEL',
          sku: '000001',
          barcode: code,
          price: Rupiah(10000),
          language: 'en',
          capturedAt: 1,
        );
        const uncalibrated = ProductLabelProfile(
          protocol: PrinterProtocol.tspl,
          widthMm: 50,
          heightMm: 40,
          gap: true,
          gapMm: 2,
          gapConfirmed: true,
          codeFormat: ProductLabelFormat.code128,
        );
        // The synthetic wide printhead tests the document geometry. The
        // guarded physical profile must still come from confirmed hardware.
        expect(
          () => uncalibrated.validate(hardware: const PrinterProfile()),
          throwsFormatException,
        );
        final media = ProductLabelProfile.fromJson({
          ...uncalibrated.toJson(),
          'printableWidthMm': 48,
        });
        final layout = QrLabelLayout(snapshot, media, const PrinterProfile());
        final widthDots = layout.profile.dots;
        expect(widthDots, 384);
        expect(layout.totalMediaMm, 42);
        expect(layout.qrBounds.left, greaterThanOrEqualTo(8));
        expect(layout.qrBounds.top, greaterThanOrEqualTo(8));
        expect(layout.qrBounds.right, lessThanOrEqualTo(widthDots - 8));
        expect(layout.qrBounds.bottom, lessThanOrEqualTo(media.heightDots - 8));

        final frames = await PrinterDocument(
          layout,
          pageMedia: media.pageMedia,
        ).frames().toList();
        expect(
          ascii.decode(frames.first),
          startsWith('SIZE 50.000 mm,40.000 mm\r\nGAP 2 mm,0 mm\r\n'),
        );
        expect(ascii.decode(frames.last), 'PRINT 1,1\r\n');
        final raster = BytesBuilder();
        var y = 0;
        for (final frame in frames.skip(1).take(frames.length - 2)) {
          final header = RegExp(r'^BITMAP 0,(\d+),48,(\d+),0,').firstMatch(
            ascii.decode(frame.take(32).toList(), allowInvalid: true),
          )!;
          expect(int.parse(header[1]!), y);
          final rows = int.parse(header[2]!);
          final payload = frame.sublist(header.end, frame.length - 2);
          expect(payload.length, rows * 48);
          raster.add([for (final value in payload) value ^ 255]);
          y += rows;
        }
        expect(y, media.heightDots);
        final bytes = raster.takeBytes();
        final decoded = await const MethodChannel('kasir_app/barcode_camera')
            .invokeMapMethod<String, Object?>('decodeQrRasterFixture', {
              'format': 'CODE_128',
              'width': widthDots,
              'height': media.heightDots,
              'pixels': bytes,
            });
        expect(decoded?['text'], code);
        expect(decoded?['format'], 'CODE_128');
        expect(decoded?['physicalCamera'], false);
        debugPrint(
          'M5164_GAP_LABEL_RESULT {"code128":true,"widthMm":50,"heightMm":40,"gapMm":2,"printableDots":384,"metricGapCommand":true,"physicalPrint":false}',
        );
      });
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
