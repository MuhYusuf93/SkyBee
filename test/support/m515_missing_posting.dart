import 'package:sqflite/sqflite.dart';

/// Synthetic archive fault keeps the operational fact and restores the exact
/// trigger definitions so the staged validator must detect the missing journal.
Future<void> removeFinancePosting(Transaction sql, String id) async {
  const names = [
    'finance_source_postings_no_delete',
    'finance_lines_no_delete',
    'finance_entries_no_delete',
  ];
  final restoreSql = <String>[];
  for (final name in names) {
    restoreSql.add(
      (await sql.query(
            'sqlite_master',
            columns: ['sql'],
            where: 'name=?',
            whereArgs: [name],
          )).single['sql']
          as String,
    );
    await sql.execute('DROP TRIGGER $name');
  }
  for (final table in [
    'finance_source_postings',
    'finance_lines',
    'finance_entries',
  ]) {
    await sql.delete(
      table,
      where: table == 'finance_entries' ? 'id=?' : 'entry_id=?',
      whereArgs: [id],
    );
  }
  for (final statement in restoreSql) {
    await sql.execute(statement);
  }
}
