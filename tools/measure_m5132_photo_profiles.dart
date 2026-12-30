import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:image/image.dart' as img;
import 'package:kasir_app/features/product_photos/application/photo_encoding.dart';

double psnr(img.Image a, img.Image b) {
  var total = 0.0;
  for (final p in a) {
    final q = b.getPixel(p.x, p.y);
    total += pow(p.r - q.r, 2) + pow(p.g - q.g, 2) + pow(p.b - q.b, 2);
  }
  final mse = total / (a.width * a.height * 3);
  return mse == 0 ? 100 : 10 * log(255 * 255 / mse) / ln10;
}

img.Image resize(img.Image a, int edge) => img.copyResize(
  a,
  width: a.width >= a.height ? edge : null,
  height: a.height > a.width ? edge : null,
  interpolation: img.Interpolation.average,
);

void main(List<String> args) {
  if (args.length != 2) {
    throw ArgumentError(
      'Provide the source directory and an output directory.',
    );
  }
  final source = Directory(args[0]);
  final output = Directory(args[1])..createSync(recursive: true);
  final bitmap = img.Image(width: 570, height: 865)
    ..clear(img.ColorRgb8(227, 233, 239));
  const dark = 0x14212b;
  final stats = <Object>[];
  final subjects = ['chips.jpg', 'pie-original.jpg', 'glass.jpg'];
  final titles = [
    'Kemasan / cahaya dalam ruang',
    'Makanan / cahaya searah',
    'Minuman / pantulan kaca',
  ];
  void label(String text, int x, int y) => img.drawString(
    bitmap,
    text,
    font: img.arial14,
    x: x,
    y: y,
    color: img.ColorRgb8(dark >> 16, dark >> 8 & 255, dark & 255),
  );
  label('640 px / q75', 24, 12);
  label('800 px / q79', 222, 12);
  label('160 px / q75', 429, 12);
  for (final (row, key) in subjects.indexed) {
    final original = File('${source.path}/$key').readAsBytesSync();
    var bytes = original;
    final info = img.JpegDecoder().startDecode(bytes)!;
    if (info.width * info.height > maxPhotoPixels) {
      try {
        encodeProductPhoto(bytes);
        throw StateError('Oversized image unexpectedly allowed');
      } on FormatException {
        // Record the expected guard before creating an independent resized input.
      }
      final scaled = img.JpegDecoder(scale: 2).decode(bytes)!;
      bytes = img.encodeJpg(scaled, quality: 97);
    }
    final reference = img.bakeOrientation(img.decodeJpg(bytes)!);
    final watch = Stopwatch()..start();
    final a = encodeProductPhoto(bytes);
    final candidateUs = watch.elapsedMicroseconds;
    watch.reset();
    final b = encodeProductPhoto(bytes, edge: 800, quality: 79);
    final comparisonUs = watch.elapsedMicroseconds;
    final thumb = deriveProductThumbnail(a.jpeg);
    final actual = [a.jpeg, b.jpeg, thumb];
    final y = 49 + row * 272;
    label(titles[row], 18, y);
    final levels = <double>[];
    for (final (index, jpeg) in actual.indexed) {
      final edge = index == 2 ? 44 : 160;
      final resized = resize(img.decodeJpg(jpeg)!, edge);
      img.compositeImage(bitmap, resized, dstX: 20 + 198 * index, dstY: y + 28);
      final ref = resize(reference, edge);
      if (ref.width == resized.width && ref.height == resized.height) {
        levels.add(psnr(ref, resized));
      }
      label('${jpeg.length} B', 24 + 198 * index, y + 205);
    }
    stats.add({
      'source': key,
      'sourceBytes': original.length,
      'sourceWidth': info.width,
      'sourceHeight': info.height,
      'sourceWasResized': !identical(original, bytes),
      'candidate': {
        'width': a.width,
        'height': a.height,
        'bytes': a.jpeg.length,
        'processingUs': candidateUs,
      },
      'comparison': {
        'width': b.width,
        'height': b.height,
        'bytes': b.jpeg.length,
        'processingUs': comparisonUs,
      },
      'thumbBytes': thumb.length,
      'displayPsnrDbWhenExactDimensions': levels,
    });
  }
  File(
    '${output.path}/host-photo-quality.png',
  ).writeAsBytesSync(img.encodePng(bitmap));
  File(
    '${output.path}/host-photo-quality.json',
  ).writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(stats)}\n');
}
