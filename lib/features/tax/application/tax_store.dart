import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../../cashier/domain/cashier_models.dart';
import '../../payments/application/payment_store.dart';
import '../domain/adaptive_tax_engine.dart';
export '../domain/adaptive_tax_engine.dart';

/// Only the host reads owner configuration. All commercial reads share the
/// caller's lease, including the commit-time re-quote.
abstract final class TaxStore {
  static Future<TaxProfile> profile(DatabaseExecutor db) async {
    final row = (await db.query(
      'tax_profiles',
      orderBy: 'revision DESC',
      limit: 1,
    )).firstOrNull;
    return row == null
        ? TaxProfile()
        : TaxProfile.read(row['revision'] as int, row['definition'] as String);
  }

  static Future<Map<String, TaxAssignment>> assignments(
    DatabaseExecutor db,
    Set<String> keys,
  ) async {
    final out = <String, TaxAssignment>{};
    final ids = keys.toList();
    for (var i = 0; i < ids.length; i += 300) {
      final page = ids.skip(i).take(300).toList();
      for (final r in await db.rawQuery(
        '''SELECT * FROM tax_assignments a WHERE target IN (${List.filled(page.length, '?').join(',')})
      AND revision=(SELECT MAX(revision) FROM tax_assignments b WHERE b.target=a.target)''',
        page,
      )) {
        out[r['target'] as String] = (
          rule: r['rule_id'] as String?,
          inclusive: r['inclusive'] == null ? null : r['inclusive'] == 1,
        );
      }
    }
    return out;
  }

  static Future<TaxQuote> quote(
    DatabaseExecutor db,
    List<CartLine> lines,
    int? admin,
    int at,
    String code,
  ) async {
    final p = await profile(db);
    if (!p.enabled) throw invalidTax;
    final a = await assignments(db, {
      for (final l in lines) ...[
        'product:${l.product.id.value}',
        'group:${l.product.id.value}',
        if (l.product.row['category_id'] != null)
          'category:${l.product.row['category_id']}',
      ],
    });
    final parts = <String, TaxPart>{};
    for (final l in lines) {
      final sku = l.product.id.value;
      final part = AdaptiveTaxEngine.resolve(
        p,
        a,
        sku,
        l.product.row['category_id'] as String?,
        l.total.amountMinor,
        at,
        code,
      );
      if (part.rule.statutory &&
          (part.basis == 0 ||
              (l.adaptiveFacts?['allocations'] as List? ?? const []).any(
                (x) => x['net'] == 0,
              ))) {
        throw invalidTax;
      }
      parts[sku] = part;
    }
    if (admin != null) {
      parts['admin'] = AdaptiveTaxEngine.resolve(
        p,
        a,
        'admin',
        null,
        admin,
        at,
        code,
      );
    }
    return TaxQuote(p.revision, p.detailed, parts);
  }

  static Future<void> post(
    Transaction db,
    String sale,
    TaxQuote quote,
    String component,
    String? item,
    int rounding,
  ) async {
    final p = quote.parts[component]!;
    if (rounding > p.net) throw invalidTax;
    await db.insert('sale_taxes', {
      'sale_transaction_id': sale,
      'component': component,
      'item_id': item,
      'revision': quote.revision,
      'snapshot': jsonEncode(p.facts(quote.detailed)),
      ...p.amounts(),
      'rounding': rounding,
    });
  }

  static Future<List<TaxRow>> corrections(
    DatabaseExecutor db,
    String sale,
    Map<String, int> proceeds,
  ) async {
    final rows = await db.rawQuery(
      '''SELECT t.*,COALESCE((SELECT SUM(r.basis-r.rounding) FROM return_taxes r
      WHERE r.sale_transaction_id=t.sale_transaction_id AND r.component=t.component),0) AS previous
      FROM sale_taxes t WHERE t.sale_transaction_id=?''',
      [sale],
    );
    return [
      for (final r in rows)
        if (proceeds[r['component']] case final int amount)
          {
            ...AdaptiveTaxEngine.correction(r, r['previous'] as int, amount),
            'snapshot': r['snapshot'],
          },
    ];
  }
}

typedef TaxChange = Map<String, TaxAssignment>;
typedef TaxPreview = ({
  int count,
  int affected,
  List<String> examples,
  String proof,
});

/// Scoped to the existing owner session. The preview token includes catalog
/// facts and configuration, so a confirmation cannot apply a different edit.
class TaxSettings {
  TaxSettings(this.owner)
    : generation = owner.database.generation,
      grant = owner.access.generation;
  final PaymentSettings owner;
  final int generation, grant;
  Future<void> _guard(DatabaseExecutor db) async {
    await owner.access.authorize(db);
    if (generation != owner.database.generation ||
        grant != owner.access.generation) {
      throw invalidTax;
    }
  }

  Future<T> read<T>(Future<T> Function(DatabaseExecutor) op) =>
      owner.database.read((db) async {
        await _guard(db);
        final result = await op(db);
        await _guard(db);
        return result;
      });
  Future<TaxPart?> product(String sku) => read((db) async {
    final p = await TaxStore.profile(db);
    if (!p.enabled) return null;
    final r = (await db.query(
      'products',
      where: 'id=?',
      whereArgs: [sku],
      columns: ['selling_price_rupiah', 'category_id', 'currency_code'],
    )).single;
    final cat = r['category_id'] as String?;
    return AdaptiveTaxEngine.resolve(
      p,
      await TaxStore.assignments(db, {
        'product:$sku',
        'group:$sku',
        'category:$cat',
      }),
      sku,
      cat,
      r['selling_price_rupiah'] as int,
      owner.store.clock.milliseconds,
      r['currency_code'] as String,
    );
  });
  Future<TaxProfile> load() => read(TaxStore.profile);
  Future<List<TaxRow>> history({int? before}) => read(
    (db) => db.query(
      'tax_profiles',
      where: before == null ? null : 'revision<?',
      whereArgs: before == null ? null : [before],
      orderBy: 'revision DESC',
      limit: 20,
    ),
  );

  Future<List<TaxRow>> search(
    bool categories,
    String query, {
    String after = '',
  }) => read(
    (db) => db.rawQuery(
      """SELECT id,name FROM ${categories ? 'categories' : 'products'} WHERE is_deleted=0 AND id>? AND instr(lower(name),lower(?))>0 ORDER BY id LIMIT 30""",
      [after, query],
    ),
  );

  Future<TaxPreview> preview(TaxProfile draft, TaxChange edits) =>
      read((db) => _preview(db, draft, edits));
  Future<TaxPreview> _preview(
    DatabaseExecutor db,
    TaxProfile draft,
    TaxChange edits,
  ) async {
    final old = await TaxStore.profile(db);
    if (old.revision != draft.revision) throw invalidTax;
    final code = owner.store.policy(await owner.store.settings(db)).code;
    final at = owner.store.clock.milliseconds;
    draft.validate(at, code);
    for (final e in edits.entries) {
      final pair = e.key.split(':');
      if (pair.length != 2 ||
          !{'product', 'category', 'group'}.contains(pair.first) ||
          (await db.query(
            pair.first == 'category' ? 'categories' : 'products',
            columns: ['id'],
            where: 'id=? AND is_deleted=0',
            whereArgs: [pair.last],
          )).isEmpty) {
        throw invalidTax;
      }
      if (e.value.rule != null) draft.rule(e.value.rule, at, code);
    }
    var after = '', count = 0, affected = 0;
    final examples = <String>[];
    var proof = await owner.store.fingerprint([
      old.revision,
      code,
      draft,
      if (draft.enabled) ...[
        draft.rule(draft.admin, at, code).toJson(),
        draft.rule(draft.fallback, at, code).toJson(),
      ],
      [
        for (final e in edits.entries) [e.key, e.value.rule, e.value.inclusive],
      ],
    ]);
    while (true) {
      final rows = await db.rawQuery(
        """SELECT id,category_id,name,selling_price_rupiah,wholesale_price_minor,
        (SELECT json_group_array(json_array(label,price_minor)) FROM product_units u WHERE u.product_id=p.id AND active=1 AND sale_enabled=1 AND price_minor IS NOT NULL) AS units
        FROM products p WHERE is_deleted=0 AND id>? ORDER BY id LIMIT 150""",
        [after],
      );
      if (rows.isEmpty) break;
      final current = await TaxStore.assignments(db, {
        for (final r in rows) ...[
          'product:${r['id']}',
          'group:${r['id']}',
          'category:${r['category_id']}',
        ],
      });
      final next = {...current, ...edits};
      final page = <Object?>[];
      for (final r in rows) {
        count++;
        final sku = r['id'] as String, cat = r['category_id'] as String?;
        final prices = <String, int>{
          '1': r['selling_price_rupiah'] as int,
          if (r['wholesale_price_minor'] case final int w) '≥': w,
          for (final u in jsonDecode(r['units'] as String) as List)
            u[0] as String: u[1] as int,
        };
        TaxPart? resolve(TaxProfile p, TaxChange a, int v) => p.enabled
            ? AdaptiveTaxEngine.resolve(p, a, sku, cat, v, at, code)
            : null;
        TaxPart? prior(int v) {
          try {
            return resolve(old, current, v);
          } on Object {
            return null;
          }
        }

        final before = prior(prices['1']!),
            part = resolve(draft, next, prices['1']!);
        page.add([r, part?.facts(false)]);
        if (jsonEncode(before?.facts(false)) ==
                jsonEncode(part?.facts(false)) &&
            !edits.keys.any((k) => k.endsWith(':$sku'))) {
          continue;
        }
        affected++;
        if (examples.length < 6) {
          examples.add(
            "${r['name']} · ${part?.rule.label ?? '—'} · $code\n${prices.entries.map((e) => '${e.key}  ${e.value + (prior(e.value)?.added ?? 0)} → ${e.value + (resolve(draft, next, e.value)?.added ?? 0)}').join('  ·  ')}",
          );
        }
      }
      proof = await owner.store.fingerprint([proof, page]);
      after = rows.last['id'] as String;
      if (rows.length < 150) break;
    }
    return (count: count, affected: affected, examples: examples, proof: proof);
  }

  Future<void> confirm(TaxProfile draft, TaxChange edits, String proof) {
    final copy = TaxProfile.read(draft.revision, jsonEncode(draft)),
        changes = Map.of(edits);
    return owner.database.transaction((db) async {
      await _guard(db);
      if ((await _preview(db, copy, changes)).proof != proof) throw invalidTax;
      final revision = copy.revision + 1;
      await db.insert('tax_profiles', {
        'revision': revision,
        'actor': 'owner',
        'created_at': owner.store.clock.milliseconds,
        'definition': jsonEncode(copy),
      });
      final batch = db.batch();
      for (final e in changes.entries) {
        batch.insert('tax_assignments', {
          'target': e.key,
          'revision': revision,
          'rule_id': e.value.rule,
          'inclusive': e.value.inclusive == null
              ? null
              : e.value.inclusive!
              ? 1
              : 0,
        });
      }
      await batch.commit(noResult: true);
      await db.update('store_feature_policy', {
        'tax_enabled': copy.enabled ? 1 : 0,
      }, where: 'id=1');
      await _guard(db);
    });
  }
}
