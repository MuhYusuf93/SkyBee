import 'package:timezone/timezone.dart' as tz;
import '../../../core/money/money.dart';
import 'backup_mode.dart';
import '../../../data/database/product_photo_schema.dart';
import '../../../data/database/schema.dart';

/// Versioned portable metadata contains checksums and provenance, never device
/// keys, recovery material, Google credentials or customer names.
final class BackupManifest {
  BackupManifest(this.values) {
    if (values['format'] is! int ||
        !const {1, 2}.contains(values['format']) ||
        (values['format'] == 1 &&
            (values.containsKey('codeB') || values.containsKey('envelope'))) ||
        (values['format'] == 2 &&
            (!const {'A', 'B'}.contains(values['codeB']) ||
                !const {'A2', 'B2', 'L2'}.contains(values['envelope']))) ||
        values['cipher'] != 'SQLCipher' ||
        values['archiveCipher'] != 'Tink-AES256-GCM-HKDF-64KiB' ||
        values['id'] is! String ||
        !RegExp(
          r'^[a-zA-Z0-9-]{1,80}$',
        ).hasMatch(values['id'] as String? ?? '') ||
        values['schema'] is! int ||
        values['createdAt'] is! int ||
        (values['createdAt'] as int) < 1 ||
        (values['createdAt'] as int) > 8640000000000000 ||
        (values['schema'] as int) < 1 ||
        values['files'] is! Map) {
      throw const FormatException('backupManifestInvalid');
    }
    for (final name in ['id', 'storeId', 'originId']) {
      if (values[name] is! String ||
          !RegExp(r'^[a-zA-Z0-9-]{1,80}$').hasMatch(values[name] as String)) {
        throw const FormatException('backupManifestInvalid');
      }
    }
    try {
      final currency = CurrencyPolicy.forCode(values['currency'] as String);
      if (values['currencyScale'] != currency.scale) {
        throw const FormatException('backupManifestInvalid');
      }
      tz.getLocation(values['timeZone'] as String);
      if (values['appVersion'] is! String ||
          !RegExp(
            r'^\d+\.\d+\.\d+\+\d+$',
          ).hasMatch(values['appVersion'] as String)) {
        throw const FormatException('backupManifestInvalid');
      }
    } catch (_) {
      throw const FormatException('backupManifestInvalid');
    }
    final files = values['files'] as Map;
    final photos = values['productPhotos'];
    final supportsPhotos = schema >= productPhotoVersion;
    if (schema == Schema.pinFreeManagementVersion &&
        (values.containsKey('productPhotos') ||
            files.containsKey('photos.bin'))) {
      throw const FormatException('storeSchemaLineageMismatch');
    }
    if (!files.containsKey('database.db') ||
        files.keys.any(
          (name) => !['database.db', 'logo.png', 'photos.bin'].contains(name),
        ) ||
        (supportsPhotos && photos != 'included' && photos != 'excluded') ||
        (!supportsPhotos && photos != null) ||
        (files.containsKey('photos.bin') != (photos == 'included'))) {
      throw const FormatException('backupManifestInvalid');
    }
    for (final value in files.values) {
      if (value is! Map ||
          value['bytes'] is! int ||
          (value['bytes'] as int) < 1 ||
          value['sha256'] is! String ||
          !RegExp(
            r'^[a-f0-9]{64}$',
          ).hasMatch(value['sha256'] as String? ?? '')) {
        throw const FormatException('backupManifestInvalid');
      }
    }
  }
  final Map<String, dynamic> values;
  String get id => values['id'] as String;
  bool get includesProductPhotos => values['productPhotos'] == 'included';
  int get schema => values['schema'] as int;
  String get storeId => values['storeId'] as String;
  String get originId => values['originId'] as String;

  /// Must run after native AEAD succeeds. A routing marker alone grants no trust.
  void requireEnvelope(BackupEnvelope envelope) {
    if (values['format'] != envelope.format ||
        (envelope.format == 2 &&
            (values['codeB'] != envelope.mode.marker ||
                values['envelope'] != envelope.marker))) {
      throw const FormatException('backupManifestInvalid');
    }
  }

  Map<String, dynamic> get files =>
      Map<String, dynamic>.from(values['files'] as Map);
}
