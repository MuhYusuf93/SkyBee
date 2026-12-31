import 'dart:convert';
import 'package:cryptography/cryptography.dart';
import 'package:sqflite/sqflite.dart';
import 'attendance_schema.dart';
import 'schema.dart';

/// Logical fingerprints stream rows in bounded pages, including SQLite metadata
/// omitted by sqlcipher_export. No row contents or credentials enter diagnostics.
final class DatabaseValidation {
  static final _attendanceDefinitions = {
    for (final table in ['attendance_sessions', 'attendance_event_revisions'])
      table: attendanceSchema.singleWhere(
        (sql) => sql.startsWith('CREATE TABLE $table('),
      ),
  };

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
    await Schema.verifyReleaseLineage(db, version);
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
    final definitions = {
      for (final row in schema.where((row) => row['type'] == 'table'))
        row['name']: row['sql'],
    };
    for (final table in tables) {
      final columns = metadata[table] ?? await db.rawQuery(tableInfo(table));
      final keys = columns.where((e) => (e['pk'] as int) > 0).toList()
        ..sort((a, b) => (a['pk'] as int).compareTo(b['pk'] as int));
      final keyNames = keys.map((e) => e['name'] as String).toList();
      final order =
          (keyNames.isEmpty
                  ? columns.map((e) => e['name'] as String)
                  : keyNames)
              .map((name) => '${identifier(name)} COLLATE BINARY')
              .join(',');
      // Use the proven BINARY keys only for the known attendance definitions.
      // Omitting COLLATE in the cursor predicate lets SQLite seek the index.
      // The legacy TEXT session key may contain NULL in an imported snapshot.
      final definition = _attendanceDefinitions[table];
      final seek =
          definition != null &&
          definitions[table] == definition &&
          (table != 'attendance_sessions' ||
              (await db.rawQuery(
                'SELECT 1 FROM attendance_sessions WHERE id IS NULL LIMIT 1',
              )).isEmpty);
      final source = 'SELECT * FROM ${identifier(table)}';
      final cursorKeys = keyNames.map(identifier).join(',');
      final placeholders = List.filled(keyNames.length, '?').join(',');
      final sink = Sha256().newHashSink();
      var offset = 0;
      List<Object?>? cursor;
      // Keep the historical ordering, full row encoding and bounded page size
      // for both paths under the same frozen snapshot.
      while (!emptyTables.contains(table)) {
        final after = cursor == null
            ? ''
            : 'WHERE ($cursorKeys)>($placeholders) ';
        final rows = seek
            ? await db.rawQuery(
                '$source ${after}ORDER BY $order LIMIT 100',
                cursor,
              )
            : await db.rawQuery('$source ORDER BY $order LIMIT 100 OFFSET ?', [
                offset,
              ]);
        for (final record in rows) {
          sink.add(utf8.encode('${jsonEncode(record)}\n'));
        }
        if (rows.length < 100) break;
        if (seek) {
          cursor = keyNames.map((key) => rows.last[key]).toList();
        } else {
          offset += rows.length;
        }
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
