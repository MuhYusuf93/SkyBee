import 'dart:io';

import 'package:flutter/services.dart';
import 'package:kasir_platform/kasir_platform.dart';

enum BackupMode {
  safe('A', 'backup-master-v1'),
  simple('B', 'backup-installation-v1');

  const BackupMode(this.marker, this.keyName);
  final String marker;
  final String keyName;
}

enum BackupEnvelope {
  legacy(BackupMode.safe, 'legacy', 1),
  safe(BackupMode.safe, 'A', 1, header: 'SKYBEE-KASIR/1/A\n'),
  simple(BackupMode.simple, 'B', 1, header: 'SKYBEE-KASIR/1/B\n'),
  safeV2(BackupMode.safe, 'A2', 2, header: 'SKYBEE-KASIR/2/A\n'),
  portableSimple(BackupMode.simple, 'B2', 2, header: 'SKYBEE-KASIR/2/B\n'),
  localSafety(BackupMode.simple, 'L2', 2, header: 'SKYBEE-KASIR/2/L\n');

  const BackupEnvelope(this.mode, this.marker, this.format, {this.header});
  final BackupMode mode;
  final String marker;
  final int format;
  final String? header;
  bool get requiresCodeA => mode == BackupMode.safe;
  bool get isInstallationBound => this == simple || this == localSafety;
  String get restoreHint => switch (this) {
    portableSimple => 'm572PortableSimpleRestore',
    localSafety => 'm572LocalSafetyRestore',
    simple => 'm57SimpleRestoreHint',
    _ => throw StateError('Recovery credential required'),
  };
  static const safetyKeyName = 'backup-local-safety-v2';

  /// The outer header routes credential entry. The reader must authenticate
  /// those same bytes and verify the encrypted manifest before use.
  static Future<BackupEnvelope> peek(File file) async => (await read(file)).$1;

  static Future<(BackupEnvelope, String?)> read(File file) async {
    final handle = await file.open();
    try {
      final bytes = await handle.read(17);
      if (bytes.length == 17 && bytes.first == 40) return (legacy, null);
      final header = String.fromCharCodes(bytes);
      for (final format in values) {
        if (format.header != header) continue;
        if (format != portableSimple) return (format, null);
        final seed = await handle.read(32);
        if (seed.length == 32) {
          return (
            format,
            seed.map((octet) => octet.toRadixString(16).padLeft(2, '0')).join(),
          );
        }
        break;
      }
      throw const FormatException('archiveCannotBeValidated');
    } finally {
      await handle.close();
    }
  }

  Future<String> localKey(KasirPlatform platform) async {
    final alias = this == localSafety ? safetyKeyName : mode.keyName;
    try {
      return await platform.key(alias, allowCreate: false);
    } on PlatformException catch (error) {
      if (!isInstallationBound ||
          !{
            'key_missing',
            'authentication_failed',
            'platform_io_failed',
          }.contains(error.code)) {
        rethrow;
      }
      throw const FormatException('m57SimpleKeyUnavailable');
    }
  }
}
