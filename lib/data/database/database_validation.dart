import 'dart:convert';
import 'package:cryptography/cryptography.dart';
import 'package:sqflite/sqflite.dart';
import 'schema.dart';

/// Logical fingerprints stream rows in bounded pages, including SQLite metadata
/// omitted by sqlcipher_export. No row contents or credentials enter diagnostics.
final class DatabaseValidation {
  static Future<void> integrity(Database db) async {
    if ((await db.rawQuery('PRAGMA quick_check')).single.values.single !=
            'ok' ||
        (await db.rawQuery('PRAGMA foreign_key_check')).isNotEmpty) {
      throw StateError('databaseIntegrityFailed');
    }
    final version = await db.getVersion();
    if (version < 1 || version > Schema.version) {
      throw StateError('databaseVersionUnsupported');
    }
  }

  static String identifier(String value) => '"${value.replaceAll('"', '""')}"';

  static Future<Map<String, Object?>> fingerprint(
    Database db, {
    bool batchMetadata = false,
  }) async {
    final schema = await db.rawQuery(
      '''SELECT type,name,tbl_name,sql FROM sqlite_master
      WHERE sql IS NOT NULL ORDER BY type COLLATE BINARY,name COLLATE BINARY''',
    );
    final tables = [
      for (final row in await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' ORDER BY name COLLATE BINARY",
      ))
        row['name'] as String,
    ];
    String tableInfo(String name) => 'PRAGMA table_info(${identifier(name)})';
    final metadata = <String, List<Map<String, Object?>>>{};
    final emptyTables = <String>{};
    if (batchMetadata) {
      // Probe existence with metadata in the frozen snapshot. Empty tables
      // share the empty digest, and nonempty tables still hash one page at a
      // time in exactly the same order, including very large catalogs.
      for (var start = 0; start < tables.length; start += 24) {
        final names = tables.skip(start).take(24).toList();
        final batch = db.batch();
        for (final name in names) {
          batch.rawQuery(tableInfo(name));
          batch.rawQuery('SELECT 1 FROM ${identifier(name)} LIMIT 1');
        }
        final results = await batch.apply();
        for (var index = 0; index < names.length; index++) {
          final name = names[index];
          metadata[name] = (results[index * 2] as List)
              .map((row) => Map<String, Object?>.from(row as Map))
              .toList();
          if ((results[index * 2 + 1] as List).isEmpty) emptyTables.add(name);
        }
      }
    }
    final hashes = <String, String>{};
    for (final table in tables) {
      final columns = metadata[table] ?? await db.rawQuery(tableInfo(table));
      // All app tables have primary keys. Sort the complete key, including ties,
      // using BINARY. Offset here is validation under an exclusive frozen snapshot,
      // never UI pagination; the accumulator holds only one 100-row page.
      final keys = columns.where((e) => (e['pk'] as int) > 0).toList()
        ..sort((a, b) => (a['pk'] as int).compareTo(b['pk'] as int));
      final order = (keys.isEmpty ? columns : keys)
          .map((e) => '${identifier(e['name'] as String)} COLLATE BINARY')
          .join(',');
      final sink = Sha256().newHashSink();
      var offset = 0;
      while (!emptyTables.contains(table)) {
        final rows = await db.rawQuery(
          'SELECT * FROM ${identifier(table)} ORDER BY $order LIMIT 100 OFFSET ?',
          [offset],
        );
        for (final record in rows) {
          sink.add(utf8.encode('${jsonEncode(record)}\n'));
        }
        if (rows.length < 100) break;
        offset += rows.length;
      }
      sink.close();
      hashes[table] = (await sink.hash()).bytes
          .map((e) => e.toRadixString(16).padLeft(2, '0'))
          .join();
    }
    return {
      'schema': schema,
      'tables': hashes,
      'version': await db.getVersion(),
      'autoVacuum': (await db.rawQuery(
        'PRAGMA auto_vacuum',
      )).single.values.single,
      'applicationId': (await db.rawQuery(
        'PRAGMA application_id',
      )).single.values.single,
    };
  }
}
