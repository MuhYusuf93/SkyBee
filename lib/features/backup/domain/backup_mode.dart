import 'dart:io';

import 'package:flutter/services.dart';
import 'package:kasir_platform/kasir_platform.dart';

enum BackupMode {
  safe('A', 'backup-master-v1'),
  simple('B', 'backup-installation-v1');

  const BackupMode(this.marker, this.keyName);
  final String marker;
  final String keyName;

  /// A simple key is only created for new snapshots. Restore must use the
  /// original protected key and must never replace a missing one.
  Future<String> key(KasirPlatform platform, {bool create = false}) async {
    try {
      return await platform.key(keyName, allowCreate: this == simple && create);
    } on PlatformException {
      if (this != simple || create) rethrow;
      throw const FormatException('m57SimpleKeyUnavailable');
    }
  }
}

enum BackupEnvelope {
  legacy(BackupMode.safe),
  safe(BackupMode.safe),
  simple(BackupMode.simple);

  const BackupEnvelope(this.mode);
  final BackupMode mode;
  String get marker => this == legacy ? 'legacy' : mode.marker;

  /// This is a routing hint until the native reader authenticates the same
  /// header as associated data. The only headerless format has the exact Tink
  /// AES-256 streaming header length (40 bytes).
  static Future<BackupEnvelope> peek(File file) async {
    final handle = await file.open();
    try {
      final bytes = await handle.read(17);
      if (bytes.length == 17 && bytes.first == 40) return legacy;
      return switch (String.fromCharCodes(bytes)) {
        'SKYBEE-KASIR/1/A\n' => safe,
        'SKYBEE-KASIR/1/B\n' => simple,
        _ => throw const FormatException('archiveCannotBeValidated'),
      };
    } finally {
      await handle.close();
    }
  }
}
