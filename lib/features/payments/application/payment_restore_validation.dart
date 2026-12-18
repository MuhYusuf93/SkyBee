import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/domain/value_types.dart';
import '../../cashier/domain/checkout_settlement.dart';
import '../domain/payment_rules.dart';
import 'payment_store.dart';

/// Verify financial facts from their own snapshots before trusting a staged
/// backup. Current method rates are irrelevant to a historical collection.
abstract final class PaymentRestoreValidation {
  static const invalid = FormatException('backupPaymentFactsInvalid');

  static Future<void> validate(DatabaseExecutor db) async {
    for (final query in [
      """SELECT 1 FROM payments p WHERE
        (p.kind='receipt' AND p.amount_rupiah IS NOT COALESCE(
          (SELECT SUM(e.amount_minor) FROM payment_events e WHERE e.payment_id=p.id),0))
        OR (p.kind='reversal' AND EXISTS(SELECT 1 FROM payment_events e WHERE e.payment_id=p.id))
        LIMIT 1""",
      """SELECT 1 FROM payment_events e
        LEFT JOIN payment_methods m ON m.id=e.method_id
        JOIN payments p ON p.id=e.payment_id
        LEFT JOIN payment_cash_sources c ON c.payment_id=p.id
        WHERE typeof(e.ordinal)<>'integer' OR e.ordinal NOT BETWEEN 0 AND 8
          OR typeof(e.amount_minor)<>'integer' OR e.amount_minor<=0
          OR (e.method_id IS NULL AND (e.method_kind IS NOT NULL OR e.method_name IS NOT NULL OR e.fee_minor IS NOT NULL))
          OR (e.method_id IS NOT NULL AND (e.method_kind IS NOT m.kind OR e.method_name IS NULL))
          OR (e.method_revision IS NOT NULL AND (e.method_revision<0 OR e.method_revision>m.revision))
          OR (e.method_kind='cash' AND (e.fee_status IS NOT 'knownZero' OR
            c.source IS NOT 'drawer' AND NOT EXISTS(
              SELECT 1 FROM checkout_payment_links l JOIN checkout_tenders t ON t.sale_transaction_id=l.sale_transaction_id
              WHERE l.payment_id=p.id AND t.applied_minor=e.amount_minor)))

          OR (e.fee_minor IS NOT NULL AND (typeof(e.fee_minor)<>'integer' OR e.fee_minor<0 OR e.fee_minor>e.amount_minor))
        LIMIT 1""",
      """SELECT 1 FROM payment_events e JOIN checkout_payment_links l ON l.payment_id=e.payment_id
        JOIN checkout_tenders t ON t.sale_transaction_id=l.sale_transaction_id
        GROUP BY e.payment_id
        HAVING SUM(CASE WHEN e.method_kind='cash' THEN e.amount_minor ELSE 0 END) IS NOT t.applied_minor
        LIMIT 1""",
      r'''SELECT 1 FROM administration_charges a,json_each(a.eligible_json) j
        LEFT JOIN sale_transaction_items i ON i.sale_transaction_id=a.sale_transaction_id AND i.product_id=j.key
        WHERE i.id IS NULL OR typeof(j.value)<>'integer'
          OR j.value IS NOT i.total_rupiah+i.rounding_minor+COALESCE((
            SELECT SUM(json_extract(x.value,'$.loyaltyDiscount'))
            FROM json_each(i.adaptive_price_json,'$.allocations') x
          ),0) LIMIT 1''',
      """SELECT 1 FROM administration_returns a JOIN sale_returns r ON r.id=a.sale_return_id
        LEFT JOIN administration_charges c ON c.sale_transaction_id=r.sale_transaction_id
        GROUP BY r.sale_transaction_id
        HAVING c.amount_minor IS NULL OR SUM(a.amount_minor)>c.amount_minor-c.rounding_minor LIMIT 1""",
      """SELECT 1 FROM payment_refund_sources x JOIN sale_return_refunds f ON f.id=x.refund_id
        JOIN sale_returns r ON r.id=f.sale_return_id
        JOIN payment_events e ON e.payment_id=x.payment_id AND e.ordinal=x.ordinal
        WHERE f.method<>'external' OR e.method_kind IS NULL OR e.method_kind='cash' OR NOT EXISTS(
          SELECT 1 FROM payment_allocations a WHERE a.payment_id=x.payment_id
          AND a.sale_transaction_id=r.sale_transaction_id AND a.amount_rupiah>=f.amount_minor)
        LIMIT 1""",
      """SELECT 1 FROM payment_refund_sources x JOIN sale_return_refunds f ON f.id=x.refund_id
        JOIN payment_events e ON e.payment_id=x.payment_id AND e.ordinal=x.ordinal
        GROUP BY x.payment_id,x.ordinal HAVING SUM(f.amount_minor)>e.amount_minor LIMIT 1""",
      """SELECT 1 FROM payment_refund_sources x JOIN sale_return_refunds f ON f.id=x.refund_id
        JOIN sale_returns r ON r.id=f.sale_return_id
        JOIN payment_allocations a ON a.payment_id=x.payment_id AND a.sale_transaction_id=r.sale_transaction_id
        GROUP BY x.payment_id,x.ordinal,r.sale_transaction_id HAVING SUM(f.amount_minor)>a.amount_rupiah LIMIT 1""",
      """SELECT 1 FROM payment_settings_history h LEFT JOIN audit_log a ON a.id=h.id
        WHERE a.action IS NOT 'payment_settings_changed' OR a.actor_role IS NOT 'owner'
          OR a.entity_id IS NOT h.subject OR json_valid(h.after_json)=0
          OR (h.before_json IS NOT NULL AND json_valid(h.before_json)=0) LIMIT 1""",
    ]) {
      if ((await db.rawQuery(query)).isNotEmpty) throw invalid;
    }
    try {
      final builtIns = {
        for (final method in PaymentInstrument.builtIns) method.id: method,
      };
      await _walk(
        db,
        'SELECT * FROM payment_methods WHERE id>? ORDER BY id LIMIT 100',
        'id',
        (row) {
          final method = PaymentStore.instrument(row);
          validatePaymentLabel(method.name);
          final builtin = builtIns.remove(method.id);
          if (row['normalized_name'] != normalizeName(method.name) ||
              (builtin != null &&
                  (builtin.name != method.name ||
                      builtin.kind != method.kind ||
                      !method.active)) ||
              (!method.builtIn && method.kind == PaymentKind.cash)) {
            throw invalid;
          }
        },
      );
      if (builtIns.isNotEmpty) throw invalid;
      final currency = CurrencyPolicy.forCode(
        (await db.query(
              'store_settings',
              columns: ['currency_code'],
              where: 'id=1',
            )).single['currency_code']
            as String,
      );
      await _walk(
        db,
        """SELECT * FROM cart_drafts
        WHERE id>? AND payment_events_json IS NOT NULL ORDER BY id LIMIT 100""",
        'id',
        (row) {
          final parts = NonCashTender.decode(
            row['payment_events_json'],
            currency,
          );
          if (row['cash_input'] != 1 ||
              parts.any((part) => part.amount.amountMinor <= 0)) {
            throw invalid;
          }
        },
      );
      await _walk(
        db,
        """SELECT e.*,p.currency_code,p.currency_scale
        FROM payment_events e JOIN payments p ON p.id=e.payment_id
        WHERE (e.payment_id,e.ordinal)>(?,?) ORDER BY e.payment_id,e.ordinal LIMIT 100""",
        'payment_id',
        (row) {
          final name = row['method_name'] as String?;
          if (name != null) validatePaymentLabel(name);
          final status = row['fee_status'];
          final rule = ProcessingRule.decode(row['fee_rule'] as String?);
          if (rule == null) {
            if (!(row['method_kind'] == 'cash' &&
                    status == 'knownZero' &&
                    row['fee_minor'] == 0 ||
                row['method_kind'] != 'cash' &&
                    status == 'unknown' &&
                    row['fee_minor'] == null)) {
              throw invalid;
            }
          } else if (row['method_kind'] == null ||
              row['method_kind'] == 'cash' ||
              status != (rule.explicitlyFree ? 'knownZero' : 'estimated') ||
              rule.estimate(
                    Money(
                      row['amount_minor'] as int,
                      row['currency_code'] as String,
                      row['currency_scale'] as int,
                    ),
                  ) !=
                  row['fee_minor']) {
            throw invalid;
          }
        },
        tieBreaker: 'ordinal',
      );
      await _walk(
        db,
        """SELECT c.*,r.definition,s.currency_code FROM administration_charges c
        JOIN administration_rules r ON r.revision=c.rule_revision
        JOIN sale_transactions s ON s.id=c.sale_transaction_id
        WHERE c.sale_transaction_id>? ORDER BY c.sale_transaction_id LIMIT 100""",
        'sale_transaction_id',
        (row) {
          final eligible = Map<String, int>.from(
            jsonDecode(row['eligible_json'] as String) as Map,
          );
          final rule = AdminRule.decode(
            row['rule_revision'] as int,
            row['definition'] as String,
          );
          final calculated = rule.charge(eligible);
          if (eligible.values.any((amount) => amount <= 0) ||
              rule.label != row['label'] ||
              rule.currency.code != row['currency_code'] ||
              calculated?.amount != row['amount_minor'] ||
              calculated?.basis != row['basis_minor']) {
            throw invalid;
          }
        },
      );
      final current = await PaymentStore.adminOn(db);
      if (current?.enabled == true && current!.currency.code != currency.code) {
        throw invalid;
      }
    } catch (_) {
      throw invalid;
    }
  }

  static Future<void> _walk(
    DatabaseExecutor db,
    String query,
    String key,
    void Function(Map<String, Object?>) visit, {
    String? tieBreaker,
  }) async {
    var cursor = '';
    var ordinal = -1;
    while (true) {
      final rows = await db.rawQuery(query, [
        cursor,
        if (tieBreaker != null) ordinal,
      ]);
      for (final row in rows) {
        visit(row);
        cursor = row[key] as String;
        if (tieBreaker != null) ordinal = row[tieBreaker] as int;
      }
      if (rows.length < 100) return;
    }
  }
}
