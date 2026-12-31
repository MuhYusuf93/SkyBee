import 'dart:convert';
import 'dart:io';
import 'package:sqflite/sqflite.dart';
import '../data/database/database_coordinator.dart';
import '../data/database/encrypted_database.dart';
import '../data/database/schema.dart';
import 'skybee_upgrade_audit.dart';
import 'skybee_upgrade_proof.dart';

/// Debug exploration preflight for the reviewed additive schema upgrades from 54
/// path. A single coordinator lease covers capture, migration and comparison.
/// Does not reset, seed, export keys or relax the historical v13 audit.
final class SkybeeAdditiveUpgrade {
  static bool _supported(Object? version) =>
      version is int && version >= 54 && version <= Schema.version;

  static Future<void> run(
    DatabaseCoordinator database,
    File report, {
    File? previousReport,
    Future<Database> Function()? fixtureReadOnly,
    Future<void> Function()? afterPrepared,
  }) async {
    Map<String, Object?>? before;
    await database.openWithPreflight<void>(
      beforeOpen: () async {
        if (!await File(database.databasePath).exists()) {
          throw StateError('skybeeExistingDatabaseMissing');
        }
        final Database original;
        if (fixtureReadOnly != null) {
          original = await fixtureReadOnly();
        } else {
          final cipher = database.encryption!;
          await cipher.bootstrap();
          original = await EncryptedDatabase.openFile(
            database.databasePath,
            cipher.key,
            readOnly: true,
          );
        }
        try {
          final version = await original.getVersion();
          if (database.schemaVersion != Schema.version ||
              !_supported(version)) {
            throw StateError('skybeeAdditiveVersionUnsupported');
          }
          await Schema.verifyReleaseLineage(original, version);
          final currentProof = await report.exists();
          final proof = currentProof ? report : previousReport;
          if (proof != null && await proof.exists()) {
            final saved = jsonDecode(await proof.readAsString()) as Map;
            if (saved['status'] == 'prepared') {
              before = Map<String, Object?>.from(saved['before'] as Map);
              if (!_supported(before!['fromVersion'])) {
                throw StateError('skybeeAdditiveProofInvalid');
              }
              // A crash after migration may leave a prepared marker. Compare
              // it before permitting any normal startup writer to execute.
              await SkybeeUpgradeAudit.verify(original, before!);
            } else if (currentProof) {
              if (SkybeeUpgradeProof.isComplete(saved, Schema.version) &&
                  version == Schema.version) {
                return;
              }
              throw StateError('skybeeAdditiveProofInvalid');
            } else if (!SkybeeUpgradeProof.isComplete(
              saved,
              Schema.version - 1,
            )) {
              throw StateError('skybeeAdditiveProofInvalid');
            }
          }
          before ??= await SkybeeUpgradeAudit.capture(original);
          await report.writeAsString(
            jsonEncode({'status': 'prepared', 'before': before}),
            flush: true,
          );
          await afterPrepared?.call();
        } finally {
          await original.close();
        }
      },
      afterOpen: (sql) async {
        if (before == null) return;
        final proof = await SkybeeUpgradeAudit.verify(sql, before!);
        if ((await sql.rawQuery('PRAGMA foreign_key_check')).isNotEmpty ||
            (await sql.rawQuery('PRAGMA quick_check')).single.values.single !=
                'ok') {
          throw StateError('skybeeAdditiveIntegrityFailed');
        }
        await report.writeAsString(
          jsonEncode({...proof, 'foreignKeysValid': true, 'quickCheck': 'ok'}),
          flush: true,
        );
      },
    );
  }
}
