import 'printer_profile.dart';

/// Explicit gap media. The operator confirms that the selected printer
/// protocol can register this stock before any label is submitted.
final class PrinterPageMedia {
  const PrinterPageMedia({
    required this.widthMm,
    required this.heightMm,
    required this.gapMm,
    required this.gapConfirmed,
  });
  final int widthMm, heightMm, gapMm;
  final bool gapConfirmed;

  static bool supportsGap(PrinterProtocol protocol) =>
      protocol == PrinterProtocol.tspl ||
      protocol == PrinterProtocol.escPosRaster;

  void validate(PrinterProfile profile) {
    if (!gapConfirmed ||
        !supportsGap(profile.protocol) ||
        widthMm < 24 ||
        widthMm > 80 ||
        heightMm < 24 ||
        heightMm > 120 ||
        gapMm < 1 ||
        gapMm > 6 ||
        profile.dots > widthMm * 8 ||
        widthMm > profile.paperMm ||
        profile.pageRows != heightMm * 8 ||
        profile.feed != 0 ||
        profile.topFeed != 0) {
      throw const FormatException('m53LabelGapUnsupported');
    }
  }
}
