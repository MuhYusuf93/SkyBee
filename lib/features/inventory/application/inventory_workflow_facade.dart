part of 'inventory_service.dart';

extension StocktakeDraftOperations on InventoryService {
  Future<StocktakeDraft> stocktake(EntityId id) =>
      stocktakeService.stocktake(id);

  Future<Map<EntityId, String>> reviewStocktake(EntityId id) =>
      stocktakeService.reviewStocktake(id);

  Future<StocktakeDraft> createStocktake() =>
      stocktakeService.createStocktake();

  Future<Page<Map<String, Object?>, StocktakeCursor>> stocktakes({
    String status = 'draft',
    StocktakeCursor? after,
  }) => stocktakeService.stocktakes(status: status, after: after);

  Future<StocktakeDraft> includeStocktakeProduct(
    EntityId id,
    int revision,
    EntityId product, {
    void Function()? requireIntent,
  }) => stocktakeService.includeStocktakeProduct(
    id,
    revision,
    product,
    requireIntent: requireIntent,
  );

  Future<Page<StocktakeObservation, StocktakeObservationCursor>>
  stocktakeObservations(EntityId lineId, {StocktakeObservationCursor? after}) =>
      stocktakeService.stocktakeObservations(lineId, after: after);

  Future<StocktakeDraft> setStocktakeCount(
    EntityId id,
    int revision,
    EntityId observation,
    StockInput? input, {
    CalendarDate? expiry,
    bool clearExpiry = false,
    List<StockInput> components = const [],
  }) => stocktakeService.setStocktakeCount(
    id,
    revision,
    observation,
    input,
    expiry: expiry,
    clearExpiry: clearExpiry,
    components: components,
  );

  Future<StocktakeScanResult> scanStocktake(
    EntityId id,
    int revision,
    String input, {
    EntityId? observationId,
    void Function()? requireIntent,
  }) => stocktakeService.scanStocktake(
    id,
    revision,
    input,
    observationId: observationId,
    requireIntent: requireIntent,
  );

  Future<StocktakeDraft> addStocktakeBatch(
    EntityId id,
    int revision,
    EntityId lineId, {
    CalendarDate? expiry,
  }) =>
      stocktakeService.addStocktakeBatch(id, revision, lineId, expiry: expiry);

  Future<StocktakeDraft> setStocktakeEmptyValue(
    EntityId id,
    int revision,
    EntityId lineId,
    CostAmount? total, {
    bool confirmedFree = false,
  }) => stocktakeService.setStocktakeEmptyValue(
    id,
    revision,
    lineId,
    total,
    confirmedFree: confirmedFree,
  );

  Future<StocktakeDraft> undoStocktake(EntityId id, int revision) =>
      stocktakeService.undoStocktake(id, revision);

  Future<StocktakeDraft> recountStocktakeLine(
    EntityId id,
    int revision,
    EntityId lineId,
  ) => stocktakeService.recountStocktakeLine(id, revision, lineId);

  Future<StocktakeDraft> removeStocktakeLine(
    EntityId id,
    int revision,
    EntityId line,
  ) => stocktakeService.removeStocktakeLine(id, revision, line);

  Future<void> cancelStocktake(EntityId id, int revision) =>
      stocktakeService.cancelStocktake(id, revision);
}

extension StocktakePosting on InventoryService {
  Future<StocktakeDraft> confirmStocktake(
    EntityId id,
    int revision, {
    required String reason,
    Map<String, List<StocktakeCausePortion>> causes = const {},
  }) => stocktakeService.confirmStocktake(
    id,
    revision,
    reason: reason,
    causes: causes,
  );
}

extension ReceiptDocuments on InventoryService {
  Future<ReceiptDraft> receiptDraft(EntityId id) =>
      receiptDraftService.receiptDraft(id);

  Future<Page<Map<String, Object?>, ReceiptDraftCursor>> receiptDrafts({
    ReceiptDraftCursor? after,
    String status = 'draft',
  }) => receiptDraftService.receiptDrafts(after: after, status: status);

  Future<ReceiptDraft> createReceiptDraft({EntityId? supplierId}) =>
      receiptDraftService.createReceiptDraft(supplierId: supplierId);

  Future<ReceiptDraft> createSupplierReceiptDraft(EntityId supplierId) =>
      receiptDraftService.createSupplierReceiptDraft(supplierId);

  Future<ReceiptDraft> _editableReceiptOn(
    DatabaseExecutor db,
    EntityId id,
    int revision, {
    bool checkCurrency = true,
  }) => receiptDraftService.editableReceiptOn(
    db,
    id,
    revision,
    checkCurrency: checkCurrency,
  );

  Future<void> _bumpReceiptOn(
    DatabaseExecutor db,
    ReceiptDraft doc, [
    Map<String, Object?> values = const {},
  ]) => receiptDraftService.bumpReceiptOn(db, doc, values);

  Future<ReceiptDraft> setReceiptDraftSupplier(
    EntityId id,
    int revision,
    EntityId? supplier,
  ) => receiptDraftService.setReceiptDraftSupplier(id, revision, supplier);

  Future<ReceiptDraft> addReceiptDraftProduct(
    EntityId id,
    int revision,
    EntityId product, {
    int quantity = 1,
    bool separateLine = false,
    EntityId? targetLine,
    void Function()? requireIntent,
  }) => receiptDraftService.addReceiptDraftProduct(
    id,
    revision,
    product,
    quantity: quantity,
    separateLine: separateLine,
    targetLine: targetLine,
    requireIntent: requireIntent,
  );

  Future<ReceiptDraft> scanReceiptDraft(
    EntityId id,
    int revision,
    String input, {
    EntityId? targetLine,
    bool separateLine = false,
    void Function()? requireIntent,
  }) => receiptDraftService.scanReceiptDraft(
    id,
    revision,
    input,
    targetLine: targetLine,
    separateLine: separateLine,
    requireIntent: requireIntent,
  );

  Future<ReceiptDraft> updateReceiptDraftLine(
    EntityId id,
    int revision,
    EntityId lineId, {
    required StockInput input,
    CostAmount? cost,
    bool confirmedFree = false,
    CalendarDate? expiry,
  }) => receiptDraftService.updateReceiptDraftLine(
    id,
    revision,
    lineId,
    input: input,
    cost: cost,
    confirmedFree: confirmedFree,
    expiry: expiry,
  );

  Future<ReceiptDraft> adjustReceiptDraftLineQuantity(
    EntityId id,
    int revision,
    EntityId lineId, {
    required bool undoDecrease,
    required void Function() requireIntent,
  }) => receiptDraftService.adjustReceiptDraftLineQuantity(
    id,
    revision,
    lineId,
    undoDecrease: undoDecrease,
    requireIntent: requireIntent,
  );

  Future<ReceiptDraft> removeReceiptDraftLine(
    EntityId id,
    int revision,
    EntityId line,
  ) => receiptDraftService.removeReceiptDraftLine(id, revision, line);

  Future<ReceiptDraft> reviewReceiptDraft(EntityId id, int revision) =>
      receiptDraftService.reviewReceiptDraft(id, revision);

  Future<void> cancelReceiptDraft(EntityId id, int revision) =>
      receiptDraftService.cancelReceiptDraft(id, revision);

  Future<EntityId> confirmReceiptDraft(
    EntityId id,
    int revision, {
    SupplierInvoiceInput? billing,
    SupplierPaymentInput? initialPayment,
    List<ReceiptFundingInput> funding = const [],
    FreshActionProof? fundingProof,
  }) => receiptDraftService.confirmReceiptDraft(
    id,
    revision,
    billing: billing,
    initialPayment: initialPayment,
    funding: funding,
    fundingProof: fundingProof,
  );

  Future<EntityId> postLanReceiptOn(
    Transaction db,
    List<ReceiptLineInput> lines,
    CurrencyPolicy currency,
    String timeZone,
  ) => receiptDraftService.postLanReceiptOn(db, lines, currency, timeZone);

  Future<Page<InventoryProduct, CatalogCursor>> lanCatalogOn(
    DatabaseExecutor db,
    CatalogFilter filter,
    CatalogCursor? after,
    String day, {
    String? adaptiveQuery,
    bool suggestions = false,
    int? typoLimit,
  }) async {
    await validateSelectionOn(db, filter.selection, database.schemaVersion);
    final limit = suggestions ? 10 : 25;
    final query = catalogQuery(
      filter,
      after,
      limit,
      adaptiveQuery: adaptiveQuery,
      suggestions: suggestions,
      structuredSize: database.schemaVersion >= 56,
      groupMetadata: database.schemaVersion >= 58,
      groupAliases: database.schemaVersion >= 60,
      typoLimit: typoLimit,
    );
    final rows = await db.rawQuery(query.sql, query.arguments);
    final selected = rows.take(limit).toList();
    if (selected.isEmpty) return Page(items: [], nextCursor: null);
    final ids = selected.map((row) => row['id']).toList();
    final full = await db.rawQuery(
      'SELECT * FROM products WHERE id IN(${List.filled(ids.length, '?').join(',')})',
      ids,
    );
    final byId = {for (final row in full) row['id']: row};
    final items = await warehouseProductsOn(
      db,
      [for (final id in ids) byId[id]!],
      day,
      reserveStock: true,
      groupChoices: suggestions && database.schemaVersion >= 60,
    );
    return Page(
      items: items,
      nextCursor: suggestions || rows.length <= limit
          ? null
          : CatalogCursor(
              normalizedName: selected.last['normalized_name'] as String,
              id: EntityId(selected.last['id'] as String),
              filter: filter,
            ),
    );
  }

  Future<void> _reverseReceiptDocumentOn(
    Transaction db,
    EntityId receipt,
    String key,
    String hash,
    String reason,
  ) => receiptDraftService.reverseReceiptDocumentOn(
    db,
    receipt,
    key,
    hash,
    reason,
  );
}

extension SupplierReturns on InventoryService {
  Future<Page<Map<String, Object?>, SupplierReturnReceiptCursor>>
  supplierReturnReceipts(
    EntityId supplier, {
    SupplierReturnReceiptCursor? after,
  }) => supplierReturnService.supplierReturnReceipts(supplier, after: after);

  Future<SupplierReturnDraft> supplierReturnDraft(EntityId id) =>
      supplierReturnService.supplierReturnDraft(id);

  Future<SupplierReturnDraft> createSupplierReturnDraft(EntityId receipt) =>
      supplierReturnService.createSupplierReturnDraft(receipt);

  Future<Page<Map<String, Object?>, SupplierReturnSourceCursor>>
  supplierReturnSources(
    EntityId receipt, {
    SupplierReturnSourceCursor? after,
  }) => supplierReturnService.supplierReturnSources(receipt, after: after);

  Future<SupplierReturnDraft> addSupplierReturnLine(
    EntityId id,
    int revision,
    EntityId item, {
    int quantity = 1,
  }) => supplierReturnService.addSupplierReturnLine(
    id,
    revision,
    item,
    quantity: quantity,
  );

  Future<SupplierReturnDraft> setSupplierReturnQuantity(
    EntityId id,
    int revision,
    EntityId line,
    int quantity,
  ) => supplierReturnService.setSupplierReturnQuantity(
    id,
    revision,
    line,
    quantity,
  );

  Future<SupplierReturnDraft> removeSupplierReturnLine(
    EntityId id,
    int revision,
    EntityId line,
  ) => supplierReturnService.removeSupplierReturnLine(id, revision, line);

  Future<SupplierReturnDraft> saveSupplierReturnReason(
    EntityId id,
    int revision,
    String reason,
  ) => supplierReturnService.saveSupplierReturnReason(id, revision, reason);

  Future<SupplierReturnDraft> reviewSupplierReturnDraft(
    EntityId id,
    int revision,
  ) => supplierReturnService.reviewSupplierReturnDraft(id, revision);

  Future<SupplierReturnDraft> cancelSupplierReturnDraft(
    EntityId id,
    int revision, {
    String? reason,
  }) => supplierReturnService.cancelSupplierReturnDraft(
    id,
    revision,
    reason: reason,
  );

  Future<SupplierReturnDocument> supplierReturnDocument(EntityId id) =>
      supplierReturnService.supplierReturnDocument(id);

  Future<Page<Map<String, Object?>, SupplierReturnCursor>> supplierReturns(
    EntityId supplier, {
    bool drafts = false,
    SupplierReturnCursor? after,
  }) => supplierReturnService.supplierReturns(
    supplier,
    drafts: drafts,
    after: after,
  );
}

extension SupplierReturnPosting on InventoryService {
  Future<SupplierReturnDocument> confirmSupplierReturn(
    EntityId id,
    int revision, {
    required String reason,
    required String operationKey,
  }) => supplierReturnService.confirmSupplierReturn(
    id,
    revision,
    reason: reason,
    operationKey: operationKey,
  );

  Future<SupplierReturnDocument> reverseSupplierReturn(
    EntityId id, {
    required String reason,
    required String operationKey,
  }) => supplierReturnService.reverseSupplierReturn(
    id,
    reason: reason,
    operationKey: operationKey,
  );
}

/// Adapts the current inventory posting implementation to explicit transaction ports.

final class _InventoryWorkflowPosting
    implements
        StocktakePostingPort,
        ReceiptDraftPostingPort,
        SupplierReturnPostingPort {
  const _InventoryWorkflowPosting(this._inventory);

  final InventoryService _inventory;

  @override
  Future<void> receiptReferenceOn(
    DatabaseExecutor db,
    EntityId product,
    Map<String, Object?> before,
    CostAmount? cost, {
    EntityId? item,
  }) => _inventory._receiptReferenceOn(db, product, before, cost, item: item);

  @override
  bool complete(Map<String, Object?> row) => _inventory._complete(row);

  @override
  List<ReceiptFundingInput> confirmedFunding(
    List<ReceiptFundingInput> inputs,
    FreshActionProof? proof,
  ) => _inventory._confirmedFunding(inputs, proof);

  @override
  Future<void> costCurrency(DatabaseExecutor db, CostAmount amount) =>
      _inventory._costCurrency(db, amount);

  @override
  Future<Map<String, Object?>> currency(DatabaseExecutor db) =>
      _inventory._currency(db);

  @override
  Future<String> hash(List<Object?> payload) => _inventory._hash(payload);

  @override
  Future<void> history(
    DatabaseExecutor db,
    EntityId product,
    EntityId operation,
    int quantity,
    int value,
    String kind,
    String reason, {
    EntityId? batch,
    EntityId? receipt,
    EntityId? reverses,
    bool complete = true,
    int? recordedAt,
  }) => _inventory._history(
    db,
    product,
    operation,
    quantity,
    value,
    kind,
    reason,
    batch: batch,
    receipt: receipt,
    reverses: reverses,
    complete: complete,
    recordedAt: recordedAt,
  );

  @override
  Future<void> operation(
    DatabaseExecutor db,
    EntityId operation,
    EntityId product,
    String key,
    String hash,
    String kind,
    Map<String, Object?> before, {
    EntityId? receiptId,
    EntityId? reverses,
    EntityId? receiptItem,
    int? recordedAt,
  }) => _inventory._operation(
    db,
    operation,
    product,
    key,
    hash,
    kind,
    before,
    receiptId: receiptId,
    reverses: reverses,
    receiptItem: receiptItem,
    recordedAt: recordedAt,
  );

  @override
  Future<Map<String, Object?>> product(
    DatabaseExecutor db,
    EntityId id, {
    bool active = true,
  }) => _inventory._product(db, id, active: active);

  @override
  Future<void> purchaseCost(
    DatabaseExecutor db,
    CostAmount? amount, {
    bool confirmedFree = false,
  }) => _inventory._purchaseCost(db, amount, confirmedFree: confirmedFree);

  @override
  Future<ProductUnit> purchaseUnitOn(
    DatabaseExecutor db,
    EntityId product,
    EntityId id,
  ) => _inventory._purchaseUnitOn(db, product, id);

  @override
  Future<EntityId> receive(
    DatabaseExecutor dbTxn,
    EntityId id,
    int quantity,
    CostAmount? unitCost, {
    bool confirmedFree = false,
    required String operationKey,
    EntityId? supplierId,
    CalendarDate? expiry,
    bool initial = false,
    bool existingTrackingExpiry = false,
    StockPurchase? purchase,
    StockInput? unknownInput,
    int? expectedRevision,
    int? expectedStockRevision,
    ReceiptDocumentContext? document,
    ManagementRole? auditRole,
    List<Object?>? fundingFingerprint,
  }) => _inventory._receive(
    dbTxn,
    id,
    quantity,
    unitCost,
    confirmedFree: confirmedFree,
    operationKey: operationKey,
    supplierId: supplierId,
    expiry: expiry,
    initial: initial,
    existingTrackingExpiry: existingTrackingExpiry,
    purchase: purchase,
    unknownInput: unknownInput,
    expectedRevision: expectedRevision,
    expectedStockRevision: expectedStockRevision,
    document: document,
    auditRole: auditRole,
    fundingFingerprint: fundingFingerprint,
  );

  @override
  Future<void> recordReceiptFundingOn(
    Transaction db,
    EntityId receipt,
    ReceiptFundingInput input,
  ) => _inventory._recordReceiptFundingOn(db, receipt, input);

  @override
  Future<void> relation(DatabaseExecutor db, String table, EntityId? id) =>
      _inventory._relation(db, table, id);

  @override
  int removal(Map<String, Object?> row, int count) =>
      _inventory._removal(row, count);

  @override
  Future<void> requirePurchaseUnitOn(
    DatabaseExecutor db,
    EntityId product,
    StockInput input,
  ) => _inventory._requirePurchaseUnitOn(db, product, input);

  @override
  Future<void> stock(
    DatabaseExecutor db,
    EntityId id,
    Map<String, Object?> old,
    int quantity,
    int value, {
    bool? complete,
    int? recordedAt,
  }) => _inventory._stock(
    db,
    id,
    old,
    quantity,
    value,
    complete: complete,
    recordedAt: recordedAt,
  );
}
