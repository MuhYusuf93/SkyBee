import 'package:sqflite/sqflite.dart';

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
        OR date(r.starts_on,'+0 days') IS NOT r.starts_on
        OR date(r.ends_on,'+0 days') IS NOT r.ends_on
        OR date(r.effective_on,'+0 days') IS NOT r.effective_on
        OR (r.revision=1 AND (r.action<>'created' OR r.period<>1))
        OR (r.revision>1 AND (previous.employee_id IS NULL OR r.action='created'
          OR r.period<>previous.period+(r.action='rehire')
          OR (r.action='rehire' AND (previous.ends_on IS NULL OR r.starts_on<=previous.ends_on))
          OR (r.effective_on<previous.effective_on AND NOT
             (previous.revision=1 AND r.action='edited' AND r.starts_on<>previous.starts_on))))
      UNION ALL
      SELECT 1 FROM employee_codes c WHERE NOT EXISTS(
        SELECT 1 FROM employee_revisions r WHERE r.employee_id=c.employee_id AND r.code=c.code)
      LIMIT 1''');
    if (invalid.isNotEmpty) {
      throw const FormatException('backupEmployeeHistoryInvalid');
    }
  }
}
