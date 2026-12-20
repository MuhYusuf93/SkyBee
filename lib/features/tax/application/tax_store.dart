import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../../cashier/domain/cashier_models.dart';
import '../../payments/application/payment_store.dart';
import '../../../core/domain/app_error.dart';
import '../domain/adaptive_tax_engine.dart';
import '../domain/tax_assignment_edit.dart';
import '../domain/tax_schedule.dart';
import 'tax_impact.dart';
export 'tax_impact.dart';
export '../domain/tax_assignment_edit.dart';
export '../domain/tax_schedule.dart';
export '../domain/adaptive_tax_engine.dart';

/// Owner action needed for one checkout component. The item label stays
/// in the cart view and is never passed to the application's logs.
class TaxCheckoutIssue implements Exception {
  const TaxCheckoutIssue(this.label, this.message);
  final String label, message;
}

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
      final TaxPart part;
      try {
        part = AdaptiveTaxEngine.resolve(
          p,
          a,
          sku,
          l.product.row['category_id'] as String?,
          l.total.amountMinor,
          at,
          code,
        );
      } on AppError catch (error) {
        if (error.message != invalidTax.message) rethrow;
        throw TaxCheckoutIssue(l.product.displayName, 'taxUnavailableRule');
      }
      if (part.rule.statutory &&
          (part.basis == 0 ||
              (l.adaptiveFacts?['allocations'] as List? ?? const []).any(
                (x) => x['net'] == 0,
              ))) {
        throw TaxCheckoutIssue(l.product.displayName, 'taxUnsupportedFree');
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
  Future<TaxSchedule> schedule() => read(
    (db) async => TaxSchedule(
      owner.store.clock,
      (await owner.store.settings(db))['time_zone'] as String,
    ),
  );

  /// Read only selected targets and honor earlier edits in the unsaved form.
  Future<Map<String, ({TaxAssignment explicit, TaxSelection effective})>>
  assignmentDetails(
    TaxProfile draft,
    Set<String> targets,
    TaxChange staged,
  ) => read((db) async {
    if ((await TaxStore.profile(db)).revision != draft.revision) {
      throw invalidTax;
    }
    final products = {
      for (final key in targets)
        if (!key.startsWith('category:')) key.split(':').last,
    }.toList();
    final categories = <String, String?>{};
    for (var index = 0; index < products.length; index += 250) {
      final chunk = products.skip(index).take(250).toList();
      for (final row in await db.rawQuery(
        "SELECT id,category_id FROM products WHERE id IN (${List.filled(chunk.length, '?').join(',')})",
        chunk,
      )) {
        categories[row['id'] as String] = row['category_id'] as String?;
      }
    }
    final all = {
      ...await TaxStore.assignments(db, {
        ...targets,
        for (final e in categories.entries) ...[
          'product:${e.key}',
          'group:${e.key}',
          if (e.value != null) 'category:${e.value}',
        ],
      }),
      ...staged,
    };
    return {
      for (final key in targets)
        key: (
          explicit: all[key] ?? inheritedTaxAssignment,
          effective: AdaptiveTaxEngine.selection(
            draft,
            all,
            key.startsWith('category:') ? '' : key.split(':').last,
            key.startsWith('category:')
                ? key.split(':').last
                : categories[key.split(':').last],
            includeProduct: !key.startsWith('group:'),
          ),
        ),
    };
  });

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
    final settings = await owner.store.settings(db);
    final code = owner.store.policy(settings).code;
    final at = owner.store.clock.milliseconds;
    draft.validate(at, code);
    final orderedKeys = edits.keys.toList()..sort();
    for (final key in orderedKeys) {
      final pair = key.split(':');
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
      final rule = edits[key]!.rule;
      if (rule != null && !draft.rules.any((r) => r.id == rule)) {
        throw invalidTax;
      }
    }
    final admin = await PaymentStore.adminOn(db);
    final impact = _TaxImpact(old, draft, at, code);
    var count = 0, affected = 0, after = '';
    var proof = await owner.store.fingerprint([
      old.revision,
      code,
      settings['time_zone'],
      draft,
      [
        for (final r in old.rules)
          if (r.applies(at)) r.toJson(),
      ],
      [
        for (final r in draft.rules)
          if (r.applies(at)) r.toJson(),
      ],
      admin?.revision,
      admin?.encode(),
      [
        for (final key in orderedKeys)
          [key, edits[key]!.rule, edits[key]!.inclusive],
      ],
    ]);
    if (admin != null && admin.enabled && admin.currency.code == code) {
      final sampleBase = admin.minimum > 100000 ? admin.minimum : 100000;
      final charge = admin.charge({'preview': sampleBase});
      if (charge != null) {
        final facts = <Object?>[];
        impact.assess(
          admin.label,
          {'admin': charge.amount},
          const {},
          const {},
          'admin',
          null,
          facts,
        );
        proof = await owner.store.fingerprint([proof, facts]);
      }
    }
    while (true) {
      final rows = await db.rawQuery(
        """SELECT id,category_id,name,selling_price_rupiah,wholesale_price_minor,
        (SELECT json_group_array(json_array(label,price_minor)) FROM
          (SELECT label,price_minor FROM product_units u WHERE u.product_id=p.id
           AND active=1 AND sale_enabled=1 AND price_minor IS NOT NULL ORDER BY id)) AS units
        FROM products p WHERE is_deleted=0 AND id>? ORDER BY id LIMIT 150""",
        [after],
      );
      if (rows.isEmpty) break;
      final stored = await TaxStore.assignments(db, {
        for (final row in rows) ...[
          'product:${row['id']}',
          'group:${row['id']}',
          'category:${row['category_id']}',
        ],
      });
      final staged = {
        ...stored,
        for (final row in rows)
          for (final target in [
            'product:${row["id"]}',
            'group:${row["id"]}',
            'category:${row["category_id"]}',
          ])
            if (edits.containsKey(target)) target: edits[target]!,
      };
      final page = <Object?>[];
      for (final row in rows) {
        count++;
        final sku = row['id'] as String,
            category = row['category_id'] as String?;
        final prices = <String, int>{
          'retail': row['selling_price_rupiah'] as int,
          if (row['wholesale_price_minor'] case final int value)
            'wholesale': value,
          for (final unit in jsonDecode(row['units'] as String) as List)
            'unit:${unit[0]}': unit[1] as int,
        };
        final facts = <Object?>[row];
        if (impact.assess(
          row['name'] as String,
          prices,
          stored,
          staged,
          sku,
          category,
          facts,
        )) {
          affected++;
        }
        page.add(facts);
      }
      proof = await owner.store.fingerprint([proof, page]);
      after = rows.last['id'] as String;
      if (rows.length < 150) break;
    }
    return (
      count: count,
      affected: affected,
      periods: impact.ordered,
      issues: impact.issues,
      currency: code,
      proof: proof,
    );
  }

  Future<void> confirm(TaxProfile draft, TaxChange edits, String proof) {
    final copy = TaxProfile.read(draft.revision, jsonEncode(draft)),
        changes = Map.of(edits);
    return owner.database.transaction((db) async {
      await _guard(db);
      final preview = await _preview(db, copy, changes);
      if (preview.proof != proof || preview.issues.any((i) => i.at == null)) {
        throw invalidTax;
      }
      final prior = await TaxStore.profile(db);
      final assignments = await TaxStore.assignments(db, changes.keys.toSet());
      changes.removeWhere(
        (key, value) => value == (assignments[key] ?? inheritedTaxAssignment),
      );
      if (changes.isEmpty && jsonEncode(prior) == jsonEncode(copy)) return;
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

/// Build the impact report and proof inputs in one catalog walk. Each SKU
/// is evaluated only at the boundaries of its actual old and new rules.
class _TaxImpact {
  _TaxImpact(this.old, this.draft, this.at, this.code) {
    for (final rule in [...old.rules, ...draft.rules]) {
      final times = windows.putIfAbsent(rule.id, () => {});
      if (rule.from > at) times.add(rule.from);
      if (rule.until case final end? when end > at) times.add(end);
    }
  }
  final TaxProfile old, draft;
  final int at;
  final String code;
  final windows = <String, Set<int>>{};
  final periods = <int?, TaxImpactPeriod>{null: TaxImpactPeriod(null)};
  final issues = <({String name, String? rule, int? at})>[];

  List<TaxImpactPeriod> get ordered => [
    periods[null]!,
    for (final day in periods.keys.whereType<int>().toList()..sort())
      periods[day]!,
  ];

  TaxPart? quote(
    TaxProfile profile,
    TaxSelection selection,
    int instant,
    int price,
  ) {
    if (!profile.enabled) return null;
    try {
      return AdaptiveTaxEngine.calculate(
        profile.rule(selection.rule, instant, code),
        price,
        selection.inclusive,
        origin: selection.ruleOrigin,
        modeOrigin: selection.modeOrigin,
      );
    } on AppError catch (error) {
      if (error.message != invalidTax.message) rethrow;
      return null;
    }
  }

  String terms(TaxPart? p) => jsonEncode(
    p == null
        ? null
        : [
            p.rule.id,
            p.rule.label,
            p.rule.kind.name,
            p.rule.bps,
            p.rule.numerator,
            p.rule.denominator,
            p.inclusive,
            p.origin,
            p.modeOrigin,
          ],
  );

  bool assess(
    String name,
    Map<String, int> prices,
    TaxChange stored,
    TaxChange staged,
    String sku,
    String? category,
    List<Object?> facts,
  ) {
    final before = AdaptiveTaxEngine.selection(old, stored, sku, category);
    final after = AdaptiveTaxEngine.selection(draft, staged, sku, category);
    final boundaries = <int>{
      if (old.enabled) ...?windows[before.rule],
      if (draft.enabled) ...?windows[after.rule],
    }.toList()..sort();
    final amount = prices.values.first;
    var affected = false;
    for (final date in <int?>[null, ...boundaries]) {
      final instant = date ?? at;
      final prior = quote(old, before, instant, amount);
      final proposed = quote(draft, after, instant, amount);
      final preceding = date == null
          ? null
          : quote(draft, after, instant - 1, amount);
      final oldPreceding = date == null
          ? null
          : quote(old, before, instant - 1, amount);
      facts.add([date, prior?.facts(false), proposed?.facts(false)]);
      final changedAtDate = terms(prior) != terms(proposed);
      final proposedTransition =
          date != null && terms(preceding) != terms(proposed);
      final oldTransition = date != null && terms(oldPreceding) != terms(prior);
      if (draft.enabled &&
          proposed == null &&
          (date == null || proposedTransition || changedAtDate)) {
        if (issues.length < 8 ||
            date == null && !issues.any((i) => i.at == null)) {
          issues.add((name: name, rule: after.rule, at: date));
        }
      }
      // An unchanged future transition is already part of the approved profile.
      if (!changedAtDate &&
          !(date != null &&
              (proposedTransition || oldTransition) &&
              terms(oldPreceding) != terms(preceding))) {
        continue;
      }
      if (date != null && !proposedTransition && !oldTransition) continue;
      affected = true;
      final period = periods.putIfAbsent(date, () => TaxImpactPeriod(date));
      if (sku != 'admin') period.affected++;
      if (period.examples.length < 6 || sku == 'admin') {
        period.examples.add((
          name: name,
          admin: sku == 'admin',
          prices: [
            for (final e in prices.entries)
              (
                price: e.key,
                amount: e.value,
                before: date == null
                    ? quote(old, before, at, e.value)
                    : quote(draft, after, instant - 1, e.value),
                after: quote(draft, after, instant, e.value),
              ),
          ],
        ));
      }
    }
    return affected;
  }
}
