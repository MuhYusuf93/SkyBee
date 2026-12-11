import 'package:timezone/timezone.dart' as tz;

/// Display names are metadata for ACTION_CREATE_DOCUMENT, never private paths.
/// Keep the archive extension and a single-component filename while
/// preserving user text (including spaces and Unicode) instead of slugging it.
final class BackupExportName {
  static const extension = '.kasirbackup';
  static const brand = 'skybee-kasir';

  /// Format the snapshot's own instant in its recorded store timezone.
  /// UTC is the fallback if a caller has no usable timezone metadata.
  static String defaultName({
    required int createdAt,
    required String? timeZone,
    String suffix = extension,
  }) {
    final instant = DateTime.fromMillisecondsSinceEpoch(createdAt, isUtc: true);
    DateTime local = instant;
    if (timeZone != null) {
      try {
        local = tz.TZDateTime.from(instant, tz.getLocation(timeZone));
      } on tz.LocationNotFoundException {
        // Legacy display metadata can be missing independently of the instant.
      }
    }
    String two(int value) => value.toString().padLeft(2, '0');
    final day =
        '${local.year.toString().padLeft(4, '0')}-${two(local.month)}-${two(local.day)}';
    final time = '${two(local.hour)}-${two(local.minute)}-${two(local.second)}';
    return 'backup-$brand-${day}_$time$suffix';
  }

  static String normalize(String input) {
    var value = input.trim();
    if (!value.toLowerCase().endsWith(extension)) value += extension;
    final stem = value.substring(0, value.length - extension.length);
    if (stem.trim().isEmpty ||
        stem.startsWith('.') ||
        stem.endsWith('.') ||
        value.length > 128 ||
        RegExp(r'[<>:"/\\|?*\x00-\x1f\x7f]').hasMatch(value)) {
      throw const FormatException('backupExportNameInvalid');
    }
    return '${value.substring(0, value.length - extension.length)}$extension';
  }
}
