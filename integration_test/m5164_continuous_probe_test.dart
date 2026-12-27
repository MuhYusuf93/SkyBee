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
      const measurePitch = bool.fromEnvironment('KASIR_M5164_CONTINUOUS_PITCH');
      const holdLink = bool.fromEnvironment('KASIR_M5164_CONTINUOUS_HOLD_LINK');
      const linkObservation = Duration(seconds: 40);
      if (holdLink && !measurePitch) {
        throw StateError('Link observation requires the raster-only probe');
      }
      const code = holdLink
          ? '0015162476'
          : measurePitch
          ? '0015162472'
          : '0015162408';
      const width = 384;
      const stripeRows = 32;
      const widthBytes = width ~/ 8;
      const modulesDots = measurePitch ? 2 : 3;
      const rowsToPrint = measurePitch ? 34 * 8 : 64;
      const barsTop = measurePitch ? 48 : 0;
      // The reference layout uses 40 mm across with a +7.5 mm placement.
      const center = measurePitch ? (7.5 + 40 / 2) * 8 : width / 2;
      final modules = Code128Modules.numeric(code);
      final left = (center - modules.length * modulesDots / 2).floor();
      expect(left, greaterThanOrEqualTo(0));
      expect(left + modules.length * modulesDots, lessThanOrEqualTo(width));

      const decodedHeight = measurePitch ? rowsToPrint : 192;
      const decodedTop = (decodedHeight - rowsToPrint) ~/ 2;
      final pixels = Uint8List(widthBytes * decodedHeight);
      final frames = <Uint8List>[];
      for (var top = 0; top < rowsToPrint; top += stripeRows) {
        final rows = (rowsToPrint - top).clamp(1, stripeRows);
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder)
          ..drawColor(Colors.white, ui.BlendMode.src)
          ..translate(0, -top.toDouble());
        final ink = ui.Paint()
          ..color = Colors.black
          ..isAntiAlias = false;
        for (var col = 0; col < modules.length; col++) {
          if (modules[col]) {
            canvas.drawRect(
              ui.Rect.fromLTWH(
                (left + col * modulesDots).toDouble(),
                barsTop.toDouble(),
                modulesDots.toDouble(),
                64,
              ),
              ink,
            );
          }
        }
        final picture = recorder.endRecording();
        final image = await picture.toImage(width, rows);
        try {
          final frame = await ReceiptLayout.encodeTile(image);
          expect(frame.take(8), [0x1d, 0x76, 0x30, 0, widthBytes, 0, rows, 0]);
          expect(frame.length, 8 + widthBytes * rows);
          final offset = (decodedTop + top) * widthBytes;
          pixels.setRange(offset, offset + frame.length - 8, frame, 8);
          frames.add(frame);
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
      // The pitch measurement uses only raster commands, including blank
      // trailing rows. The short probe preserves its original fixed feed.
      final chunks = measurePitch
          ? frames
          : [
              Uint8List.fromList([
                ...frames.expand((frame) => frame),
                0x1b,
                0x4a,
                96,
              ]),
            ];
      final totalBytes = chunks.fold<int>(
        0,
        (sum, chunk) => sum + chunk.length,
      );
      expect(totalBytes, measurePitch ? 13128 : 3091);
      expect(chunks.every((chunk) => chunk.length <= 4096), isTrue);

      final armed = await const MethodChannel(
        'kasir_app/window_probe',
      ).invokeMethod<bool>('consumeM5164ContinuousProbe');
      if (measurePitch && armed != true) {
        debugPrint(
          'M5164_PITCH_PREFLIGHT {"decodedExact":true,"rasterRows":$rowsToPrint,"bytes":$totalBytes,"holdLink":$holdLink,"submitted":false}',
        );
        return;
      }
      expect(
        armed,
        isTrue,
        reason: 'Foreground fixture and paper confirmation required',
      );
      const platform = KasirPlatform();
      final paired = await platform.call<List<Object?>>('btPaired');
      final printer = paired.whereType<Map>().singleWhere(
        (device) => device['name'] == 'RPP02N' && device['paired'] == true,
      );
      const transport = NativePrinterTransport(platform);
      try {
        await transport.connect(printer['id'] as String);
        for (final chunk in chunks) {
          await transport.write(chunk);
        }
        await transport.finish();
        if (holdLink) {
          // Match OpenLabel's open connection during a timed observation.
          // Keep the link idle after the single raster, with no further writes.
          debugPrint('M5164_PITCH_LINK_HOLD ${linkObservation.inSeconds}');
          await Future<void>.delayed(linkObservation);
          final status = await platform.call<Map<Object?, Object?>>('btStatus');
          debugPrint('M5164_PITCH_LINK_BEFORE_CLOSE ${status['connected']}');
        }
      } finally {
        await transport.disconnect();
      }
      debugPrint(
        'M5164_CONTINUOUS_PROBE {"submitted":true,"bytes":$totalBytes,"rasterRows":$rowsToPrint,"fixedFeedDots":${measurePitch ? 0 : 96},"gapSeek":false,"holdLink":$holdLink,"physicalVerified":false}',
      );
    });
  });
}
