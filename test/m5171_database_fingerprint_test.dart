import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/data/database/attendance_schema.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  test(
    'attendance keyset preserves every row and the original binary digest',
    () async {
      final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
      addTearDown(db.close);
      for (final table in [
        'attendance_sessions',
        'attendance_event_revisions',
      ]) {
        await db.execute(
          attendanceSchema.singleWhere(
            (sql) => sql.startsWith('CREATE TABLE $table('),
          ),
        );
      }
      final batch = db.batch();
      for (var i = 119; i >= 0; i--) {
        final session = '${i.isEven ? 'a' : 'A'}-$i';
        batch.rawInsert(
          '''
        INSERT INTO attendance_sessions(
          id, employee_id, work_day, zone, period, recorded_revision,
          period_revision, recorded_status, mode, break_mode, break_minutes,
          late_grace, early_grace, overtime, first_at, last_at, state, revision
        ) VALUES(?, 'worker', '2026-12-01', 'Asia/Jakarta',
          1, 1, 1, 'active', 'free', 'none', 0, 0, 0, 0, 100, 200, 'closed', 2)
      ''',
          [session],
        );
        for (var event = 2; event >= 1; event--) {
          batch.rawInsert(
            '''
          INSERT INTO attendance_event_revisions(
            session_id, event_no, version, session_revision, operation_key,
            action, actual_at, recorded_at, offset_minutes, method, actor,
            reason, clock_alert
          ) VALUES(?, ?, 1, ?, ?, 'arrive', 100, 200, 420, 'manual',
            'owner', 'Synthetic event', 0)
        ''',
            [session, event, event, '$session-$event'],
          );
        }
      }
      await batch.apply(noResult: true);

      Future<String> expected(String table, String order) async {
        final rows = await db.rawQuery('SELECT * FROM $table ORDER BY $order');
        final encoded = rows.map((row) => '${jsonEncode(row)}\n').join();
        final hash = await Sha256().hash(utf8.encode(encoded));
        return hash.bytes
            .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
            .join();
      }

      Future<void> compareBothPaths() async {
        final events = await expected(
          'attendance_event_revisions',
          'session_id COLLATE BINARY,event_no COLLATE BINARY,version COLLATE BINARY',
        );
        final sessions = await expected(
          'attendance_sessions',
          'id COLLATE BINARY',
        );
        for (final batchMetadata in [false, true]) {
          final snapshot = await DatabaseValidation.fingerprint(
            db,
            batchMetadata: batchMetadata,
          );
          expect(snapshot['tables'], {
            'attendance_event_revisions': events,
            'attendance_sessions': sessions,
          });
        }
      }

      await compareBothPaths();
      await db.execute("UPDATE attendance_sessions SET id=NULL WHERE id='a-0'");
      await compareBothPaths();
    },
  );
}
