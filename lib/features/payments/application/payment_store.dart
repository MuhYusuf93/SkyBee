import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/domain/value_types.dart';
import '../../../data/database/database_coordinator.dart';
import '../../cashier/application/cashier_store.dart';
import '../../cashier/domain/cashier_models.dart';
import '../../management/application/management_service.dart';
import '../domain/payment_rules.dart';

abstract final class PaymentStore {
  static PaymentInstrument instrument(Map<String, Object?> row) =>
      PaymentInstrument(
        id: row['id'] as String,
        kind: PaymentKind.values.byName(row['kind'] as String),
        name: row['name'] as String,
        revision: row['revision'] as int,
        active: row['active'] == 1,
        order: row['display_order'] as int,
        icon: row['icon'] as String,
        destination: row['destination'] as String? ?? '',
        notes: row['notes'] as String? ?? '',
        rule: ProcessingRule.decode(row['fee_rule'] as String?),
      );

  static const _capabilitySql = '''SELECT
    COALESCE(c.custom_enabled, f.profile_origin IS NOT 'simple') AS custom_enabled,
    COALESCE(c.fees_enabled, f.profile_origin IS NOT 'simple') AS fees_enabled,
    COALESCE(c.revision,0) AS revision,f.checkout_flags
    FROM store_feature_policy f LEFT JOIN payment_capabilities c ON c.id=f.id
    WHERE f.id=1''';

  static Future<({bool custom, bool fees, int revision, bool qris})>
  capabilities(DatabaseExecutor db) async {
    final row = (await db.rawQuery(_capabilitySql)).single;
    return (
      custom: row['custom_enabled'] == 1,
      fees: row['fees_enabled'] == 1,
      revision: row['revision'] as int,
      qris: (row['checkout_flags'] as int) & 1 != 0,
    );
  }

  static Future<List<PaymentInstrument>> choicesOn(
    DatabaseExecutor db, {
    bool forRepayment = false,
  }) async {
    final policy = await capabilities(db);
    return (await db.query(
      'payment_methods',
      columns: [
        'id',
        'kind',
        'name',
        'revision',
        'display_order',
        'active',
        'icon',
      ],
      where:
          "active=1 AND kind<>'cash' AND (? OR id IN ('transfer','qris')) AND (? OR kind<>'qris')",
      whereArgs: [policy.custom ? 1 : 0, policy.qris || forRepayment ? 1 : 0],
      orderBy: 'display_order,id COLLATE BINARY',
    )).map(instrument).toList(growable: false);
  }

  /// Only an unchanged legacy QRIS draft may use hidden QRIS. Custom
  /// instruments require the current revision and active capability.
  static Future<List<PaymentEvent>> resolveOn(
    DatabaseExecutor db,
    List<({String id, int? revision, Money amount})> parts, {
    bool retainedLegacyQris = false,
    bool forRepayment = false,
  }) async {
    if (parts.isEmpty) return const [];
    if (parts.length > 8) throw invalidPaymentRule;
    final policy = await capabilities(db);
    final ids = parts.map((part) => part.id).toSet().toList();
    final rows = await db.query(
      'payment_methods',
      where: "id IN (${List.filled(ids.length, '?').join(',')})",
      whereArgs: ids,
    );
    final methods = {for (final row in rows) row['id']: instrument(row)};
    return [
      for (final part in parts)
        _resolve(
          methods[part.id],
          part.revision,
          part.amount,
          custom: policy.custom,
          fees: policy.fees,
          qris:
              policy.qris ||
              forRepayment ||
              retainedLegacyQris && part.id == 'qris',
        ),
    ];
  }

  static PaymentEvent _resolve(
    PaymentInstrument? method,
    int? revision,
    Money amount, {
    required bool custom,
    required bool fees,
    required bool qris,
  }) {
    if (method == null ||
        !method.active ||
        method.kind == PaymentKind.cash ||
        (method.revision != revision &&
            !(method.builtIn && revision == null && method.revision == 0)) ||
        (!method.builtIn && !custom) ||
        (method.kind == PaymentKind.qris && !qris) ||
        amount.amountMinor <= 0) {
      throw paymentChanged;
    }
    return PaymentEvent(
      method,
      amount,
      fees ? method.rule?.estimate(amount) : null,
    );
  }

  static Future<void> recordOn(
    Transaction db,
    EntityId payment,
    List<PaymentEvent> events,
  ) async {
    final batch = db.batch();
    for (final (index, event) in events.indexed) {
      final method = event.instrument;
      batch.insert('payment_events', {
        'payment_id': payment.value,
        'ordinal': index,
        'method_id': method.id,
        'method_kind': method.kind.name,
        'method_name': method.name,
        'method_revision': method.revision,
        'amount_minor': event.amount.amountMinor,
        'fee_minor': event.fee,
        'fee_status': event.fee == null
            ? 'unknown'
            : method.kind == PaymentKind.cash ||
                  method.rule?.explicitlyFree == true
            ? 'knownZero'
            : 'estimated',
        'fee_rule': method.kind != PaymentKind.cash && event.fee != null
            ? method.rule!.encode()
            : null,
      });
    }
    if (events.isNotEmpty) await batch.apply(noResult: true);
  }

  static Future<AdminRule?> adminOn(DatabaseExecutor db) async {
    final row = (await db.query(
      'administration_rules',
      orderBy: 'revision DESC',
      limit: 1,
    )).firstOrNull;
    return adminFrom(row?['revision'], row?['definition']);
  }

  static AdminRule? adminFrom(Object? revision, Object? definition) =>
      revision == null
      ? null
      : AdminRule.decode(revision as int, definition as String);

  static AdminCharge? quote(
    AdminRule? rule,
    CurrencyPolicy currency,
    List<CartLine> lines,
    Map<String, int> redemption,
  ) {
    if (rule == null || !rule.enabled || rule.currency.code != currency.code) {
      return null;
    }
    return rule.charge({
      for (final line in lines)
        if (rule.scope == AdminScope.all ||
            rule.products.contains(line.product.id.value) ||
            rule.categories.contains(line.product.row['category_id']))
          if (line.total.amountMinor +
                  (redemption[line.product.id.value] ?? 0) >
              0)
            line.product.id.value:
                line.total.amountMinor +
                (redemption[line.product.id.value] ?? 0),
    });
  }
}

/// Owner mutations and before/after audit facts share the protected DB lease.
final class PaymentSettings {
  const PaymentSettings(this.database, this.store, this.access);
  final DatabaseCoordinator database;
  final CashierStore store;
  final ManagementService access;

  Future<
    ({
      List<PaymentInstrument> methods,
      bool custom,
      bool fees,
      int revision,
      CurrencyPolicy currency,
    })
  >
  readMethods() => database.read((db) async {
    await access.authorize(db);
    final flags = await PaymentStore.capabilities(db);
    final methods = (await db.query(
      'payment_methods',
      orderBy: 'display_order,id COLLATE BINARY',
    )).map(PaymentStore.instrument).toList();
    await access.authorize(db);
    return (
      methods: methods,
      custom: flags.custom,
      fees: flags.fees,
      revision: flags.revision,
      currency: store.policy(await store.settings(db)),
    );
  });

  Future<({AdminRule? rule, CurrencyPolicy currency})> readAdmin() =>
      database.read((db) async {
        await access.authorize(db);
        final result = (
          rule: await PaymentStore.adminOn(db),
          currency: store.policy(await store.settings(db)),
        );
        await access.authorize(db);
        return result;
      });

  Future<String> productLabel(String id) => database.read((db) async {
    await access.authorize(db);
    final row = (await db.query(
      'products',
      columns: ['name'],
      where: 'id=?',
      whereArgs: [id],
    )).firstOrNull;
    await access.authorize(db);
    return row?['name'] as String? ?? id;
  });

  Future<({Map<String, String> products, Map<String, String> categories})>
  scopeLabels(AdminRule? rule) => database.read((db) async {
    await access.authorize(db);
    Future<Map<String, String>> labels(String table, Set<String> ids) async {
      if (ids.isEmpty) return {};
      final rows = await db.query(
        table,
        columns: ['id', 'name'],
        where: "id IN (${List.filled(ids.length, '?').join(',')})",
        whereArgs: ids.toList(),
      );
      return {
        for (final row in rows) row['id'] as String: row['name'] as String,
      };
    }

    final result = (
      products: await labels('products', rule?.products ?? const {}),
      categories: await labels('categories', rule?.categories ?? const {}),
    );
    await access.authorize(db);
    return result;
  });

  Future<void> saveCapabilities({
    bool? custom,
    bool? fees,
    required int revision,
  }) {
    final generation = database.generation;
    final grant = access.generation;
    return database.transaction((db) async {
      await access.authorize(db);
      final prior = await PaymentStore.capabilities(db);
      if (prior.revision != revision ||
          generation != database.generation ||
          grant != access.generation) {
        throw paymentChanged;
      }
      final before = (await db.query('payment_capabilities')).firstOrNull;
      final after = {
        'id': 1,
        'custom_enabled': custom == null
            ? (before?['custom_enabled'])
            : (custom ? 1 : 0),
        'fees_enabled': fees == null
            ? (before?['fees_enabled'])
            : (fees ? 1 : 0),
        'revision': revision + 1,
      };
      await db.insert(
        'payment_capabilities',
        after,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _audit(db, 'capabilities', revision + 1, before, after, grant);
    });
  }

  Future<void> saveMethod(PaymentInstrument draft, {required int generation}) {
    final grant = access.generation;
    return database.transaction((db) async {
      await access.authorize(db);
      if (generation != database.generation || grant != access.generation) {
        throw paymentChanged;
      }
      final id = draft.id.isEmpty ? CashierStore.ids.next().value : draft.id;
      final before = (await db.query(
        'payment_methods',
        where: 'id=?',
        whereArgs: [id],
      )).firstOrNull;
      if ((before?['revision'] ?? 0) != draft.revision ||
          before == null && draft.id.isNotEmpty) {
        throw paymentChanged;
      }
      final prior = before == null ? null : PaymentStore.instrument(before);
      final flags = await PaymentStore.capabilities(db);
      validatePaymentLabel(draft.name);
      final normalized = normalizeName(draft.name);
      final reserved = {
        'tunai',
        'cash',
        'cash only',
        'qris',
        'transfer',
        'bank transfer',
        'campuran',
        'split payment',
        'kasbon',
        'kasbon semua',
        'all on credit',
        'hutang semua',
        'piutang',
        'credit sale',
      };
      if (draft.kind == PaymentKind.cash ||
          (!draft.builtIn &&
              (!flags.custom ||
                  reserved.contains(normalized) ||
                  RegExp(
                    r'\b(tunai|cash|kasbon|piutang|hutang)\b',
                  ).hasMatch(normalized) ||
                  draft.kind != PaymentKind.qris &&
                      RegExp(r'\bqris\b').hasMatch(normalized))) ||
          (draft.builtIn && (draft.name != prior!.name || !draft.active)) ||
          (prior != null && prior.kind != draft.kind) ||
          draft.order < 0 ||
          draft.order > 9999 ||
          !PaymentInstrument.icons.contains(draft.icon) ||
          draft.destination.length > 100 ||
          draft.notes.length > 300 ||
          (!flags.fees && prior?.rule?.encode() != draft.rule?.encode()) ||
          (draft.rule?.template != null &&
              (draft.kind != PaymentKind.qris ||
                  store.policy(await store.settings(db)).code != 'IDR'))) {
        throw invalidPaymentRule;
      }
      if ((await db.query(
        'payment_methods',
        columns: ['id'],
        where: 'normalized_name=? AND id<>?',
        whereArgs: [normalized, id],
        limit: 1,
      )).isNotEmpty) {
        throw invalidPaymentRule;
      }
      final after = {
        'id': id,
        'kind': draft.kind.name,
        'name': draft.name,
        'normalized_name': normalized,
        'active': draft.active ? 1 : 0,
        'display_order': draft.order,
        'icon': draft.icon,
        'destination': draft.destination,
        'notes': draft.notes,
        'revision': draft.revision + 1,
        'fee_rule': draft.rule?.encode(),
      };
      if (before == null) {
        await db.insert('payment_methods', after);
      } else {
        await db.update(
          'payment_methods',
          after,
          where: 'id=?',
          whereArgs: [id],
        );
      }
      await _audit(db, 'method:$id', draft.revision + 1, before, after, grant);
    });
  }

  Future<void> saveAdmin(AdminRule draft, {required int generation}) {
    final grant = access.generation;
    return database.transaction((db) async {
      await access.authorize(db);
      final prior = await PaymentStore.adminOn(db);
      if (generation != database.generation ||
          grant != access.generation ||
          draft.revision != (prior?.revision ?? 0) ||
          draft.currency.code != store.policy(await store.settings(db)).code) {
        throw paymentChanged;
      }
      for (final (table, ids) in [
        ('products', draft.products),
        ('categories', draft.categories),
      ]) {
        if (ids.isEmpty || !draft.enabled || draft.scope == AdminScope.all) {
          continue;
        }
        final count = Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM $table WHERE id IN (${List.filled(ids.length, '?').join(',')})",
            ids.toList(),
          ),
        );
        if (count != ids.length) throw invalidPaymentRule;
      }
      final revision = draft.revision + 1;
      await db.insert('administration_rules', {
        'revision': revision,
        'definition': draft.encode(),
      });
      await _audit(
        db,
        'administration',
        revision,
        prior?.encode(),
        draft.encode(),
        grant,
      );
    });
  }

  Future<void> _audit(
    Transaction db,
    String subject,
    int revision,
    Object? before,
    Object after,
    int grant,
  ) async {
    final event = CashierStore.ids.next();
    await db.insert('payment_settings_history', {
      'id': event.value,
      'subject': subject,
      'revision': revision,
      'before_json': before == null ? null : jsonEncode(before),
      'after_json': jsonEncode(after),
      'created_at': store.clock.milliseconds,
    });
    await access.audit(
      db,
      'payment_settings_changed',
      entityId: subject,
      eventId: event,
    );
    await access.authorize(db);
    if (grant != access.generation) throw paymentChanged;
  }
}
