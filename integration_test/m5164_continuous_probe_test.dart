import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/features/printer/application/printer_transport.dart';
import 'package:kasir_app/features/printer/application/receipt_layout.dart';
import 'package:kasir_app/features/printer/domain/code128_modules.dart';
import 'package:kasir_platform/kasir_platform.dart';

/// Exercise short ESC/POS raster stripes without any mark or gap search.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_M5164_CONTINUOUS_PROBE')) {
    throw StateError('Isolated continuous-paper probe required');
  }

  testWidgets('Submits one bounded continuous-paper Code128 raster', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('Continuous paper test'))),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      const code = '0015162408';
      const width = 384;
      const stripeRows = 32;
      const stripes = 2;
      const widthBytes = width ~/ 8;
      const modulesDots = 3;
      final modules = Code128Modules.numeric(code);
      final left = (width - modules.length * modulesDots) ~/ 2;
      expect(left, greaterThanOrEqualTo(0));

      const decodedHeight = 192;
      const decodedTop = (decodedHeight - stripeRows * stripes) ~/ 2;
      final pixels = Uint8List(widthBytes * decodedHeight);
      final job = BytesBuilder(copy: false);
      for (var stripe = 0; stripe < stripes; stripe++) {
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder)
          ..drawColor(Colors.white, ui.BlendMode.src);
        final ink = ui.Paint()
          ..color = Colors.black
          ..isAntiAlias = false;
        for (var col = 0; col < modules.length; col++) {
          if (modules[col]) {
            canvas.drawRect(
              ui.Rect.fromLTWH(
                (left + col * modulesDots).toDouble(),
                0,
                modulesDots.toDouble(),
                stripeRows.toDouble(),
              ),
              ink,
            );
          }
        }
        final picture = recorder.endRecording();
        final image = await picture.toImage(width, stripeRows);
        try {
          final frame = await ReceiptLayout.encodeTile(image);
          expect(frame.take(8), [
            0x1d,
            0x76,
            0x30,
            0,
            widthBytes,
            0,
            stripeRows,
            0,
          ]);
          expect(frame.length, 8 + widthBytes * stripeRows);
          final offset = (decodedTop + stripe * stripeRows) * widthBytes;
          pixels.setRange(offset, offset + frame.length - 8, frame, 8);
          job.add(frame);
        } finally {
          image.dispose();
          picture.dispose();
        }
      }
      final decoded = await const MethodChannel('kasir_app/barcode_camera')
          .invokeMapMethod<String, Object?>('decodeQrRasterFixture', {
            'format': 'CODE_128',
            'width': width,
            'height': decodedHeight,
            'pixels': pixels,
          });
      expect(decoded?['text'], code);
      // ESC J feeds a fixed 96 dots after the image to expose the bars at
      // the tear bar. It neither searches a sensor marker nor changes settings.
      job.add([0x1b, 0x4a, 96]);
      final bytes = job.takeBytes();
      expect(bytes.length, 3091);
      expect(bytes.length, lessThanOrEqualTo(4096));

      const platform = KasirPlatform();
      final paired = await platform.call<List<Object?>>('btPaired');
      final printer = paired.whereType<Map>().singleWhere(
        (device) => device['name'] == 'RPP02N' && device['paired'] == true,
      );
      const transport = NativePrinterTransport(platform);
      try {
        final armed = await const MethodChannel(
          'kasir_app/window_probe',
        ).invokeMethod<bool>('consumeM5164ContinuousProbe');
        expect(
          armed,
          isTrue,
          reason: 'Foreground fixture and paper confirmation required',
        );
        await transport.connect(printer['id'] as String);
        await transport.write(bytes);
        await transport.finish();
        debugPrint(
          'M5164_CONTINUOUS_PROBE {"submitted":true,"bytes":3091,"rasterRows":64,"fixedFeedDots":96,"gapSeek":false,"physicalVerified":false}',
        );
      } finally {
        await transport.disconnect();
      }
    });
  });
}
