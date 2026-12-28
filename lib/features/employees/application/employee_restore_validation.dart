import 'package:sqflite/sqflite.dart';

import '../domain/employee.dart';
import '../domain/employee_revision_rules.dart';

/// Restore authenticates the archive first, then verifies that its current
/// directory and reserved codes agree with the immutable personnel history.
final class EmployeeRestoreValidation {
  static Future<void> validate(DatabaseExecutor db) async {
    const fields = [
      'period',
      'code',
      'name',
      'name_key',
      'phone',
      'job',
      'work_type',
      'notes',
      'status',
      'archived',
      'starts_on',
      'ends_on',
      'account',
      'effective_on',
    ];
    final invalid = await db.rawQuery('''
      SELECT 1 FROM employees e
      LEFT JOIN employee_revisions r
        ON r.employee_id=e.id AND r.revision=e.revision
      WHERE r.employee_id IS NULL OR ${fields.map((field) => 'e.$field IS NOT r.$field').join(' OR ')}
      UNION ALL
      SELECT 1 FROM employee_revisions r
      LEFT JOIN employees e ON e.id=r.employee_id
      LEFT JOIN employee_revisions previous
        ON previous.employee_id=r.employee_id AND previous.revision=r.revision-1
      LEFT JOIN employee_codes code ON code.code=r.code
      WHERE e.id IS NULL OR r.revision>e.revision OR code.employee_id IS NOT e.id
        OR NOT EXISTS(SELECT 1 FROM installation_metadata i WHERE i.id=r.actor_installation_id)
        OR (r.revision>1 AND previous.employee_id IS NULL)
      UNION ALL
      SELECT 1 FROM employee_codes c WHERE NOT EXISTS(
        SELECT 1 FROM employee_revisions r WHERE r.employee_id=c.employee_id AND r.code=c.code)
      UNION ALL
      SELECT 1 FROM employees WHERE account IS NOT NULL GROUP BY account HAVING count(*)>1
      LIMIT 1''');
    if (invalid.isNotEmpty) _invalid();

    // Carry only the previous revision and preceding period across each page.
    // A correction after rehire must still respect the prior period's end.
    Map<String, Object?>? previous;
    String? priorPeriodEnd;
    while (true) {
      final rows = await db.query(
        'employee_revisions',
        where: previous == null ? null : '(employee_id,revision)>(?,?)',
        whereArgs: previous == null
            ? null
            : [previous['employee_id'], previous['revision']],
        orderBy: 'employee_id,revision',
        limit: 128,
      );
      if (rows.isEmpty) return;
      for (final row in rows) {
        if (previous?['employee_id'] != row['employee_id']) {
          previous = null;
          priorPeriodEnd = null;
        }
        final action = EmployeeAction.values.byName(row['action'] as String);
        final reason = row['reason'] as String?;
        if (action == EmployeeAction.rehire) {
          priorPeriodEnd = previous?['ends_on'] as String?;
        }
        if (!EmployeeRevisionRules.validTransition(
              previous,
              row,
              action,
              reason,
            ) ||
            !EmployeeRevisionRules.validPeriod(
              row['starts_on'] as String,
              row['ends_on'] as String?,
              previousEnd: priorPeriodEnd,
            )) {
          _invalid();
        }
        previous = row;
      }
    }
  }

  static Never _invalid() =>
      throw const FormatException('backupEmployeeHistoryInvalid');
}
