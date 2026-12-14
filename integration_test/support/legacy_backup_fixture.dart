import 'dart:convert';
import 'dart:io';

import 'package:kasir_app/data/database/durable_promotion.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_platform/kasir_platform.dart';

/// Builds a historical envelope from a real encrypted synthetic snapshot.
Future<File> legacyBackupFixture(
  KasirPlatform platform,
  PortableBackup source,
  String sourceCode,
  BackupEnvelope legacy,
  String outputCode,
  Directory root, {
  bool preReceiptPreferences = false,
}) async {
  final input = await BackupEnvelope.peek(source.file);
  final temp = await root.createTemp('legacy-');
  try {
    final raw = Directory('${temp.path}/raw');
    final manifest = await BackupService.authenticateEnvelope(
      platform,
      source.file,
      raw,
      input,
      sourceCode,
      32 * 1024 * 1024,
    );
    final oldDb = File('${temp.path}/old.db');
    final cipher = await EncryptedDatabase.openFile(
      '${raw.path}/database.db',
      await BackupService.portableDatabaseKey(
        sourceCode,
        manifest.id,
        envelope: input,
      ),
    );
    final outputKey = await BackupService.portableDatabaseKey(
      outputCode,
      manifest.id,
    );
    try {
      await EncryptedDatabase.export(cipher, oldDb.path, outputKey);
    } finally {
      await cipher.close();
    }
    if (preReceiptPreferences) {
      final previous = await EncryptedDatabase.openFile(oldDb.path, outputKey);
      try {
        // V64 added this single field. Recreate the V63 shape on the fixture.
        await previous.execute(
          'ALTER TABLE store_settings DROP COLUMN receipt_content_flags',
        );
        await previous.execute('PRAGMA user_version = 63');
      } finally {
        await previous.close();
      }
    }
    final archive = File('${root.path}/history-${legacy.marker}.kasirbackup');
    final historicalManifest = Map.of(manifest.values)
      ..remove('codeB')
      ..remove('envelope');
    await platform.call<bool>('packArchive', {
      'output': archive.path,
      'key': outputCode,
      if (legacy != BackupEnvelope.legacy) 'codeB': legacy.marker,
      'manifest': jsonEncode({
        ...historicalManifest,
        'format': 1,
        if (preReceiptPreferences) 'schema': 63,
        'files': {
          ...manifest.files,
          'database.db': {
            'bytes': await oldDb.length(),
            'sha256': await DurablePromotion.digest(oldDb),
          },
        },
      }),
      'files': {
        'database.db': oldDb.path,
        if (manifest.files.containsKey('logo.png'))
          'logo.png': '${raw.path}/logo.png',
      },
    });
    return archive;
  } finally {
    await temp.delete(recursive: true);
  }
}
