import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:flutter/painting.dart';

import '../../../l10n/app_localizations.dart';

/// Owner PIN recovery material is route-local and never uses Backup Aman QR,
/// codes, or keys. Email uses only metadata and recovery instructions.
class OwnerPinRecoverySheet {
  const OwnerPinRecoverySheet(this.strings, this.store, this.date, this.code);

  final AppLocalizations strings;
  final String store, date, code;

  static const filename = 'SkyBee-PIN-Recovery.pdf';
  String get title => strings.m572OwnerRecoveryDocument;
  String get subject =>
      '${strings.m572OwnerRecoveryTitle} SkyBee Kasir — $store';
  String get storeLine => '${strings.storeName}: $store';
  String get dateLine => '${strings.m572OwnerRecoveryDate}: $date';
  String get instructions => strings.m572OwnerRecoverySteps;
  String get warnings => strings.m572OwnerRecoverySafety;
  String get emailBody => [
    title,
    storeLine,
    dateLine,
    strings.m572OwnerRecoveryPurpose,
    strings.m572OwnerRecoveryEmailAttachment,
    '${strings.m572OwnerRecoveryInstructions}:\n$instructions',
    '${strings.m572OwnerRecoveryImportant}:\n'
        '${warnings.split('\n').map((value) => '- $value').join('\n')}',
    strings.m572OwnerRecoveryEmailClose,
  ].join('\n\n');

  List<String> get printLines => [
    storeLine,
    dateLine,
    strings.m572OwnerRecoveryPrivate,
    strings.m572OwnerRecoveryTitle,
    code,
    strings.m572OwnerRecoveryPurpose,
    instructions,
    warnings,
  ];

  /// Paint a single A4 sheet using Flutter's offline text shaping. An RGB image
  /// avoids PDF font/character substitutions for the store name on Web.
  Future<Uint8List> pdf() async {
    const width = 595, height = 842, margin = 45.0, scale = 2;
    const ink = ui.Color(0xff19242e), accent = ui.Color(0xff136c6a);
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)..scale(scale.toDouble());
    canvas.drawColor(const ui.Color(0xffffffff), ui.BlendMode.src);
    double y = 51;
    void text(
      String value,
      double size, {
      bool bold = false,
      double gap = 9,
      ui.Color color = ink,
      int? maxLines,
    }) {
      final painter = TextPainter(
        text: TextSpan(
          text: value,
          style: TextStyle(
            color: color,
            fontSize: size,
            fontFamily: 'Roboto',
            height: 1.32,
            fontWeight: bold ? ui.FontWeight.w700 : ui.FontWeight.w400,
          ),
        ),
        textDirection: ui.TextDirection.ltr,
        maxLines: maxLines,
        ellipsis: maxLines == null ? null : '…',
      )..layout(maxWidth: width - margin * 2);
      painter.paint(canvas, ui.Offset(margin, y));
      y += painter.height + gap;
      painter.dispose();
    }

    canvas.drawRect(
      const ui.Rect.fromLTWH(margin, 39, width - margin * 2, 4),
      ui.Paint()..color = accent,
    );
    text('SKYBEE KASIR', 11, bold: true, color: accent);
    text(strings.m572OwnerRecoveryTitle, 32, bold: true, gap: 18);
    text(storeLine, 15, bold: true, maxLines: 3);
    text(dateLine, 12, gap: 21);
    text(strings.m572OwnerRecoveryPrivate, 12, bold: true, color: accent);
    // The code remains on one line and retains the original 32 hex characters.
    text(code, 22, bold: true, gap: 24);
    text(strings.m572OwnerRecoveryPurpose, 13, gap: 20);
    text(strings.m572OwnerRecoveryInstructions, 16, bold: true);
    text(instructions, 13, gap: 21);
    text(strings.m572OwnerRecoveryImportant, 16, bold: true);
    text(warnings, 13);

    final picture = recorder.endRecording();
    try {
      final image = await picture.toImage(width * scale, height * scale);
      try {
        final rgba = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        return _rasterPdf(width, height, scale, rgba);
      } finally {
        image.dispose();
      }
    } finally {
      picture.dispose();
    }
  }
}

/// A fixed PDF 1.4 container with one A4 page and one Flate-compressed image.
/// Only numeric dimensions and pixel bytes enter the serialization.
Uint8List _rasterPdf(int width, int height, int scale, ByteData raster) {
  final rgba = raster.buffer.asUint8List(
    raster.offsetInBytes,
    raster.lengthInBytes,
  );
  final rgb = Uint8List(width * height * scale * scale * 3);
  for (int source = 0, target = 0; source < rgba.length; source += 4) {
    rgb[target++] = rgba[source];
    rgb[target++] = rgba[source + 1];
    rgb[target++] = rgba[source + 2];
  }
  List<int> pixels;
  try {
    pixels = ZLibEncoder().encode(rgb);
  } finally {
    rgba.fillRange(0, rgba.length, 0);
    rgb.fillRange(0, rgb.length, 0);
  }
  try {
    final output = BytesBuilder();
    final offsets = <int>[0];
    void add(String value) => output.add(ascii.encode(value));
    void object(String body, [List<int>? stream]) {
      offsets.add(output.length);
      add('${offsets.length - 1} 0 obj\n$body');
      if (stream != null) {
        add('\nstream\n');
        output.add(stream);
        add('\nendstream');
      }
      add('\nendobj\n');
    }

    add('%PDF-1.4\n');
    object('<< /Type /Catalog /Pages 2 0 R >>');
    object('<< /Type /Pages /Kids [3 0 R] /Count 1 >>');
    object(
      '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 $width $height] '
      '/Resources << /XObject << /Sheet 4 0 R >> >> /Contents 5 0 R >>',
    );
    object(
      '<< /Type /XObject /Subtype /Image /Width ${width * scale} '
      '/Height ${height * scale} /ColorSpace /DeviceRGB /BitsPerComponent 8 '
      '/Filter /FlateDecode /Length ${pixels.length} >>',
      pixels,
    );
    final page = ascii.encode('q $width 0 0 $height 0 0 cm /Sheet Do Q');
    object('<< /Length ${page.length} >>', page);
    final xref = output.length;
    add('xref\n0 ${offsets.length}\n0000000000 65535 f \n');
    for (final offset in offsets.skip(1)) {
      add('${offset.toString().padLeft(10, '0')} 00000 n \n');
    }
    add(
      'trailer\n<< /Root 1 0 R /Size ${offsets.length} >>\nstartxref\n$xref\n%%EOF\n',
    );
    return output.takeBytes();
  } finally {
    pixels.fillRange(0, pixels.length, 0);
  }
}
