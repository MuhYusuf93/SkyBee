import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/features/attendance/application/attendance_export.dart';

import 'support/m5171_physical_cards.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'A07 render isolated QR and Code 128 cards for independent decoding',
    () async {
      const directory = String.fromEnvironment('M5171_CARD_RASTER_DIRECTORY');
      final output = directory.isEmpty
          ? null
          : await Directory(directory).create(recursive: true);
      for (final (name, token, barcode, width, height) in [
        ('scanner-code128', scannerFixtureCard, true, 1050, 120),
        (
          'mixed-hex-print',
          'SB-A9f27c4e0df137b85aa62c9ef071384d5be9c0f2a',
          true,
          595,
          120,
        ),
        (
          'dense-hex-print',
          'SB-Aabcdefabcdefabcdefabcdefabcdefabcdefabcd',
          true,
          595,
          120,
        ),
        ('camera-qr', cameraFixtureCard, false, 520, 520),
      ]) {
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder);
        canvas.drawColor(const ui.Color(0xffffffff), ui.BlendMode.src);
        drawAttendanceCard(canvas, token, barcode: barcode, width: width);
        final picture = recorder.endRecording();
        final image = await picture.toImage(width, height);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        expect(png, isNotNull);
        if (output != null) {
          await File(
            '${output.path}/$name.png',
          ).writeAsBytes(png!.buffer.asUint8List(), flush: true);
          if (name.endsWith('-print')) {
            await File('${output.path}/$name.pdf').writeAsBytes(
              await attendanceCardPdf(token, barcode: barcode),
              flush: true,
            );
          }
        }
        image.dispose();
        picture.dispose();
      }
    },
  );
}
