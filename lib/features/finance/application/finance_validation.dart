import 'package:sqflite/sqflite.dart';

import '../../../core/time/store_clock.dart';
import '../../../data/database/finance_schema.dart';
import '../../../data/database/finance_sources.dart';

/// Shared by native and Web staged restores. Checks fail before promotion.
abstract final class FinanceValidation {
  static Future<void> validate(DatabaseExecutor db) async {
    const invalid = FormatException('backupFinanceInvalid');
    final installed = {
      for (final row in await db.rawQuery(
        "SELECT name,sql FROM sqlite_master WHERE name LIKE 'finance_%'",
      ))
        row['name']: row['sql'],
    };
    for (final sql in financeSchema) {
      final name = sql.split(RegExp(r'[ (]+'))[2];
      if (installed[name] != sql) throw invalid;
    }
    if ((await db.rawQuery('''
      SELECT 1 FROM finance_entries e LEFT JOIN finance_opening o ON o.id=1
      WHERE o.id IS NULL OR e.currency_code<>o.currency_code OR e.currency_scale<>o.currency_scale
        OR e.mapping_epoch<>0 AND NOT EXISTS(SELECT 1 FROM finance_mappings m WHERE m.epoch=e.mapping_epoch)
        OR e.kind='opening' AND (e.related_id IS NOT o.operation_id
          OR e.source_at<>o.cutoff_at OR e.time_zone<>o.time_zone)
      UNION ALL
      SELECT 1 FROM finance_lines l JOIN finance_entries e ON e.id=l.entry_id
      LEFT JOIN finance_accounts a ON a.id=l.account_id
      WHERE l.account_id IS NOT NULL AND
        (a.id IS NULL OR a.currency_code<>e.currency_code OR a.currency_scale<>e.currency_scale)
      UNION ALL
      SELECT 1 FROM finance_lines GROUP BY entry_id HAVING SUM(minor)<>0 OR SUM(residual)<>0
      UNION ALL
      SELECT 1 FROM finance_opening o WHERE NOT EXISTS(SELECT 1 FROM audit_log a
        WHERE a.action='finance_opening_confirmed' AND a.entity_id=o.operation_id)
        OR NOT EXISTS(SELECT 1 FROM finance_entries WHERE kind='opening')
      UNION ALL
      SELECT 1 FROM finance_accounts a JOIN store_settings s ON s.id=1
      WHERE a.currency_code<>s.currency_code OR a.currency_scale<>s.currency_scale
      UNION ALL
      SELECT 1 FROM finance_mappings m JOIN payment_methods p ON p.id=m.method_id
      JOIN finance_accounts a ON a.id=m.account_id
      WHERE NOT (CASE p.kind WHEN 'cash' THEN a.kind='drawer'
        WHEN 'qris' THEN a.kind='pending' WHEN 'creditCard' THEN a.kind='pending'
        WHEN 'debitCard' THEN a.kind='pending' ELSE a.kind<>'drawer' END)
      LIMIT 1
      ''')).isNotEmpty) {
      throw invalid;
    }
    if ((await db.rawQuery('''
      SELECT 1 FROM finance_entries e WHERE e.kind='opening' AND (
        (e.coverage=32 AND EXISTS(SELECT 1 FROM finance_lines l WHERE l.entry_id=e.id))
        OR (e.coverage<>32 AND ((SELECT COUNT(*) FROM finance_lines l WHERE l.entry_id=e.id)<>2
          OR NOT EXISTS(SELECT 1 FROM finance_lines l WHERE l.entry_id=e.id AND l.leg='offset'
            AND l.account_key='openingOffset')
          OR NOT EXISTS(SELECT 1 FROM finance_lines l WHERE l.entry_id=e.id AND l.leg='position'
            AND (e.source_id=l.account_key OR e.source_id LIKE l.account_key||'/%')
            AND l.account_key IN('receivable','supplierPayable','refundPayable','inventory',
              'supplierCredit','tax','providerClearing')
            OR l.entry_id=e.id AND l.leg='position' AND e.source_id=l.account_id)))
      ) LIMIT 1
      ''')).isNotEmpty) {
      throw invalid;
    }
    final clock = StoreClock();
    for (final row in await db.rawQuery(
      'SELECT DISTINCT time_zone FROM finance_entries',
    )) {
      try {
        clock.validateZone(row['time_zone'] as String);
      } on Exception {
        throw invalid;
      }
    }
    for (final source in financeSources) {
      if ((await db.rawQuery(source.invalidEntries)).isNotEmpty) throw invalid;
    }
  }
}
