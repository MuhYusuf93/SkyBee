part of 'inventory_service.dart';

/// Compatibility for inventory, onboarding and fixture callers.
extension CatalogImport on InventoryService {
  static const pageSize = CatalogImportService.pageSize;

  Future<CatalogImportPlan> previewCatalog({
    required CatalogData data,
    required CatalogSheet sheet,
    required CatalogRow header,
    required Map<int, CatalogField> mapping,
    required CatalogImportOptions options,
    required bool delimited,
    int offset = 0,
    CatalogPreviewSession? session,
    bool Function()? stillOpen,
  }) => catalogImport.previewCatalog(
    data: data,
    sheet: sheet,
    header: header,
    mapping: mapping,
    options: options,
    delimited: delimited,
    offset: offset,
    session: session,
    stillOpen: stillOpen,
  );

  Future<CatalogUpdateBackup> backupCatalogUpdate(
    CatalogImportPlan plan,
    BackupService backup, {
    bool Function()? stillOpen,
  }) => catalogImport.backupCatalogUpdate(plan, backup, stillOpen: stillOpen);

  Future<int> postCatalog(
    CatalogImportPlan plan, {
    CatalogUpdateBackup? backup,
    bool Function()? stillOpen,
    void Function(int row)? progress,
    void Function(int count)? committed,
    void Function(CatalogPostingProgress status)? postingStatus,
  }) => catalogImport.postCatalog(
    plan,
    backup: backup,
    stillOpen: stillOpen,
    progress: progress,
    committed: committed,
    postingStatus: postingStatus,
  );
}

/// Transaction-level editor adapter. None of these methods acquires a lease.
final class _CatalogInventoryWrites implements CatalogInventoryWrites {
  const _CatalogInventoryWrites(this._inventory);

  final InventoryService _inventory;

  @override
  Future<void> insertGroup(
    Transaction dbTxn,
    EntityId id,
    String name,
    String? attribute,
  ) => _inventory._insertGroupOn(dbTxn, id, name, attribute);

  @override
  Future<void> insertMaster(
    Transaction dbTxn,
    MasterKind kind,
    String name, {
    required EntityId id,
    String? contact,
    String? email,
    String? website,
  }) async {
    await _inventory._saveMasterOn(
      dbTxn,
      kind,
      name,
      creationId: id,
      contact: contact,
      email: email,
      website: website,
    );
  }

  @override
  Future<Map<String, Object?>> product(DatabaseExecutor db, EntityId id) =>
      _inventory._product(db, id, active: false);

  @override
  Future<Map<String, Object?>> validateProduct(
    DatabaseExecutor db,
    ProductInput input,
    EntityId? previous,
  ) async {
    final columns = await _inventory._input(db, input, exclude: previous);
    if (input.warrantyMonths != null) {
      await _inventory._requireWarrantyOn(db, input.warrantyMonths);
    }
    return columns;
  }

  @override
  Future<void> editProduct(
    Transaction dbTxn,
    EntityId id,
    ProductInput input,
    int revision, {
    CostAmount? referenceCost,
    required bool confirmedFree,
    CalendarDate? referenceExpiry,
  }) async {
    await _inventory._editOn(
      dbTxn,
      id,
      input,
      revision,
      referenceCost: referenceCost,
      confirmedFree: confirmedFree,
      referenceExpiry: referenceExpiry,
      updateReferenceExpiry: referenceExpiry != null,
    );
  }

  @override
  Future<void> createProduct(
    Transaction dbTxn,
    ProductInput input, {
    int? initialQuantity,
    StockPurchase? initialPurchase,
    CostAmount? unitCost,
    CostAmount? referenceCost,
    required bool stockTracking,
    CalendarDate? expiry,
    required bool confirmedFree,
    EntityId? group,
    required ProductGroupChoice choice,
  }) async {
    await _inventory._createOn(
      dbTxn,
      input,
      initialQuantity: initialQuantity,
      initialPurchase: initialPurchase,
      unitCost: unitCost,
      referenceCost: referenceCost,
      stockTracking: stockTracking,
      expiry: expiry,
      confirmedFree: confirmedFree,
      groupValues: await _inventory._groupValues(dbTxn, group, choice),
    );
  }
}
