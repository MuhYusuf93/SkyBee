part of 'inventory_service.dart';

const _invalidReceiptFunding = AppError('receiptFundingInvalid');

enum ReceiptFundingKind { paid, priorExpense, capital }

/// A receipt can carry multiple independently evidenced allocations over time.
/// Missing allocations remain visible as unresolved coverage.
final class ReceiptFundingInput {
  const ReceiptFundingInput({
    required this.operation,
    required this.kind,
    required this.amount,
    required this.reference,
    this.account,
    this.expense,
    this.session,
    this.pieces,
    this.reverses,
  });

  final String operation, reference;
  final ReceiptFundingKind kind;
  final Money amount;
  final String? account, expense, session, reverses;
  final CashPieces? pieces;

  List<Object?> get fingerprint => [
    operation,
    kind.name,
    amount.amountMinor,
    amount.currencyCode,
    amount.scale,
    reference.trim(),
    account,
    expense,
    session,
    pieces?.encode(),
    reverses,
  ];
}

extension ReceiptFundingPosting on InventoryService {
  List<ReceiptFundingInput> _confirmedFunding(
    List<ReceiptFundingInput> inputs,
    FreshActionProof? proof,
  ) {
    final allocations = List<ReceiptFundingInput>.unmodifiable(inputs);
    if (allocations.isEmpty != (proof == null) ||
        allocations.any((entry) => entry.reverses != null) ||
        allocations.map((entry) => entry.operation).toSet().length !=
            allocations.length) {
      throw _invalidReceiptFunding;
    }
    return allocations;
  }

  Future<List<Map<String, Object?>>> receiptFundingHistory(
    EntityId receipt, {
    int? after,
  }) => _read((db) async {
    if (database.schemaVersion < businessIntegrityVersion) return [];
    return db.rawQuery(
      '''SELECT f.*,a.name AS account_name,
      EXISTS(SELECT 1 FROM finance_receipt_funding_current c WHERE c.id=f.id) AS active
      FROM finance_receipt_funding f LEFT JOIN finance_accounts a ON a.id=f.account_id
      WHERE f.receipt_id=? ${after == null ? '' : 'AND f.sequence<CAST(? AS INTEGER)'}
      ORDER BY f.sequence DESC LIMIT 30''',
      [receipt.value, ?after],
    );
  }, capability: ManagementCapability.owner);

  Future<List<Map<String, Object?>>> receiptPriorExpenses({
    String? after,
  }) => _read((db) async {
    if (database.schemaVersion < businessIntegrityVersion) return [];
    return db.rawQuery(
      '''WITH eligible AS (SELECT t.id,t.note,t.effective_at,t.sequence,t.amount-
        coalesce((SELECT sum(f.amount) FROM finance_receipt_funding_current f WHERE f.expense_id=t.id),0) AS amount
      FROM finance_manual_transactions t JOIN finance_manual_postings p ON p.id=t.id
      WHERE t.kind='expense' AND t.reverses IS NULL AND NOT EXISTS(
        SELECT 1 FROM finance_manual_transactions r WHERE r.reverses=t.id)
        ${after == null ? '' : 'AND t.sequence<(SELECT sequence FROM finance_manual_transactions WHERE id=?)'}
      ) SELECT * FROM eligible WHERE amount>0 ORDER BY sequence DESC LIMIT 25''',
      [?after],
    );
  }, capability: ManagementCapability.owner);

  Future<void> recordReceiptFunding(
    EntityId receipt,
    ReceiptFundingInput input,
    FreshActionProof proof,
  ) async {
    try {
      await _write(
        (db) => _recordReceiptFundingOn(db, receipt, input),
        inventoryChanged: false,
        capability: ManagementCapability.owner,
        requireIntent: () => access.requireClaim(proof, financePurpose),
      );
    } finally {
      access.releaseClaim(proof);
    }
  }

  Future<void> _recordReceiptFundingOn(
    Transaction db,
    EntityId receipt,
    ReceiptFundingInput input,
  ) async {
    final amount = input.amount.amountMinor;
    if (database.schemaVersion < businessIntegrityVersion ||
        input.operation.length != 36 ||
        input.reference.trim().isEmpty ||
        input.reference.trim().length > 160 ||
        amount <= 0 ||
        amount > 9007199254740991 ||
        (input.account != null) != (input.kind == ReceiptFundingKind.paid) ||
        (input.expense != null) !=
            (input.kind == ReceiptFundingKind.priorExpense)) {
      throw _invalidReceiptFunding;
    }
    final request = jsonEncode([receipt.value, ...input.fingerprint]);
    final prior = (await db.query(
      'finance_receipt_funding',
      columns: ['request'],
      where: 'id=?',
      whereArgs: [input.operation],
    )).singleOrNull;
    if (prior != null) {
      if (prior['request'] != request) throw _invalidReceiptFunding;
      return;
    }
    await _money(db, input.amount);
    final clock = access.clock, now = clock.milliseconds;
    final settings = (await db.query(
      'store_settings',
      columns: ['time_zone'],
      where: 'id=1',
    )).single;
    final zone = settings['time_zone'] as String;
    final source = (await db.rawQuery(
      '''
      SELECT r.created_at, o.cutoff_at,
        EXISTS(SELECT 1 FROM supplier_invoices i WHERE i.receipt_id=r.id AND i.status='posted') AS invoiced,
        EXISTS(SELECT 1 FROM inventory_operations x JOIN inventory_operations p ON p.id=x.reverses_operation_id
          WHERE p.stock_receipt_id=r.id) AS reversed
      FROM stock_receipts r CROSS JOIN finance_opening o WHERE r.id=? AND o.id=1
      ''',
      [receipt.value],
    )).singleOrNull;
    if (source == null ||
        source['invoiced'] == 1 ||
        source['reversed'] == 1 ||
        (source['created_at'] as int) < (source['cutoff_at'] as int) ||
        now < (source['created_at'] as int)) {
      throw _invalidReceiptFunding;
    }
    if (input.reverses case final reversal?) {
      final original = (await db.query(
        'finance_receipt_funding_current',
        where: 'id=? AND receipt_id=?',
        whereArgs: [reversal, receipt.value],
      )).singleOrNull;
      if (original == null ||
          original['kind'] != input.kind.name ||
          original['amount'] != amount ||
          original['account_id'] != input.account ||
          original['expense_id'] != input.expense ||
          (original['recorded_at'] as int) > now) {
        throw _invalidReceiptFunding;
      }
    } else {
      await _requireReceiptAllocation(db, receipt, amount);
      if (input.expense case final expense?) {
        final row = (await db.rawQuery(
          '''SELECT t.amount,t.effective_at,t.currency_code,t.currency_scale
          FROM finance_manual_transactions t JOIN finance_manual_postings p ON p.id=t.id
          WHERE t.id=? AND t.kind='expense' AND t.reverses IS NULL AND NOT EXISTS(
            SELECT 1 FROM finance_manual_transactions r WHERE r.reverses=t.id)
          ''',
          [expense],
        )).singleOrNull;
        final used = (await db.rawQuery(
          '''SELECT ${exactSqlSum('used', 'amount')}
          FROM finance_receipt_funding_current WHERE expense_id=?''',
          [expense],
        )).single;
        if (row == null ||
            row['currency_code'] != input.amount.currencyCode ||
            row['currency_scale'] != input.amount.scale ||
            (row['effective_at'] as int) > (source['created_at'] as int) ||
            readExactSqlSum(used, 'used') + BigInt.from(amount) >
                BigInt.from(row['amount'] as int)) {
          throw _invalidReceiptFunding;
        }
      }
    }
    String? drawerEvent;
    if (input.account case final account?) {
      final fund = (await db.query(
        'finance_accounts',
        columns: ['kind', 'archived'],
        where: 'id=? AND currency_code=? AND currency_scale=?',
        whereArgs: [account, input.amount.currencyCode, input.amount.scale],
      )).singleOrNull;
      if (fund == null ||
          !const {
            'drawer',
            'reserve',
            'bank',
            'wallet',
          }.contains(fund['kind']) ||
          (input.reverses == null && fund['archived'] == 1)) {
        throw _invalidReceiptFunding;
      }
      final store = CashierStore(clock);
      final drawer =
          fund['kind'] == 'drawer' &&
          (await CashDrawerLedger.operationalPolicyOn(db, store)).active;
      if (drawer) {
        final pieces = input.pieces, session = input.session;
        if (await financeMappedDrawerOn(db) != account ||
            pieces == null ||
            session == null ||
            pieces.total.amountMinor != amount) {
          throw const AppError('financeManualDrawer');
        }
        final currency = CurrencyPolicy.forCode(input.amount.currencyCode);
        final empty = CashPieces(currency, {});
        drawerEvent = (await CashDrawerLedger.postOn(
          db,
          store,
          sourceKind: input.reverses == null ? 'journal_out' : 'journal_in',
          sourceId: EntityId(input.operation),
          currency: currency,
          sessionId: EntityId(session),
          incoming: input.reverses == null ? empty : pieces,
          outgoing: input.reverses == null ? pieces : empty,
          reason: input.reference.trim(),
          operationKey: 'finance-receipt/${input.operation}',
        ))?.value;
        if (drawerEvent == null) throw _invalidReceiptFunding;
      }
    }
    if (drawerEvent == null &&
        (input.session != null || input.pieces != null)) {
      throw _invalidReceiptFunding;
    }
    await db.insert('finance_receipt_funding', {
      'id': input.operation,
      'receipt_id': receipt.value,
      'kind': input.kind.name,
      'amount': amount,
      'account_id': input.account,
      'expense_id': input.expense,
      'drawer_event': drawerEvent,
      'reverses': input.reverses,
      'time_zone': zone,
      'currency_code': input.amount.currencyCode,
      'currency_scale': input.amount.scale,
      'recorded_at': now,
      'reference': input.reference.trim(),
      'request': request,
    });
    await access.audit(db, 'finance_receipt_funded', entityId: input.operation);
  }

  Future<void> _requireReceiptAllocation(
    DatabaseExecutor db,
    EntityId receipt,
    int amount,
  ) async {
    final received = (await db.rawQuery(
      '''
      SELECT ${exactSqlSum('value', 'h.value_delta_micros')},coalesce(MAX(h.cost_complete=0),1) AS unknown
      FROM finance_entries e JOIN stock_history h ON h.id=e.source_id
      JOIN inventory_operations o ON o.id=h.inventory_operation_id AND o.kind='receipt'
      WHERE e.kind='stock' AND h.stock_receipt_id=? AND h.quantity_delta>0
      ''',
      [receipt.value],
    )).single;
    final used = (await db.rawQuery(
      '''SELECT ${exactSqlSum('used', 'amount')}
      FROM finance_receipt_funding_current WHERE receipt_id=?''',
      [receipt.value],
    )).single;
    final allocated =
        (readExactSqlSum(used, 'used') + BigInt.from(amount)) *
        BigInt.from(CostAmount.scale);
    if (received['unknown'] == 1 ||
        allocated > readExactSqlSum(received, 'value')) {
      throw _invalidReceiptFunding;
    }
  }
}
