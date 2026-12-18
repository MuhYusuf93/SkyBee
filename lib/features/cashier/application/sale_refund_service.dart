import 'package:sqflite/sqflite.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../data/database/database_coordinator.dart';
import '../../../core/pagination/page.dart';
import '../../cash_drawer/application/cash_drawer_ledger.dart';
import '../../cash_drawer/domain/cash_pieces.dart';
import '../domain/sale_refund_models.dart';
import '../../management/application/management_service.dart';
import '../../payments/application/payment_store.dart';
import '../../payments/domain/payment_rules.dart';
import 'cashier_store.dart';
import 'refund_facts.dart';

/// Record only an actual refund. A failed cash drawer movement rolls back
/// this confirmation while leaving the original return liability pending.
final class SaleRefundService {
  const SaleRefundService(this.database, this.store, this.access);
  static const feePurpose = 'sale-refund-processing-fee';
  static const originalPageSize = 25;
  final ManagementService access;
  final DatabaseCoordinator database;
  final CashierStore store;

  Future<Page<PendingSaleRefund, SaleRefundCursor>> pending(
    EntityId sale, {
    SaleRefundCursor? after,
  }) => store.read(database, (db) async {
    if (after != null &&
        (after.sale != sale || after.revision != database.revision)) {
      throw const AppError('m4DatasetChanged');
    }
    final rows = await db.rawQuery(
      '''SELECT r.id,r.refund_due_minor,r.created_at,r.reason,
        s.currency_code,s.currency_scale FROM sale_returns r JOIN sale_transactions s ON s.id=r.sale_transaction_id
        WHERE r.sale_transaction_id=? AND r.refund_due_minor>0 AND NOT EXISTS
          (SELECT 1 FROM sale_return_refunds f WHERE f.sale_return_id=r.id)
        ${after == null ? '' : 'AND (r.created_at,r.id COLLATE BINARY)<(?,?)'}
        ORDER BY r.created_at DESC,r.id COLLATE BINARY DESC LIMIT 26''',
      [
        sale.value,
        if (after != null) ...[after.createdAt, after.refund.value],
      ],
    );
    final items = rows.take(25).map((r) {
      final currency = store.policy(r);
      return PendingSaleRefund(
        EntityId(r['id'] as String),
        Money.fromStoredMinor(
          r['refund_due_minor'] as int,
          currency.code,
          currency.scale,
        ),
        r['created_at'] as int,
        r['reason'] as String,
      );
    }).toList();
    final last = items.lastOrNull;
    return Page(
      items: items,
      nextCursor: rows.length <= 25 || last == null
          ? null
          : (
              sale: sale,
              refund: last.id,
              createdAt: last.createdAt,
              revision: database.revision,
            ),
    );
  });

  Future<List<PaymentInstrument>> methods() => database.schemaVersion < 71
      ? Future.value(const [])
      : store.read(
          database,
          (db) => PaymentStore.choicesOn(db, forRepayment: true),
        );

  Future<List<OriginalPayment>> originalMethods(
    EntityId returnId, {
    OriginalPayment? after,
  }) => database.schemaVersion < 70
      ? Future.value(const [])
      : store.read(
          database,
          (db) => _originalOn(
            db,
            returnId,
            modern: database.schemaVersion >= 71,
            after: after,
          ),
        );

  /// An original reference describes provenance. Only a historical
  /// instrument selection consumes the source's refundable capacity.
  static Future<List<OriginalPayment>> _originalOn(
    DatabaseExecutor db,
    EntityId returnId, {
    required bool modern,
    OriginalPayment? after,
    OriginalPayment? selected,
  }) async {
    final matching = modern
        ? """AND (NOT EXISTS(SELECT 1 FROM refund_instruments d WHERE d.refund_id=x.refund_id)
        OR EXISTS(SELECT 1 FROM refund_instruments d WHERE d.refund_id=x.refund_id AND d.historical=1))"""
        : '';
    final rows = await db.rawQuery(
      """
      SELECT e.payment_id,e.ordinal,e.method_id,e.method_name,e.method_kind,e.method_revision,
        p.created_at, m.active,
        MIN(e.amount_minor-COALESCE((SELECT SUM(f.amount_minor)
          FROM payment_refund_sources x JOIN sale_return_refunds f ON f.id=x.refund_id
          WHERE x.payment_id=e.payment_id AND x.ordinal=e.ordinal $matching),0),
          a.amount_rupiah-COALESCE((SELECT SUM(f.amount_minor)
          FROM payment_refund_sources x JOIN sale_return_refunds f ON f.id=x.refund_id
          JOIN sale_returns r ON r.id=f.sale_return_id
          WHERE x.payment_id=e.payment_id AND x.ordinal=e.ordinal $matching
            AND r.sale_transaction_id=a.sale_transaction_id),0)) AS available
      FROM sale_returns target JOIN payment_allocations a ON a.sale_transaction_id=target.sale_transaction_id
      JOIN payments p ON p.id=a.payment_id AND p.kind='receipt'
      JOIN payment_events e ON e.payment_id=p.id
      LEFT JOIN payment_methods m ON m.id=e.method_id
      WHERE target.id=? AND NOT EXISTS(SELECT 1 FROM payments x WHERE x.reverses_payment_id=p.id)
      ${modern ? '' : "AND e.method_kind<>'cash'"}
      ${after == null ? '' : 'AND (p.created_at,p.id COLLATE BINARY,e.ordinal)>(?,?,?)'}
      ${selected == null ? '' : 'AND e.payment_id=? AND e.ordinal=?'}
      ORDER BY p.created_at,p.id COLLATE BINARY,e.ordinal
      ${modern ? 'LIMIT ${originalPageSize + 1}' : ''}
    """,
      [
        returnId.value,
        if (after != null) ...[after.createdAt, after.paymentId, after.ordinal],
        if (selected != null) ...[selected.paymentId, selected.ordinal],
      ],
    );
    return [
      for (final row in rows)
        if (modern || (row['available'] as int) > 0) _original(row),
    ];
  }

  static OriginalPayment _original(Map<String, Object?> row) => (
    paymentId: row['payment_id'] as String,
    ordinal: row['ordinal'] as int,
    methodId: row['method_id'] as String?,
    name: row['method_name'] as String?,
    kind: row['method_kind'] == null
        ? null
        : PaymentKind.values.byName(row['method_kind'] as String),
    methodRevision: row['method_revision'] as int?,
    archived: row['active'] == 0,
    availableMinor: row['available'] as int? ?? 0,
    createdAt: row['created_at'] as int,
  );

  Future<RefundInstrument?> _resolveInstrument(
    DatabaseExecutor db,
    SaleRefundIntent intent,
    OriginalPayment? source,
    int amount,
  ) async {
    if (intent.historical) {
      if (intent.method != SaleRefundMethod.external ||
          intent.instrument != null ||
          source == null ||
          !source.archived ||
          source.availableMinor < amount ||
          source.kind == PaymentKind.cash) {
        throw const AppError('m513Changed');
      }
      return (
        id: source.methodId!,
        kind: source.kind!,
        name: source.name!,
        revision: source.methodRevision,
      );
    }
    if (intent.method == SaleRefundMethod.external &&
        intent.instrument == null) {
      return null;
    }
    final id = intent.instrument?.id ?? intent.method.name;
    if (intent.instrument != null &&
        intent.method != SaleRefundMethod.external) {
      throw const AppError('m513Changed');
    }
    final row = (await db.query(
      'payment_methods',
      where: 'id=? AND active=1',
      whereArgs: [id],
    )).firstOrNull;
    if (row == null) throw const AppError('m513Changed');
    final method = PaymentStore.instrument(row);
    if (intent.instrument != null &&
        (method.kind == PaymentKind.cash ||
            method.revision != intent.instrument!.revision ||
            !method.builtIn && !(await PaymentStore.capabilities(db)).custom)) {
      throw const AppError('m513Changed');
    }
    return (
      id: id,
      kind: method.kind,
      name: method.name,
      revision: method.revision,
    );
  }

  Future<SaleRefundReceipt> settle(
    EntityId returnId,
    SaleRefundIntent intent, {
    required String operationKey,
  }) async {
    if (database.schemaVersion < 42) {
      throw const AppError('m54RefundUnavailable');
    }
    if (operationKey.isEmpty ||
        operationKey.length > 200 ||
        operationKey.trim() != operationKey) {
      throw const AppError('m3AttemptChanged');
    }
    final generation = database.generation;
    final modern = database.schemaVersion >= 71;
    if (!modern && (intent.instrument != null || intent.historical)) {
      throw const AppError('m54RefundUnavailable');
    }
    final hash = await store.fingerprint([
      returnId.value,
      intent.method.name,
      intent.session?.value,
      intent.outgoing?.encode(),
      if (intent.instrument case final instrument?)
        ['actual-instrument-v1', instrument.id, instrument.revision],
      if (intent.historical) 'historical-instrument-v1',
      if (intent.original case final original?) ...[
        'original-event-v1',
        original.paymentId,
        original.ordinal,
      ],
    ]);
    return store.write(database, (dbTxn) async {
      final prior = (await dbTxn.rawQuery(
        '''SELECT f.*,s.currency_code,s.currency_scale
        FROM sale_return_refunds f JOIN sale_returns r ON r.id=f.sale_return_id
        JOIN sale_transactions s ON s.id=r.sale_transaction_id WHERE f.operation_key=?''',
        [operationKey],
      )).firstOrNull;
      if (prior != null) {
        if (prior['payload_hash'] != hash) {
          throw const AppError('m3AttemptChanged');
        }
        return _readReceipt(dbTxn, prior);
      }
      final row = (await dbTxn.rawQuery(
        '''SELECT r.refund_due_minor,s.currency_code,s.currency_scale
        FROM sale_returns r JOIN sale_transactions s ON s.id=r.sale_transaction_id
        WHERE r.id=? AND r.refund_due_minor>0 AND NOT EXISTS
        (SELECT 1 FROM sale_return_refunds f WHERE f.sale_return_id=r.id)''',
        [returnId.value],
      )).firstOrNull;
      if (row == null) throw const AppError('m54RefundUnavailable');
      final amount = row['refund_due_minor'] as int;
      OriginalPayment? source;
      if (intent.original case final original?) {
        if (database.schemaVersion < 70) throw const AppError('m513Changed');
        source = (await _originalOn(
          dbTxn,
          returnId,
          modern: modern,
          selected: original,
        )).firstOrNull;
        if (source == null ||
            !modern &&
                (intent.method != SaleRefundMethod.external ||
                    source.availableMinor < amount)) {
          throw const AppError('m513Changed');
        }
      }
      final instrument = modern
          ? await _resolveInstrument(dbTxn, intent, source, amount)
          : null;
      final currency = store.policy(row);
      final policy = await CashDrawerLedger.operationalPolicyOn(dbTxn, store);
      final id = CashierStore.ids.next();
      EntityId? event;
      if (intent.method == SaleRefundMethod.cash) {
        final outgoing = intent.outgoing;
        if (outgoing != null) {
          Money(
            amount,
            currency.code,
            currency.scale,
          ).compatible(outgoing.total);
          if (outgoing.total.amountMinor != amount) {
            throw const AppError('m53CashCompositionMismatch');
          }
        }
        if (policy.active) {
          if (outgoing == null) {
            throw const AppError('m53CashCompositionRequired');
          }
          event = await CashDrawerLedger.postOn(
            dbTxn,
            store,
            sourceKind: 'refund',
            sourceId: id,
            currency: currency,
            sessionId: intent.session,
            incoming: CashPieces(currency, {}),
            outgoing: outgoing,
          );
          if (event == null) throw const AppError('m53CashSessionChanged');
        } else if (intent.session != null) {
          throw const AppError('m53CashSessionChanged');
        }
      } else if (intent.session != null || intent.outgoing != null) {
        throw const AppError('m3InvalidPayment');
      }
      final createdAt = event == null
          ? store.clock.milliseconds
          : (await dbTxn.query(
                  'cash_drawer_events',
                  columns: ['created_at'],
                  where: 'id=?',
                  whereArgs: [event.value],
                )).single['created_at']
                as int;
      final document = <String, Object?>{
        'id': id.value,
        'sale_return_id': returnId.value,
        'operation_key': operationKey,
        'payload_hash': hash,
        'method': intent.method.name,
        'created_at': createdAt,
        'amount_minor': amount,
        'drawer_mode': policy.mode.name,
        'event_id': event?.value,
      };
      await dbTxn.insert('sale_return_refunds', document);
      if (modern) {
        await dbTxn.insert('refund_instruments', {
          'refund_id': id.value,
          'method_id': instrument?.id,
          'method_kind': instrument?.kind.name,
          'method_name': instrument?.name,
          'method_revision': instrument?.revision,
          'historical': intent.historical ? 1 : 0,
        });
      }
      if (intent.original case final original?) {
        await dbTxn.insert('payment_refund_sources', {
          'refund_id': id.value,
          'payment_id': original.paymentId,
          'ordinal': original.ordinal,
        });
      }
      await store.audit(dbTxn, 'sale_refund_settled', id.value);
      return _receipt(
        document,
        currency,
        instrument: instrument,
        original: source,
      );
    }, expectedGeneration: generation);
  }

  static SaleRefundReceipt _receipt(
    Map<String, Object?> row,
    CurrencyPolicy currency, {
    RefundInstrument? instrument,
    OriginalPayment? original,
  }) => SaleRefundReceipt(
    instrument: instrument,
    original: original,
    id: EntityId(row['id'] as String),
    returnId: EntityId(row['sale_return_id'] as String),
    method: SaleRefundMethod.values.byName(row['method'] as String),
    amount: Money.fromStoredMinor(
      row['amount_minor'] as int,
      currency.code,
      currency.scale,
    ),
    createdAt: row['created_at'] as int,
    drawerEvent: row['event_id'] == null
        ? null
        : EntityId(row['event_id'] as String),
  );

  Future<SaleRefundReceipt> _readReceipt(
    DatabaseExecutor db,
    Map<String, Object?> row,
  ) async {
    Map<String, Object?>? source, actual;
    if (database.schemaVersion >= 70) {
      source = (await db.rawQuery(
        """
        SELECT e.*,p.created_at,m.active FROM payment_refund_sources x
        JOIN payment_events e ON e.payment_id=x.payment_id AND e.ordinal=x.ordinal
        JOIN payments p ON p.id=e.payment_id LEFT JOIN payment_methods m ON m.id=e.method_id
        WHERE x.refund_id=?
      """,
        [row['id']],
      )).firstOrNull;
    }
    if (database.schemaVersion >= 71) {
      actual = (await db.query(
        'refund_instruments',
        where: 'refund_id=?',
        whereArgs: [row['id']],
      )).firstOrNull;
    }
    final original = source == null ? null : _original(source);
    // V70 used the linked snapshot as the payout instrument. Legacy generic
    // external refunds without that declaration stay unknown.
    final instrument = actual ?? source;
    final legacy = PaymentInstrument.builtIns
        .where((method) => method.id == row['method'])
        .firstOrNull;
    return _receipt(
      row,
      store.policy(row),
      original: original,
      instrument: instrument?['method_id'] != null
          ? (
              id: instrument!['method_id'] as String,
              kind: PaymentKind.values.byName(
                instrument['method_kind'] as String,
              ),
              name: instrument['method_name'] as String,
              revision: instrument['method_revision'] as int?,
            )
          : actual == null && legacy != null
          ? (
              id: legacy.id,
              kind: legacy.kind,
              name: legacy.name,
              revision: null,
            )
          : null,
    );
  }

  Future<RefundFeeDetail> feeDetail(EntityId refundId) =>
      database.read((db) async {
        await access.authorize(db);
        final receipt = await _refundOn(db, refundId);
        final observation = await _latestFeeOn(db, refundId);
        await access.authorize(db);
        return _feeDetail(receipt, observation);
      });

  Future<SaleRefundReceipt> _refundOn(DatabaseExecutor db, EntityId id) async {
    final row = (await db.rawQuery(
      """
      SELECT f.*,s.currency_code,s.currency_scale FROM sale_return_refunds f
      JOIN sale_returns r ON r.id=f.sale_return_id JOIN sale_transactions s ON s.id=r.sale_transaction_id
      WHERE f.id=?
    """,
      [id.value],
    )).firstOrNull;
    if (row == null || database.schemaVersion < 71) {
      throw const AppError('m54RefundUnavailable');
    }
    return _readReceipt(db, row);
  }

  Future<Map<String, Object?>?> _latestFeeOn(
    DatabaseExecutor db,
    EntityId refund,
  ) async => (await db.query(
    'refund_fee_observations',
    where: 'refund_id=?',
    whereArgs: [refund.value],
    orderBy: 'revision DESC',
    limit: 1,
  )).firstOrNull;

  RefundFeeDetail _feeDetail(
    SaleRefundReceipt receipt,
    Map<String, Object?>? row,
  ) => RefundFeeDetail(
    receipt,
    row?['revision'] as int? ?? 0,
    row?['amount_minor'] == null
        ? null
        : Money(
            row!['amount_minor'] as int,
            receipt.amount.currencyCode,
            receipt.amount.scale,
          ),
    row?['reason'] as String?,
  );

  /// A fresh owner claim protects each append. Revision and operation key
  /// allow a retry without replacing a later observation.
  Future<RefundFeeDetail> recordFee(
    EntityId refundId,
    Money? amount, {
    required int expectedRevision,
    required int expectedGeneration,
    required String operationKey,
    required String reason,
    required FreshActionProof proof,
  }) async {
    try {
      final note = reason.trim();
      if (note.isEmpty ||
          note.length > 500 ||
          operationKey.isEmpty ||
          operationKey.length > 200 ||
          operationKey.trim() != operationKey) {
        throw const AppError('m513RefundFeeInvalid');
      }
      return await database.transaction((db) async {
        await access.authorize(db);
        access.requireClaim(proof, feePurpose);
        final receipt = await _refundOn(db, refundId);
        if (amount != null &&
            (amount.currencyCode != receipt.amount.currencyCode ||
                amount.scale != receipt.amount.scale ||
                amount.amountMinor > Money.maxAmountMinor)) {
          throw const AppError('m513RefundFeeInvalid');
        }
        final prior = (await db.query(
          'refund_fee_observations',
          where: 'operation_key=?',
          whereArgs: [operationKey],
        )).firstOrNull;
        if (prior != null) {
          if (prior['refund_id'] != refundId.value ||
              prior['revision'] != expectedRevision + 1 ||
              prior['amount_minor'] != amount?.amountMinor ||
              prior['reason'] != note) {
            throw const AppError('m3AttemptChanged');
          }
          return _feeDetail(receipt, prior);
        }
        final latest = await _latestFeeOn(db, refundId);
        if ((latest?['revision'] ?? 0) != expectedRevision) {
          throw const AppError('m513Changed');
        }
        final event = CashierStore.ids.next();
        final document = {
          'refund_id': refundId.value,
          'revision': expectedRevision + 1,
          'amount_minor': amount?.amountMinor,
          'reason': note,
          'audit_id': event.value,
          'operation_key': operationKey,
        };
        await access.audit(
          db,
          RefundFacts.feeAction,
          entityId: refundId.value,
          eventId: event,
        );
        await db.insert('refund_fee_observations', document);
        await access.authorize(db);
        access.requireClaim(proof, feePurpose);
        return _feeDetail(receipt, document);
      }, expectedGeneration: expectedGeneration);
    } finally {
      access.releaseClaim(proof);
    }
  }

  static Future<void> validate(DatabaseExecutor db) async {
    if ((await db.rawQuery('''SELECT 1 FROM sale_return_refunds f
      JOIN sale_returns r ON r.id=f.sale_return_id JOIN sale_transactions s ON s.id=r.sale_transaction_id
      LEFT JOIN cash_drawer_events e ON e.id=f.event_id
      LEFT JOIN cash_drawer_sessions c ON c.id=e.session_id
      WHERE f.amount_minor IS NOT r.refund_due_minor OR f.amount_minor<=0
        OR f.method NOT IN ('cash','qris','transfer','external') OR f.drawer_mode NOT IN ('off','notes','audit')
        OR ((f.method='cash' AND f.drawer_mode<>'off') AND
          (e.id IS NULL OR e.source_kind<>'refund' OR e.source_id IS NOT f.id OR
            e.cash_in_minor<>0 OR e.cash_out_minor<>f.amount_minor OR e.created_at<>f.created_at OR c.policy_mode<>f.drawer_mode OR
            c.currency_code<>s.currency_code OR c.currency_scale<>s.currency_scale))
        OR ((f.method<>'cash' OR f.drawer_mode='off') AND f.event_id IS NOT NULL)
      LIMIT 1''')).isNotEmpty) {
      throw const FormatException('backupSaleRefundInvalid');
    }
  }
}
