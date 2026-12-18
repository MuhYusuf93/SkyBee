import 'dart:math' as math;

import 'package:image/image.dart' as image;

const photoFamilies = [
  ('ORBIT', 'CITRUS', 'Sparkling drink', 0xff005a87),
  ('SUNLINE', 'OAT', 'Rolled grain', 0xff5e4527),
  ('HARBOR', 'COCOA', 'Dark blend', 0xff652a37),
  ('MEADOW', 'MINT', 'Fresh leaves', 0xff3e6423),
  ('SUMMIT', 'GINGER', 'Botanical drink', 0xffd27626),
  ('TIDELAND', 'BERRY', 'Fruit preserve', 0xff733b7c),
];

/// Deterministic fictitious package fronts with neighboring variants, small
/// text, colored facets, and low-amplitude texture rather than identical noise.
image.Image photoSample(int id, {int width = 880, int height = 660}) {
  final canvas = image.Image(width: width, height: height);
  final (brand, flavor, detail, color) =
      photoFamilies[id % photoFamilies.length];
  final random = math.Random(id);
  final rgb = [(color >> 16) & 255, (color >> 8) & 255, color & 255];
  final paper = (id.isEven ? 225 : 188) - id % 17;
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final inside =
          x > width * .19 &&
          x < width * .84 &&
          y > height * .09 &&
          y < height * .89;
      final stripe = (x + y) % 29 == 0 ? 10 : 0;
      final light = ((y / height - .5) * 36).round() + random.nextInt(11) - 5;
      final tone = inside ? rgb : [paper, paper - 6, paper - 18];
      canvas.setPixelRgb(
        x,
        y,
        (tone[0] + light + stripe).clamp(0, 255),
        (tone[1] + light).clamp(0, 255),
        (tone[2] + light).clamp(0, 255),
      );
    }
  }
  final x = (width * .25).round(), y = (height * .20).round();
  final white = image.ColorRgb8(246, 241, 221);
  image.fillRect(
    canvas,
    x1: x - 6,
    y1: y - 11,
    x2: (width * .75).round(),
    y2: y - 9,
    color: white,
  );
  final signature = image.Image(width: 250, height: 70, numChannels: 4)
    ..clear(image.ColorRgba8(0, 0, 0, 0));
  image.drawString(
    signature,
    brand,
    font: image.arial48,
    x: 0,
    y: 0,
    color: white,
  );
  image.drawString(
    signature,
    flavor,
    font: image.arial24,
    x: 2,
    y: 45,
    color: white,
  );
  image.compositeImage(
    canvas,
    image.copyResize(
      signature,
      width: (width * .49).round(),
      interpolation: image.Interpolation.linear,
    ),
    dstX: x,
    dstY: y,
  );
  final radius = (width * .046).round();
  final badge = image.ColorRgb8((id * 23 + 95) % 220 + 35, 190, 144);
  image.fillCircle(
    canvas,
    x: (width * .72).round(),
    y: (height * .64).round(),
    radius: radius,
    color: badge,
  );
  final details = [
    detail,
    'Lot ${id.toString().padLeft(5, '0')}  /  ${220 + id % 18} g',
    'Ingredients and preparation',
    'Fictitious packaging for test use',
  ];
  for (final (i, line) in details.indexed) {
    image.drawString(
      canvas,
      line,
      font: image.arial14,
      x: x,
      y: (height * .52).round() + i * 18,
      color: white,
    );
  }
  for (var row = 0; row < 18; row++) {
    final start = x + row * 6;
    image.fillRect(
      canvas,
      x1: start,
      y1: (height * .77).round(),
      x2: start + (row + id) % 4,
      y2: (height * .83).round(),
      color: white,
    );
  }
  return canvas;
}

Map<String, int> photoStats(List<int> values) {
  if (values.isEmpty) return {'n': 0};
  final sorted = values.toList()..sort();
  return {
    'n': sorted.length,
    'p50': sorted[(sorted.length - 1) ~/ 2],
    'p95': sorted[(sorted.length * .95).ceil() - 1],
    'max': sorted.last,
  };
}
