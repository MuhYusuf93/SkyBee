import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as image;

const maxPhotoInputBytes = 10 * 1024 * 1024;
const maxPhotoPixels = 12000000;
const maxPhotoMasterBytes = 1024 * 1024;
typedef PreparedPhoto = ({Uint8List jpeg, int width, int height});

/// Decode off the UI isolate after checking dimensions and input format.
Future<PreparedPhoto> prepareProductPhoto(Uint8List bytes) =>
    Isolate.run(() => encodeProductPhoto(bytes));

PreparedPhoto encodeProductPhoto(
  Uint8List bytes, {
  int edge = 640,
  int quality = 75,
}) {
  if (bytes.isEmpty || bytes.length > maxPhotoInputBytes) {
    throw const FormatException('productPhotoInput');
  }
  final decoder = image.findDecoderForData(bytes);
  if (decoder is! image.JpegDecoder && decoder is! image.PngDecoder) {
    throw const FormatException('productPhotoInput');
  }
  final info = decoder!.startDecode(bytes);
  if (info == null ||
      info.numFrames != 1 ||
      info.width < 1 ||
      info.height < 1 ||
      info.width * info.height > maxPhotoPixels) {
    throw const FormatException('productPhotoInput');
  }
  final decoded = decoder.decodeFrame(0);
  if (decoded == null) throw const FormatException('productPhotoInput');
  return _jpeg(image.bakeOrientation(decoded), edge, quality);
}

PreparedPhoto _jpeg(image.Image source, int edge, int quality) {
  final horizontal = source.width >= source.height;
  final resized = source.width <= edge && source.height <= edge
      ? source
      : image.copyResize(
          source,
          width: horizontal ? edge : null,
          height: horizontal ? null : edge,
          interpolation: image.Interpolation.average,
        );
  // Start with new pixels to strip all source metadata, including EXIF/GPS.
  final clean = image.compositeImage(
    image.Image(width: resized.width, height: resized.height)
      ..clear(image.ColorRgb8(255, 255, 255)),
    resized,
  );
  final jpeg = image.encodeJpg(clean, quality: quality);
  if (jpeg.length > maxPhotoMasterBytes) {
    throw const FormatException('productPhotoInput');
  }
  return (jpeg: jpeg, width: clean.width, height: clean.height);
}

Future<Uint8List> prepareProductThumbnail(Uint8List master) =>
    Isolate.run(() => deriveProductThumbnail(master));

Uint8List deriveProductThumbnail(Uint8List master) {
  final decoded = image.decodeJpg(master);
  if (decoded == null) throw const FormatException('productPhotoInput');
  return _jpeg(decoded, 160, 75).jpeg;
}
