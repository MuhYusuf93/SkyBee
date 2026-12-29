import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:flutter/painting.dart';

import '../../../core/domain/app_error.dart';
import 'receipt_layout.dart';

/// Renders one page at a time so long receipts and Unicode text work offline
/// with the same glyph fallback as the app. The PDF only contains pixels and
/// fixed numeric page metadata.
Future<Uint8List> renderReceiptPdf(ReceiptLayout layout) =>
    renderDocumentPdf(layout.lines, width: 384, height: 590, margin: 8);

Future<Uint8List> renderDocumentPdf(
  Iterable<ReceiptLine> lines, {
  required int width,
  required int height,
  required double margin,
  String? continuationHeader,
  double leadingHeight = 0,
  void Function(ui.Canvas)? drawLeading,
  bool preserveImageShades = false,
}) async {
  final pages = <List<int>>[];
  var recorder = ui.PictureRecorder();
  var canvas = ui.Canvas(recorder);
  var y = margin;
  var size = 0;
  drawLeading?.call(canvas);
  y += leadingHeight;

  Future<void> flush() async {
    final picture = recorder.endRecording();
    try {
      final image = await picture.toImage(width, height);
      try {
        final rgba = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        final gray = Uint8List(width * height);
        for (var i = 0; i < gray.length; i++) {
          final alpha = rgba.getUint8(i * 4 + 3);
          if (preserveImageShades) {
            // Flutter supplies premultiplied channels. Composite luma on white.
            final grayValue =
                (299 * rgba.getUint8(i * 4) +
                    587 * rgba.getUint8(i * 4 + 1) +
                    114 * rgba.getUint8(i * 4 + 2) +
                    500) ~/
                1000;
            gray[i] = 255 - alpha + grayValue;
          } else {
            gray[i] = 255 - alpha;
          }
        }
        final compressed = ZLibEncoder().encode(gray);
        gray.fillRange(0, gray.length, 0);
        size += compressed.length;
        if (size > 7500000 || pages.length >= 100) {
          throw const AppError('m59FileLimit');
        }
        pages.add(compressed);
      } finally {
        image.dispose();
      }
    } finally {
      picture.dispose();
    }
    recorder = ui.PictureRecorder();
    canvas = ui.Canvas(recorder);
    y = margin;
    if (continuationHeader != null) {
      final header = TextPainter(
        text: TextSpan(
          text: continuationHeader,
          style: const TextStyle(
            color: ui.Color(0xff000000),
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout(maxWidth: width - margin * 2);
      try {
        header.paint(canvas, ui.Offset(margin, y));
        y += header.height + 10;
      } finally {
        header.dispose();
      }
    }
  }

  TextPainter layoutLine(ReceiptLine line) => TextPainter(
    text: TextSpan(
      text: line.text,
      style: TextStyle(
        color: const ui.Color(0xff000000),
        fontSize: line.large ? 19 : 13,
        fontWeight: line.bold ? FontWeight.bold : FontWeight.normal,
        height: 1.2,
      ),
    ),
    textDirection: ui.TextDirection.ltr,
    textAlign: line.align,
  )..layout(minWidth: width - margin * 2, maxWidth: width - margin * 2);
  final document = lines is List<ReceiptLine> ? lines : lines.toList();
  try {
    for (final (index, line) in document.indexed) {
      final painter = layoutLine(line);
      try {
        if (line.keepWithNext && index + 1 < document.length) {
          final next = layoutLine(document[index + 1]);
          try {
            if (y + painter.height + next.height + 3 > height - margin &&
                painter.height + next.height + 3 < height - 2 * margin - 30) {
              await flush();
            }
          } finally {
            next.dispose();
          }
        }
        var top = 0.0;
        for (final metric in painter.computeLineMetrics()) {
          final bottom = metric.baseline + metric.descent;
          final lineHeight = bottom - top;
          if (y + lineHeight > height - margin) await flush();
          canvas.save();
          canvas.clipRect(
            ui.Rect.fromLTWH(margin, y, width - margin * 2, lineHeight),
          );
          painter.paint(canvas, ui.Offset(margin, y - top));
          canvas.restore();
          y += lineHeight;
          top = bottom;
        }
        y += 3;
      } finally {
        painter.dispose();
      }
    }
    await flush();
    final output = BytesBuilder();
    final offsets = [0];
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
    final ids = [for (var i = 0; i < pages.length; i++) 3 + i * 3];
    object(
      '<< /Type /Pages /Kids [${ids.map((id) => '$id 0 R').join(' ')}] /Count ${pages.length} >>',
    );
    for (var i = 0; i < ids.length; i++) {
      final id = ids[i];
      object(
        '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 $width $height] '
        '/Resources << /XObject << /Receipt ${id + 1} 0 R >> >> /Contents ${id + 2} 0 R >>',
      );
      object(
        '<< /Type /XObject /Subtype /Image /Width $width /Height $height '
        '/ColorSpace /DeviceGray /BitsPerComponent 8 /Filter /FlateDecode /Length ${pages[i].length} >>',
        pages[i],
      );
      final instructions = ascii.encode(
        'q $width 0 0 $height 0 0 cm /Receipt Do Q',
      );
      object('<< /Length ${instructions.length} >>', instructions);
    }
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
    if (recorder.isRecording) recorder.endRecording().dispose();
    for (final page in pages) {
      page.fillRange(0, page.length, 0);
    }
  }
}
