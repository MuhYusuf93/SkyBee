import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/labels/application/qr_label_layout.dart';
import 'package:kasir_app/features/labels/domain/product_label.dart';
import 'package:kasir_app/features/printer/application/printer_document.dart';
import 'package:kasir_app/features/printer/application/receipt_layout.dart';
import 'package:kasir_app/features/printer/domain/printer_profile.dart';

void m53QrLabelRendererSuite() {
  ProductLabelSnapshot snapshot({
    String? name,
    Money? price,
    String? barcode,
  }) => ProductLabelSnapshot(
    product: EntityId('12345678-1234-4abc-8def-123456789abc'),
    productRevision: 1,
    name: name ?? 'PUBLIC QR LABEL',
    sku: '000000001',
    price: price ?? Money(12345, 'IDR', 0),
    language: 'id',
    capturedAt: 1,
    barcode: barcode,
  );
  test(
    'TSPL page keeps the label width and bounds the raster to the printhead',
    () async {
      const hardware = PrinterProfile();
      const profile = ProductLabelProfile(
        protocol: PrinterProtocol.tspl,
        widthMm: 50,
        heightMm: 40,
        gap: true,
        gapConfirmed: true,
        printableWidthMm: 48,
        codeFormat: ProductLabelFormat.code128,
      );
      final json = profile.toJson();
      final decoded = ProductLabelProfile.fromJson(json);
      expect(decoded.printableWidthMm, 48);
      final legacy = ProductLabelProfile.fromJson(
        {...json}..remove('printableWidthMm'),
      );
      expect(legacy.printableWidthMm, isNull);
      expect(() => legacy.validate(hardware: hardware), throwsFormatException);
      for (final changes in [
        {'printableWidthMm': 51},
        {'printableWidthMm': 49},
        {'widthMm': 59},
        {'gap': false},
        {'gapConfirmed': false},
        {'protocol': 'escPosColumn'},
      ]) {
        expect(
          () => ProductLabelProfile.fromJson({
            ...json,
            ...changes,
          }).validate(hardware: hardware),
          throwsFormatException,
        );
      }
      final layout = QrLabelLayout(
        snapshot(barcode: '0012345678901'),
        decoded,
        hardware,
      );
      final image = await layout.image();
      try {
        expect((image.width, image.height), (384, 320));
        final raster = (await ReceiptLayout.encodeTile(image)).sublist(8);
        final frames = await PrinterDocument(
          layout,
          pageMedia: decoded.pageMedia,
        ).frames().toList();
        expect(
          ascii.decode(frames.first),
          startsWith('SIZE 50.000 mm,40.000 mm\r\nGAP 2 mm,0 mm\r\n'),
        );
        expect(ascii.decode(frames.last), 'PRINT 1,1\r\n');
        var row = 0;
        final data = BytesBuilder();
        for (final frame in frames.skip(1).take(frames.length - 2)) {
          final header = RegExp(r'^BITMAP 0,(\d+),48,(\d+),0,').firstMatch(
            ascii.decode(frame.take(32).toList(), allowInvalid: true),
          )!;
          expect(int.parse(header[1]!), row);
          row += int.parse(header[2]!);
          data.add([
            for (final b in frame.sublist(header.end, frame.length - 2))
              b ^ 255,
          ]);
        }
        expect(row, 320);
        expect(data.takeBytes(), raster);
        final bounds = layout.qrBounds;
        final quietDots = (layout.moduleMm * 8 * 10).toInt();
        final centerRow = bounds.center.dy.toInt();
        bool blackAt(int x) =>
            (raster[centerRow * 48 + (x >> 3)] & (128 >> (x & 7))) != 0;
        for (var x = 0; x < quietDots; x++) {
          expect(blackAt(bounds.left.toInt() + x), false);
          expect(blackAt(bounds.right.toInt() - x - 1), false);
        }
        expect(blackAt(bounds.left.toInt() + quietDots), true);
        expect(bounds.left, greaterThanOrEqualTo(8));
        expect(bounds.right, lessThanOrEqualTo(376));
      } finally {
        image.dispose();
      }
    },
  );
  test('ESC/POS gap raster leaves the blank tail for sensor advance', () async {
    const hardware = PrinterProfile();
    const profile = ProductLabelProfile(
      protocol: PrinterProtocol.escPosRaster,
      widthMm: 50,
      printableWidthMm: 48,
      gap: true,
      gapConfirmed: true,
      offsetYmm: 1,
      price: true,
      codeFormat: ProductLabelFormat.code128,
    );
    final layout = QrLabelLayout(
      snapshot(barcode: '0015162408'),
      profile,
      hardware,
    );
    final image = await layout.image();
    try {
      final preview = await ReceiptLayout.encodeTile(image);
      final frames = await PrinterDocument(
        layout,
        pageMedia: profile.pageMedia,
      ).frames().toList();
      expect((image.width, image.height), (384, 320));
      expect(frames.last, [0x1d, 0x0c]);
      final raster = BytesBuilder();
      for (final stripe in frames.take(frames.length - 1)) {
        expect(stripe.take(6), [0x1d, 0x76, 0x30, 0, 48, 0]);
        expect(stripe.length, 8 + 48 * stripe[6]);
        raster.add(stripe.sublist(8));
      }
      final data = raster.takeBytes();
      expect(data.length, lessThan(48 * 320));
      expect(data, preview.sublist(8, 8 + data.length));
      expect(preview.skip(8 + data.length), everyElement(0));
      final continuous = await PrinterDocument(layout).frames().toList();
      expect(continuous.first, [0x1b, 0x40]);
      expect(continuous.where((f) => f.length == 2 && f[0] == 0x1d), isEmpty);
      expect(
        () => ProductLabelProfile.fromJson({
          ...profile.toJson(),
          'gapConfirmed': false,
        }),
        throwsFormatException,
      );
    } finally {
      image.dispose();
    }
  });
  test('M54 Code 128 preserves quiet zones and rejects narrow media', () async {
    const profile = ProductLabelProfile(
      protocol: PrinterProtocol.escPosRaster,
      widthMm: 48,
      codeFormat: ProductLabelFormat.code128,
    );
    expect(
      ProductLabelProfile.fromJson(profile.toJson()).codeFormat,
      ProductLabelFormat.code128,
    );
    expect(
      ProductLabelProfile.fromJson(
        const ProductLabelProfile(
          protocol: PrinterProtocol.escPosRaster,
        ).toJson(),
      ).codeFormat,
      ProductLabelFormat.qr,
    );
    final layout = QrLabelLayout(
      snapshot(barcode: '0012345678901'),
      profile,
      const PrinterProfile(),
    );
    final bounds = layout.qrBounds;
    final unit = (layout.moduleMm * 8).toInt();
    expect(unit, greaterThanOrEqualTo(2));
    final img = await layout.image();
    try {
      final pixels = (await img.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      int redAt(int x) =>
          pixels.getUint8((bounds.center.dy.toInt() * img.width + x) * 4);
      final left = bounds.left.toInt(), right = bounds.right.toInt();
      for (var i = 0; i < 10 * unit; i++) {
        expect(redAt(left + i), 255);
        expect(redAt(right - i - 1), 255);
      }
      expect(redAt(left + 10 * unit), 0);
    } finally {
      img.dispose();
    }
    expect(
      () => QrLabelLayout(
        snapshot(barcode: 'LONG-ASCII-' * 4),
        profile,
        const PrinterProfile(),
      ),
      throwsFormatException,
    );
    expect(
      () => QrLabelLayout(snapshot(), profile, const PrinterProfile()),
      throwsFormatException,
    );
  });
  test(
    'M53 QR label physical offsets translate every preview and printer pixel by eight dots per millimetre',
    () async {
      final value = snapshot(name: 'A');
      final base = QrLabelLayout(
        value,
        const ProductLabelProfile(
          protocol: PrinterProtocol.escPosRaster,
          widthMm: 48,
          heightMm: 64,
        ),
        const PrinterProfile(),
      );
      final moved = QrLabelLayout(
        value,
        const ProductLabelProfile(
          protocol: PrinterProtocol.escPosRaster,
          widthMm: 48,
          heightMm: 64,
          offsetXmm: 3,
          offsetYmm: 2,
        ),
        const PrinterProfile(),
      );
      expect(moved.qrBounds.left - base.qrBounds.left, 24);
      expect(moved.qrBounds.top - base.qrBounds.top, 16);
      final original = await base.image(), shifted = await moved.image();
      try {
        final before = (await original.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!,
            after = (await shifted.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!;
        var wrong = 0;
        for (var y = 0; y < shifted.height; y++) {
          for (var x = 0; x < shifted.width; x++) {
            final at = (y * shifted.width + x) * 4;
            for (var channel = 0; channel < 4; channel++) {
              final expected = x < 24 || y < 16
                  ? 255
                  : before.getUint8(
                      ((y - 16) * original.width + x - 24) * 4 + channel,
                    );
              if (after.getUint8(at + channel) != expected) wrong++;
            }
          }
        }
        expect(
          wrong,
          0,
          reason:
              'The entire label translates by3mm/2mm without scaling, clipping or new black pixels',
        );
        final expected = (await ReceiptLayout.encodeTile(shifted)).sublist(8);
        final actual = BytesBuilder();
        await for (final frame in PrinterDocument(moved).frames()) {
          if (frame.length >= 8 && frame[0] == 0x1d && frame[1] == 0x76) {
            actual.add(frame.sublist(8));
          }
        }
        final output = actual.takeBytes();
        expect(output.length, expected.length);
        var differingBytes = 0;
        for (var i = 0; i < output.length; i++) {
          if (output[i] != expected[i]) differingBytes++;
        }
        expect(
          differingBytes,
          0,
          reason: 'Printer raster uses the same translated pixels',
        );
      } finally {
        original.dispose();
        shifted.dispose();
      }
    },
  );
  test(
    'M53 QR label rendered pixels preserve every integer module and all four quiet margins',
    () async {
      final layout = QrLabelLayout(
        snapshot(),
        const ProductLabelProfile(
          protocol: PrinterProtocol.escPosRaster,
          price: true,
        ),
        const PrinterProfile(),
      );
      final image = await layout.image();
      try {
        expect(image.width, 320);
        expect(image.height, 320);
        expect(layout.moduleMm, .5);
        final rgba = (await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!,
            box = layout.qrBounds;
        var wrong = 0;
        for (var y = 0; y < layout.qrSide; y++) {
          for (var x = 0; x < layout.qrSide; x++) {
            final row = y ~/ layout.media.moduleDots - 4,
                col = x ~/ layout.media.moduleDots - 4;
            final dark =
                row >= 0 &&
                col >= 0 &&
                row < layout.qr.moduleCount &&
                col < layout.qr.moduleCount &&
                layout.qr.isDark(row, col);
            final at =
                ((box.top.toInt() + y) * image.width + box.left.toInt() + x) *
                4;
            if (rgba.getUint8(at) != (dark ? 0 : 255) ||
                rgba.getUint8(at + 1) != (dark ? 0 : 255) ||
                rgba.getUint8(at + 2) != (dark ? 0 : 255) ||
                rgba.getUint8(at + 3) != 255) {
              wrong++;
            }
          }
        }
        expect(
          wrong,
          0,
          reason:
              'No antialias, fractional scaling, text overlap or missing quiet modules',
        );
      } finally {
        image.dispose();
      }
    },
  );
  test(
    'M53 QR label tiled and full preview share every monochrome bit with actual ESC/POS frames',
    () async {
      final layout = QrLabelLayout(
        snapshot(),
        const ProductLabelProfile(protocol: PrinterProtocol.escPosRaster),
        const PrinterProfile(),
      );
      final image = await layout.image();
      late Uint8List expected;
      try {
        expected = Uint8List.fromList(
          (await ReceiptLayout.encodeTile(image)).sublist(8),
        );
      } finally {
        image.dispose();
      }
      final all = BytesBuilder();
      await for (final tile in layout.tiles()) {
        try {
          expect(tile.height, lessThanOrEqualTo(24));
          all.add((await ReceiptLayout.encodeTile(tile)).sublist(8));
        } finally {
          tile.dispose();
        }
      }
      expect(all.takeBytes(), expected);
      final output = BytesBuilder();
      final frames = await PrinterDocument(layout).frames().toList();
      for (final frame in frames) {
        if (frame.length >= 8 && frame[0] == 0x1d && frame[1] == 0x76) {
          output.add(frame.sublist(8));
        }
      }
      expect(output.takeBytes(), expected);
      expect(frames.last, [10, 10, 10]);
    },
  );
  test(
    'M53 QR label refuses tiny modules narrow media excessive offsets and clipped price instead of shrinking QR',
    () {
      expect(
        () => QrLabelLayout(
          snapshot(),
          const ProductLabelProfile(
            protocol: PrinterProtocol.escPosRaster,
            moduleDots: 3,
          ),
          const PrinterProfile(),
        ),
        throwsFormatException,
      );
      expect(
        () => QrLabelLayout(
          snapshot(),
          const ProductLabelProfile(
            protocol: PrinterProtocol.escPosRaster,
            moduleDots: 12,
          ),
          const PrinterProfile(),
        ),
        throwsFormatException,
      );
      expect(
        () => QrLabelLayout(
          snapshot(
            name: 'PUBLIC LONG NAME PUBLIC LONG NAME PUBLIC LONG NAME',
            price: Money(Money.maxAmountMinor, 'USD', 2),
          ),
          const ProductLabelProfile(
            protocol: PrinterProtocol.escPosRaster,
            widthMm: 24,
            heightMm: 24,
            price: true,
          ),
          const PrinterProfile(),
        ),
        throwsFormatException,
      );
      expect(
        () => QrLabelLayout(
          snapshot(),
          const ProductLabelProfile(
            protocol: PrinterProtocol.escPosRaster,
            widthMm: 70,
          ),
          const PrinterProfile(),
        ),
        throwsFormatException,
      );
    },
  );
  for (final protocol in PrinterProtocol.values) {
    test(
      'M53 QR label ${protocol.name} uses one declared protocol and preserves separate receipt profile',
      () async {
        final receipt = PrinterProfile(protocol: protocol),
            before = jsonEncode(PrinterProfile(protocol: protocol).toJson());
        final layout = QrLabelLayout(
          snapshot(),
          ProductLabelProfile(protocol: protocol),
          receipt,
        );
        final frames = await PrinterDocument(layout).frames().toList();
        expect(jsonEncode(receipt.toJson()), before);
        expect(receipt.feed, 3);
        expect(receipt.topFeed, 3);
        expect(frames.every((f) => f.length <= 2048), isTrue);
        if (protocol == PrinterProtocol.tspl) {
          expect(ascii.decode(frames.first), contains('GAP 0,0'));
          expect(ascii.decode(frames.last), 'PRINT 1,1\r\n');
        } else if (protocol == PrinterProtocol.cpcl) {
          expect(ascii.decode(frames.first), contains('JOURNAL'));
          expect(ascii.decode(frames.last), 'PRINT\r\n');
        } else {
          expect(frames.first, [0x1b, 0x40]);
          expect(frames.last, [10, 10, 10]);
        }
      },
    );
  }
  test(
    'M53 confirmed gap media rejects unsupported protocols and uses one TSPL page',
    () async {
      for (final protocol in [
        PrinterProtocol.escPosColumn,
        PrinterProtocol.cpcl,
      ]) {
        expect(
          () => QrLabelLayout(
            snapshot(),
            ProductLabelProfile(
              protocol: protocol,
              gap: true,
              gapConfirmed: true,
            ),
            const PrinterProfile(),
          ),
          throwsFormatException,
        );
      }
      expect(
        () => QrLabelLayout(
          snapshot(),
          const ProductLabelProfile(protocol: PrinterProtocol.tspl, gap: true),
          const PrinterProfile(),
        ),
        throwsFormatException,
      );
      const media = ProductLabelProfile(
        protocol: PrinterProtocol.tspl,
        gap: true,
        gapConfirmed: true,
        gapMm: 3,
        offsetXmm: 1,
        offsetYmm: 1,
      );
      final layout = QrLabelLayout(snapshot(), media, const PrinterProfile());
      final frames = await PrinterDocument(
        layout,
        pageMedia: media.pageMedia,
      ).frames().toList();
      final headers = frames
          .where(
            (f) =>
                f.length >= 4 &&
                ascii.decode(f.take(4).toList(), allowInvalid: true) == 'SIZE',
          )
          .toList();
      expect(headers.length, 1);
      expect(
        ascii.decode(headers.single),
        startsWith('SIZE 40.000 mm,40.000 mm\r\nGAP 3 mm,0 mm\r\n'),
      );
      expect(layout.profile.feed, 0);
      expect(layout.profile.topFeed, 0);
      expect(layout.totalMediaMm, 43);
    },
  );
}
