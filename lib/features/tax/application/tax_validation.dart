import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'tax_store.dart';

/// Staged restore must not silently drop a payable component or substitute
/// a current profile for the immutable revision used on the sale date.
abstract final class TaxValidation {
  static const invalid = FormatException('backupTaxInvalid');
  static Future<void> validate(DatabaseExecutor db) async {
    final latest = await TaxStore.profile(db);
    final flag = (await db.query(
      'store_feature_policy',
      columns: ['tax_enabled'],
      where: 'id=1',
    )).single;
    if ((flag['tax_enabled'] == 1) != latest.enabled) throw invalid;
    final code =
        (await db.query(
              'store_settings',
              columns: ['currency_code'],
              where: 'id=1',
            )).single['currency_code']
            as String;
    var rev = 0;
    while (true) {
      final rows = await db.query(
        'tax_profiles',
        where: 'revision>?',
        whereArgs: [rev],
        orderBy: 'revision',
        limit: 40,
      );
      for (final row in rows) {
        if (row['revision'] != ++rev || row['actor'] != 'owner') throw invalid;
        TaxProfile.read(
          rev,
          row['definition'] as String,
        ).validate(row['created_at'] as int, code);
      }
      if (rows.length < 40) break;
    }
    for (final sql in [
      """SELECT 1 FROM sale_transactions s WHERE
    (s.tax_revision>0 AND (SELECT COUNT(*) FROM sale_taxes WHERE sale_transaction_id=s.id)<>
    (SELECT COUNT(*) FROM sale_transaction_items WHERE sale_transaction_id=s.id)+(SELECT COUNT(*) FROM administration_charges WHERE sale_transaction_id=s.id))
    OR (s.tax_revision>0 AND s.total_rupiah<>(SELECT SUM(basis+added-rounding) FROM sale_taxes WHERE sale_transaction_id=s.id)) LIMIT 1""",
      """SELECT 1 FROM sale_taxes t JOIN sale_transactions s ON s.id=t.sale_transaction_id
    LEFT JOIN sale_transaction_items i ON i.id=t.item_id LEFT JOIN administration_charges a ON a.sale_transaction_id=s.id
    WHERE t.revision IS NOT s.tax_revision OR
    (t.item_id IS NOT NULL AND (i.sale_transaction_id IS NOT s.id OR i.product_id IS NOT t.component OR i.total_rupiah IS NOT t.basis-t.rounding OR i.rounding_minor IS NOT t.rounding))
    OR (t.item_id IS NULL AND (t.basis IS NOT a.amount_minor OR t.rounding IS NOT a.rounding_minor)) LIMIT 1""",
      """SELECT 1 FROM sale_returns r JOIN sale_transactions s ON s.id=r.sale_transaction_id WHERE s.tax_revision>0
    AND ((SELECT COUNT(*) FROM return_taxes WHERE sale_return_id=r.id)<>
    (SELECT COUNT(*) FROM sale_return_items WHERE sale_return_id=r.id)+(SELECT COUNT(*) FROM administration_returns WHERE sale_return_id=r.id)
    OR r.net_minor<>(SELECT SUM(basis+added-rounding) FROM return_taxes WHERE sale_return_id=r.id)) LIMIT 1""",
      """SELECT 1 FROM return_taxes t JOIN sale_returns r ON r.id=t.sale_return_id
    JOIN sale_taxes a ON a.component=t.component AND a.sale_transaction_id=t.sale_transaction_id
    LEFT JOIN sale_return_items i ON i.sale_return_id=r.id AND i.sale_transaction_item_id=a.item_id
    LEFT JOIN administration_returns c ON c.sale_return_id=r.id
    WHERE r.sale_transaction_id IS NOT t.sale_transaction_id OR t.basis-t.rounding IS NOT
    CASE WHEN t.component='admin' THEN c.amount_minor ELSE i.net_minor END LIMIT 1""",
      """SELECT 1 FROM tax_assignments a JOIN tax_profiles p ON p.revision=a.revision
    WHERE a.rule_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM json_each(p.definition,'\$.rules') j WHERE json_extract(j.value,'\$.id')=a.rule_id) LIMIT 1""",
    ]) {
      if ((await db.rawQuery(sql)).isNotEmpty) throw invalid;
    }
    String sale = '', component = '';
    while (true) {
      final rows = await db.rawQuery(
        """SELECT t.*,s.currency_code,s.created_at,p.definition FROM sale_taxes t
       JOIN sale_transactions s ON t.sale_transaction_id=s.id JOIN tax_profiles p ON t.revision=p.revision
       WHERE (t.sale_transaction_id,t.component)>(?,?) ORDER BY t.sale_transaction_id,t.component LIMIT 100""",
        [sale, component],
      );
      for (final row in rows) {
        sale = row['sale_transaction_id'] as String;
        component = row['component'] as String;
        final p = TaxProfile.read(
          row['revision'] as int,
          row['definition'] as String,
        );
        final snapshot = jsonDecode(row['snapshot'] as String) as TaxRow;
        final r = p.rule(
          (snapshot['rule'] as Map)['id'] as String,
          row['created_at'] as int,
          row['currency_code'] as String,
        );
        final part = AdaptiveTaxEngine.calculate(
          r,
          row['basis'] as int,
          snapshot['inclusive'] as bool,
          origin: snapshot['origin'] as String,
          modeOrigin: snapshot['modeOrigin'] as String?,
        );
        if (!p.enabled ||
            jsonEncode(part.facts(p.detailed)) != row['snapshot'] ||
            part.amounts().entries.any((e) => row[e.key] != e.value)) {
          throw invalid;
        }
      }
      if (rows.length < 100) break;
    }
    var cursor = 0;
    while (true) {
      final rows = await db.rawQuery(
        'SELECT rowid AS seq,* FROM sale_returns WHERE rowid>? ORDER BY rowid LIMIT 100',
        [cursor],
      );
      for (final doc in rows) {
        cursor = doc['seq'] as int;
        final parts = await db.rawQuery(
          """SELECT b.*,a.basis AS original_basis,a.added AS original_added,
        a.included AS original_included,a.rounding AS original_rounding,a.dpp AS original_dpp,
        COALESCE((SELECT SUM(x.basis-x.rounding) FROM return_taxes x JOIN sale_returns r ON r.id=x.sale_return_id
          WHERE x.sale_transaction_id=b.sale_transaction_id AND x.component=b.component AND r.rowid<?),0) AS previous
        FROM return_taxes b JOIN sale_taxes a USING(sale_transaction_id,component) WHERE b.sale_return_id=?""",
          [cursor, doc['id']],
        );
        for (final b in parts) {
          final expected = AdaptiveTaxEngine.correction(
            {
              ...b,
              for (final k in ['basis', 'added', 'included', 'rounding', 'dpp'])
                k: b['original_$k'],
            },
            b['previous'] as int,
            (b['basis'] as int) - (b['rounding'] as int),
          );
          if (expected.entries.any((e) => b[e.key] != e.value)) throw invalid;
        }
      }
      if (rows.length < 100) break;
    }
  }
}
