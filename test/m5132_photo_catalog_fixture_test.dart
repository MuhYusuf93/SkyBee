import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;

import 'support/m5132_photo_samples.dart';

/// Generates distinct content off-device so synthetic printing and JPEG
/// creation never consume the device trial's thermal or memory budget.
void main() {
  test(
    'Build the deterministic 1000-image private fixture',
    () async {
      const count = 1000;
      final file = File('build/m5132/photo-fixture.pack');
      await file.parent.create(recursive: true);
      final handle = await file.open(mode: FileMode.write);
      Uint8List length(int n) =>
          (ByteData(4)..setUint32(0, n)).buffer.asUint8List();
      try {
        await handle.writeFrom(length(count));
        for (var at = 0; at < count; at += 64) {
          final blocks = await Future.wait([
            for (
              var offset = at;
              offset < (at + 64).clamp(0, count);
              offset += 16
            )
              Isolate.run(
                () => [
                  for (var i = offset; i < (offset + 16).clamp(0, count); i++)
                    _pair(i),
                ],
              ),
          ]);
          for (final pairs in blocks) {
            for (final (master, thumb) in pairs) {
              for (final bytes in [master, thumb]) {
                await handle.writeFrom(length(bytes.length));
                await handle.writeFrom(bytes);
              }
            }
          }
        }
        await handle.flush();
      } finally {
        await handle.close();
      }
      expect(await file.length(), greaterThan(1000000));
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}

(Uint8List, Uint8List) _pair(int i) {
  final source = i.isEven
      ? photoSample(i, width: 800, height: 540)
      : photoSample(i, width: 540, height: 800);
  final thumb = image.copyResize(
    source,
    width: i.isEven ? 160 : null,
    height: i.isEven ? null : 160,
    interpolation: image.Interpolation.average,
  );
  return (
    image.encodeJpg(source, quality: 79),
    image.encodeJpg(thumb, quality: 75),
  );
}
