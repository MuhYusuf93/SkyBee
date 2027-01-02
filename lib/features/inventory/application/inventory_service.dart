import '../../../data/database/schema.dart';
import '../../product_photos/application/product_photo_service.dart';
import 'dart:convert';
import '../../../data/repositories/product_code_resolver.dart';
import '../../../data/repositories/product_group_labels.dart';
import '../../../core/security/recovery_mnemonic.dart';
import '../../../core/domain/sale_receipt_code.dart';
import '../../../core/domain/product_label_code.dart';
import '../../suppliers/application/supplier_service.dart';
import '../../suppliers/domain/supplier_invoice.dart';
import '../../../core/domain/contact_validation.dart';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart' show listEquals, setEquals;
import 'package:sqflite/sqflite.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/pagination/page.dart';
import '../../../data/database/database_coordinator.dart';
import '../../../data/repositories/keyset_queries.dart';
import '../../../data/repositories/product_selection_queries.dart';
import '../../catalog/domain/product_repository.dart';
import '../../cashier/application/product_popularity_store.dart';
import '../../management/application/management_service.dart';
import '../domain/inventory_models.dart';
import '../domain/expiry_handling.dart';
import '../../settings/domain/expiry_preferences.dart';
import '../domain/product_group.dart';
import '../domain/stock_rules.dart';
import '../domain/stock_valuation.dart';
import 'stock_tracking_service.dart';
import 'inventory_transactions.dart';
import 'warehouse_query.dart';
import 'purchase_cost_hints.dart';
import '../domain/purchase_cost_hint.dart';
import '../domain/warehouse_filter.dart';
import '../domain/stock_input.dart';
import '../domain/product_entry_rules.dart';
import '../../../core/domain/warranty_term.dart';
import '../domain/change_record.dart';
import '../domain/purchase_history.dart';
import '../../settings/application/settings_service.dart';
import '../../settings/domain/store_feature_policy.dart';
import '../domain/receipt_draft.dart';
import '../domain/receipt_line_input.dart';
import '../domain/receipt_photo.dart';
import '../domain/stocktake_draft.dart';
import '../../../data/database/business_integrity_schema.dart';
import '../../../data/database/business_refinement_schema.dart';
import '../../../data/database/exact_sql_sum.dart';
import '../../finance/application/finance_service.dart'
    show financePurpose, financeMappedDrawerOn;
import '../../cash_drawer/application/cash_drawer_ledger.dart';
import '../../cash_drawer/domain/cash_pieces.dart';
import '../../cashier/application/cashier_store.dart';
import '../../suppliers/domain/supplier_return.dart';
import '../../suppliers/domain/supplier_return_preparation.dart';

import '../../settings/domain/store_profile.dart';
import '../../settings/domain/store_ui_preferences.dart';
import '../../catalog_transfer/application/catalog_import_service.dart';
import '../../catalog_transfer/application/catalog_document.dart';
import '../../catalog_transfer/application/catalog_mapping.dart';
import '../../backup/application/backup_service.dart';

import 'stocktake_service.dart';
import 'receipt_draft_service.dart';
import 'supplier_return_service.dart';
import '../domain/receipt_funding_input.dart';

export '../domain/receipt_funding_input.dart'
    show ReceiptFundingInput, ReceiptFundingKind;
export '../../catalog_transfer/application/catalog_import_service.dart'
    show
        CatalogDisposition,
        CatalogImportOptions,
        CatalogImportPlan,
        CatalogPostingPhase,
        CatalogPostingProgress,
        CatalogPreviewSession,
        CatalogPreviewRow,
        CatalogUpdateBackup;

part 'inventory_workflow_facade.dart';
part 'product_group_service.dart';
part 'product_unit_configuration.dart';
part 'receipt_photo_service.dart';
part 'purchase_history_service.dart';
part 'stock_cause_review.dart';
part 'stock_cause_evidence.dart';
part 'receipt_funding.dart';
part 'supplier_return_preparation_service.dart';
part 'inventory_catalog_facade.dart';
part 'expiry_handling_service.dart';

/// Protected master/stock use cases. Every write runs in one dbTxn and checks
/// access at execution AND before commit. Screen state has no SQL/valuation.
final class InventoryService {
  InventoryService(this.database, this.access, {this.catalogCommitRows});
  final DatabaseCoordinator database;
  final ManagementService access;

  /// Optional fixture override for exercising native commit sizes on the host.
  final int? catalogCommitRows;
  late final _transactions = InventoryTransactions(database, access);
  late final _workflowPosting = _InventoryWorkflowPosting(this);
  late final stocktakeService = StocktakeService(
    _transactions,
    _workflowPosting,
  );
  late final receiptDraftService = ReceiptDraftService(
    _transactions,
    _workflowPosting,
  );
  late final supplierReturnService = SupplierReturnService(
    _transactions,
    _workflowPosting,
  );
  late final catalogImport = CatalogImportService(
    _transactions,
    _CatalogInventoryWrites(this),
    catalogCommitRows: catalogCommitRows,
  );
  Future<Map<String, Object?>> _currency(DatabaseExecutor db) async {
    final row = (await db.query(
      'store_settings',
      columns: ['currency_code', 'currency_scale'],
    )).single;
    return {
      'currency_code': row['currency_code'],
      'currency_scale': row['currency_scale'],
    };
  }

  Future<void> _money(DatabaseExecutor db, Money amount) async {
    final metadata = await _currency(db);
    if (amount.currencyCode != metadata['currency_code'] ||
        amount.scale != metadata['currency_scale']) {
      throw const AppError('currencyMismatch');
    }
  }

  Future<void> _costCurrency(DatabaseExecutor db, CostAmount amount) async {
    final metadata = await _currency(db);
    if (amount.currencyCode != metadata['currency_code'] ||
        amount.currencyScale != metadata['currency_scale']) {
      throw const AppError('currencyMismatch');
    }
  }

  /// Unknown is admitted only by the explicit feature policy. Free inputs need
  /// confirmation under the new policy; historical receipt facts are untouched.
  Future<void> _purchaseCost(
    DatabaseExecutor db,
    CostAmount? amount, {
    bool confirmedFree = false,
  }) async {
    final policy = await SettingsService.policyOn(db);
    if (amount == null) {
      if (database.schemaVersion < 17 || policy.cost) {
        throw const AppError('purchasePriceIsRequiredForInitialStock');
      }
    } else {
      await _costCurrency(db, amount);
      if (database.schemaVersion >= 17) {
        PurchaseCostInput.known(amount, confirmedFree: confirmedFree);
      }
    }
  }

  bool _complete(Map<String, Object?> row) => row['cost_complete'] != 0;

  /// Numeric projection is for exact legacy ledger/reversal only. No average
  /// exists for an incomplete pool; partial removal carries no guessed value.
  int _removal(Map<String, Object?> row, int count) => _complete(row)
      ? removalCost(
          quantity: row['stock_quantity'] as int,
          valueMicros: row['inventory_value_micros'] as int,
          remove: count,
        )
      : count == row['stock_quantity']
      ? row['inventory_value_micros'] as int
      : 0;

  static const _ids = IdGenerator();
  Future<T> _write<T>(
    Future<T> Function(Transaction dbTxn) operation, {
    bool inventoryChanged = true,
    ManagementCapability capability = ManagementCapability.inventory,
    void Function()? requireIntent,
  }) => _transactions.write(
    operation,
    inventoryChanged: inventoryChanged,
    capability: capability,
    requireIntent: requireIntent,
  );

  /// Durable input does not invalidate underlying catalogue pages after every
  /// scan. Actual finalization still emits the single inventory-change event.
  Future<T> _draftWrite<T>(
    Future<T> Function(Transaction dbTxn) operation, {
    void Function()? requireIntent,
  }) =>
      _write(operation, inventoryChanged: false, requireIntent: requireIntent);
  String? _optional(String? value) =>
      value == null || value.trim().isEmpty ? null : value.trim();

  Future<T> _read<T>(
    Future<T> Function(Database db) operation, {
    ManagementCapability capability = ManagementCapability.inventory,
  }) => _transactions.read(operation, capability: capability);

  Future<Map<String, Object?>> _product(
    DatabaseExecutor db,
    EntityId id, {
    bool active = true,
  }) async {
    final rows = await db.query(
      'products',
      where: 'id=?',
      whereArgs: [id.value],
    );
    if (rows.isEmpty) throw const AppError('productNotFound');
    if (active && rows.single['is_deleted'] == 1) {
      throw const AppError('productIsArchivedRestoreItFirst');
    }
    return rows.single;
  }

  Future<void> _relation(
    DatabaseExecutor db,
    String table,
    EntityId? id,
  ) async {
    if (id == null) return;
    final rows = await db.query(
      table,
      columns: ['id'],
      where: 'id=? AND is_deleted=0',
      whereArgs: [id.value],
    );
    if (rows.isEmpty) {
      throw const AppError('categoryOrSupplierUnavailableSelectAgain');
    }
  }

  /// Reconcile only changed master associations within the product CAS. An
  /// existing archived link can remain, while newly chosen suppliers must be
  /// active. Receipt headers keep their original supplier IDs.
  Future<bool> _syncProductSuppliers(
    Transaction db,
    EntityId product,
    ProductInput input, {
    String? previousPrimary,
  }) async {
    final links = input.supplierIds;
    if (database.schemaVersion < 46) {
      if (links != null) {
        throw const AppError('categoryOrSupplierUnavailableSelectAgain');
      }
      return false;
    }
    final primary = input.masterSupplierId?.value;
    if (links == null && primary == previousPrimary) return false;
    final existing = {
      for (final row in await db.query(
        'product_suppliers',
        columns: ['supplier_id'],
        where: 'product_id=?',
        whereArgs: [product.value],
      ))
        row['supplier_id'] as String,
    };
    final desired = links == null
        ? {...existing.where((id) => id != previousPrimary), ?primary}
        : links.map((id) => id.value).toSet();
    if (primary != null && !desired.contains(primary)) {
      throw const AppError('categoryOrSupplierUnavailableSelectAgain');
    }
    for (final added in desired.difference(existing)) {
      await _relation(db, 'suppliers', EntityId(added));
      await db.insert('product_suppliers', {
        'product_id': product.value,
        'supplier_id': added,
      });
    }
    for (final removed in existing.difference(desired)) {
      await db.delete(
        'product_suppliers',
        where: 'product_id=? AND supplier_id=?',
        whereArgs: [product.value, removed],
      );
    }
    return !setEquals(existing, desired);
  }

  Future<Map<String, Object?>> _input(
    DatabaseExecutor db,
    ProductInput input, {
    EntityId? exclude,
  }) async {
    if (input.name.trim().isEmpty) {
      throw const AppError('productNameIsRequired');
    }
    Quantity(input.minStock);
    await _money(db, input.sellingPrice);
    if (input.wholesalePrice != null &&
        input.wholesalePrice!.amountMinor >= input.sellingPrice.amountMinor) {
      throw const AppError('m52WholesaleAboveRetail');
    }
    if (input.wholesalePrice != null) {
      await _money(db, input.wholesalePrice!);
      if (input.wholesalePrice!.amountMinor <= 0) {
        throw const AppError('m31WholesalePositive');
      }
    }
    final packLabel = _optional(input.packLabel);
    if ((packLabel == null) != (input.packSize == null)) {
      throw const AppError('m31PackRequired');
    }
    if (input.packSize != null) Quantity.positive(input.packSize!);
    await _relation(db, 'categories', input.categoryId);
    if (database.schemaVersion >= 14) {
      if (database.schemaVersion >= 38 &&
          input.shelfId == null &&
          input.attributes?.shelf?.trim().isNotEmpty == true) {
        throw const AppError('m54ShelfNotRegistered');
      }
      await _relation(db, 'shelves', input.shelfId);
    }
    if (database.schemaVersion >= 26) {
      final previous = exclude == null ? null : await _product(db, exclude);
      // Archiving a supplier preserves existing products. Changing the master
      // still requires an active supplier; an unchanged archived link survives.
      if (previous == null ||
          previous['master_supplier_id'] != input.masterSupplierId?.value) {
        await _relation(db, 'suppliers', input.masterSupplierId);
      }
    } else if (input.masterSupplierId != null) {
      throw const AppError('categoryOrSupplierUnavailableSelectAgain');
    }
    final sku =
        _optional(input.sku) ?? 'BRG-${_ids.next().value.toUpperCase()}';
    final barcode = _optional(input.barcode);
    if (RecoveryMnemonic.isRecoveryQr(sku) ||
        RecoveryMnemonic.isRecoveryQr(barcode ?? '')) {
      throw const AppError('m54RecoveryOnly');
    }
    if (SaleReceiptCode.isSaleQr(sku) ||
        SaleReceiptCode.isSaleQr(barcode ?? '')) {
      throw const AppError('m54SaleReceiptOnly');
    }
    final conflicts = await db.query(
      'products',
      columns: ['id', 'is_deleted'],
      where:
          '(sku=? ${barcode == null ? '' : 'OR barcode=?'}) ${exclude == null ? '' : 'AND id<>?'}',
      whereArgs: [sku, ?barcode, if (exclude != null) exclude.value],
      limit: 1,
    );
    if (conflicts.isNotEmpty) {
      throw AppError(
        conflicts.single['is_deleted'] == 1
            ? 'codeOrBarcodeBelongsToAnArchived'
            : 'codeOrBarcodeIsAlreadyUsedBy',
      );
    }
    if (database.schemaVersion >= 68) {
      await _requireUnusedUnitCode(db, sku);
      if (barcode != null && barcode != sku) {
        await _requireUnusedUnitCode(db, barcode);
      }
    }
    return {
      'name': input.name.trim(),
      'normalized_name': normalizeName(input.name),
      'compact_name': normalizeName(input.name).replaceAll(' ', ''),
      'sku': sku,
      'barcode': barcode,
      'category_id': input.categoryId?.value,
      if (database.schemaVersion >= 26)
        'master_supplier_id': input.masterSupplierId?.value,
      'selling_price_rupiah': input.sellingPrice.amountMinor,
      'wholesale_price_minor': input.wholesalePrice?.amountMinor,
      'pack_label': packLabel,
      'pack_size': input.packSize,
      if (database.schemaVersion >= 68 && input.baseUnit != null)
        'base_unit_label': ProductUnit.validateLabel(input.baseUnit!),
      if (database.schemaVersion >= 9)
        ...(input.attributes ?? ProductAttributes()).toRow(
          extended: database.schemaVersion >= 25,
        ),
      if (database.schemaVersion >= 14) 'shelf_id': input.shelfId?.value,
      // A master rename can happen while this draft is open. Resolve its stable
      // ID inside the write transaction instead of restoring a stale UI label.
      if (database.schemaVersion >= 14 && input.shelfId != null)
        'shelf_location': (await db.query(
          'shelves',
          columns: ['name'],
          where: 'id=?',
          whereArgs: [input.shelfId!.value],
          limit: 1,
        )).single['name'],
      ...await _currency(db),
      'min_stock': input.minStock,
      'low_stock_enabled': input.lowStockEnabled ? 1 : 0,
      'expiry_enabled': input.expiryEnabled ? 1 : 0,
    };
  }

  Future<void> _requireWarrantyOn(DatabaseExecutor db, int? months) async {
    WarrantyTerm.validate(months);
    if (!(await SettingsService.policyOn(db)).warranty) {
      throw const AppError('m54WarrantyDisabled');
    }
  }

  Future<void> _aliases(
    DatabaseExecutor db,
    EntityId id,
    List<String> aliases,
  ) async {
    await db.delete(
      'product_aliases',
      where: 'product_id=?',
      whereArgs: [id.value],
    );
    for (final alias
        in aliases
            .map(normalizeName)
            .where((name) => name.isNotEmpty)
            .toSet()) {
      await db.insert('product_aliases', {
        'product_id': id.value,
        'normalized_alias': alias,
      });
    }
  }

  /// Stock initial is the same atomic receipt path; no SKU/barcode/supplier required.
  Future<EntityId> create(
    ProductInput input, {
    int? initialQuantity,
    StockPurchase? initialPurchase,
    StockInput? initialInput,
    List<StockAcquisitionPart> initialParts = const [],
    bool confirmedFree = false,
    CostAmount? unitCost,
    CalendarDate? expiry,
    bool stockTracking = true,
    CostAmount? referenceCost,
    bool suppressLowPriceWarning = false,
    PhotoCommit? commitPhoto,
  }) => _write((dbTxn) async {
    final id = await _createOn(
      dbTxn,
      input,
      initialQuantity: initialQuantity,
      initialPurchase: initialPurchase,
      initialInput: initialInput,
      initialParts: initialParts,
      confirmedFree: confirmedFree,
      unitCost: unitCost,
      expiry: expiry,
      stockTracking: stockTracking,
      referenceCost: referenceCost,
      suppressLowPriceWarning: suppressLowPriceWarning,
    );
    await commitPhoto?.call(dbTxn, id);
    return id;
  });

  Future<EntityId> _createOn(
    Transaction dbTxn,
    ProductInput input, {
    int? initialQuantity,
    StockPurchase? initialPurchase,
    StockInput? initialInput,
    List<StockAcquisitionPart> initialParts = const [],
    bool confirmedFree = false,
    CostAmount? unitCost,
    CalendarDate? expiry,
    bool stockTracking = true,
    CostAmount? referenceCost,
    bool suppressLowPriceWarning = false,
    Map<String, Object?> groupValues = const {},
  }) async {
    if (initialInput != null &&
        (initialQuantity != null ||
            initialPurchase != null ||
            unitCost != null)) {
      throw const AppError('m31ConflictingInput');
    }
    if (input.warrantyMonths != null) {
      await _requireWarrantyOn(dbTxn, input.warrantyMonths);
    }
    var startingQuantity = initialInput?.quantityBase ?? initialQuantity ?? 0;
    // Stock and form rules come from the same row in this write transaction.
    final policyRow = database.schemaVersion < 15
        ? null
        : (await dbTxn.query('store_feature_policy', where: 'id=1')).single;
    final policy = policyRow == null
        ? const StoreFeaturePolicy()
        : StoreFeaturePolicy.fromRow(policyRow);
    final expiryHidden =
        database.schemaVersion >= Schema.expiryHandlingVersion &&
        !policy.expiry;
    final hasDates =
        expiry != null || initialParts.any((part) => part.expiry != null);
    if (hasDates && expiryHidden) throw const AppError('m574TrackingDisabled');
    if (hasDates &&
        !input.expiryEnabled &&
        database.schemaVersion >= Schema.expiryHandlingVersion) {
      throw const AppError('enableExpiryTrackingBeforeRecordingDates');
    }
    final flags = policyRow?['store_ui_flags'] as int?;
    final form = flags == null
        ? const StoreUiPreferences()
        : StoreUiPreferences.fromFlags(flags);
    final mixed = initialParts.isNotEmpty;
    if (mixed) {
      if (database.schemaVersion < 68 ||
          !policy.packaging ||
          !stockTracking ||
          initialParts.length > 32 ||
          initialInput != null ||
          initialPurchase != null ||
          initialQuantity != null ||
          unitCost != null ||
          referenceCost != null) {
        throw const AppError('m31ConflictingInput');
      }
      startingQuantity = StockInput.totalBase(
        initialParts.map((part) => part.input),
      );
      for (final part in initialParts) {
        Quantity.positive(part.input.quantityBase);
        if (form.requirePurchaseCost && part.cost == null) {
          throw const AppError('purchasePriceIsRequiredForInitialStock');
        }
      }
    }
    if (policy.enforced &&
        ((policy.stockMode == StockMode.all && !stockTracking) ||
            (policy.stockMode == StockMode.off && stockTracking))) {
      throw const AppError('m53StockModeConflict');
    }
    if ((policy.enforced || form.requireInitialStock) &&
        stockTracking &&
        initialQuantity == null &&
        initialPurchase == null &&
        initialInput == null &&
        !mixed) {
      throw const AppError('m53InitialQuantityRequired');
    }
    if (form.requirePurchaseCost &&
        (stockTracking
            ? (!mixed && initialPurchase == null && unitCost == null)
            : referenceCost == null)) {
      throw AppError(
        stockTracking
            ? 'purchasePriceIsRequiredForInitialStock'
            : 'm52ReferenceCostRequired',
      );
    }
    if (database.schemaVersion >= 14 && expiry != null) {
      await _validateNewDateOn(dbTxn, expiry);
    }
    if (initialPurchase != null) {
      if (startingQuantity != 0 || unitCost != null) {
        throw const AppError('m31ConflictingInput');
      }
      startingQuantity = initialPurchase.input.quantityBase;
      unitCost = initialPurchase.unitCost;
      await _costCurrency(dbTxn, initialPurchase.costPerInput);
    }
    Quantity(startingQuantity);
    if (startingQuantity > 999999) {
      throw const AppError('m52InitialQuantityLimit');
    }
    if (!stockTracking) {
      if (database.schemaVersion < 14 ||
          startingQuantity != 0 ||
          initialPurchase != null) {
        throw const AppError('m52ReferenceCostRequired');
      }
      await _purchaseCost(dbTxn, referenceCost, confirmedFree: confirmedFree);
    }
    // With no physical stock, keep one explicitly priced input as a hint.
    // A zero-count StockPurchase has no carrying value but retains its basis.
    final purchaseReference = stockTracking && startingQuantity == 0
        ? initialPurchase?.costPerInput ?? unitCost
        : null;
    final effectiveCost = stockTracking ? unitCost : referenceCost;
    final priceErrors = masterPriceErrors(
      retail: input.sellingPrice,
      costMicros:
          purchaseReference?.micros ??
          initialPurchase?.totalMicros ??
          effectiveCost?.micros,
      costQuantity: purchaseReference != null
          ? initialPurchase?.input.packSize ?? 1
          : initialPurchase?.input.quantityBase ?? 1,
    );
    if (priceErrors.isNotEmpty) throw AppError(priceErrors.first);
    if (!mixed && stockTracking && (startingQuantity > 0 || unitCost != null)) {
      // A positive pack price may round to zero per base unit at micro precision;
      // zero consent concerns the actual input price, not that rounded display.
      await _purchaseCost(
        dbTxn,
        initialPurchase?.costPerInput ?? unitCost,
        confirmedFree: confirmedFree,
      );
    }
    final id = _ids.next();
    final now = access.clock.milliseconds;
    await dbTxn.insert('products', {
      'id': id.value,
      ...await _input(dbTxn, input),
      ...groupValues,
      if (expiryHidden) 'expiry_enabled': 0,
      if (input.warrantyMonths != null) 'warranty_months': input.warrantyMonths,
      if (database.schemaVersion >= 14) ...{
        'stock_tracking_enabled': stockTracking ? 1 : 0,
        'stock_quantity': stockTracking ? 0 : 999,
        'reference_cost_micros': referenceCost?.micros,
        if (database.schemaVersion >= 17)
          'cost_complete': stockTracking || referenceCost != null ? 1 : 0,
        'reference_expiry_date': stockTracking ? null : expiry?.iso,
      },
      'created_at': now,
      if (database.schemaVersion >= Schema.warehouseManagedVersion)
        'last_warehouse_managed_at': now,
      'updated_at': now,
    });
    await _syncProductSuppliers(dbTxn, id, input);
    await _aliases(dbTxn, id, input.aliases);
    if (purchaseReference != null && database.schemaVersion >= 65) {
      await dbTxn.insert('product_purchase_references', {
        'product_id': id.value,
        'cost_micros': purchaseReference.micros,
        'pack_size': initialPurchase?.input.packSize,
        'pack_label': initialPurchase?.input.packLabel,
      });
    }
    if (!stockTracking) {
      await dbTxn.insert('reference_cost_history', {
        'id': _ids.next().value,
        'product_id': id.value,
        'before_micros': null,
        'after_micros': referenceCost?.micros ?? 0,
        if (database.schemaVersion >= 17)
          'cost_complete': referenceCost == null ? 0 : 1,
        'created_at': now,
      });
    }
    if (!mixed && stockTracking && startingQuantity > 0) {
      await _receive(
        dbTxn,
        id,
        startingQuantity,
        unitCost,
        confirmedFree: confirmedFree,
        unknownInput: initialInput,
        expiry: expiry,
        operationKey: 'initial-${id.value}',
        initial: true,
        purchase: initialPurchase,
      );
    }
    await _writeUnits(dbTxn, id, input);
    if (mixed) {
      final configured = (await dbTxn.query(
        'product_units',
        where: 'product_id=? AND active=1 AND purchase_enabled=1',
        whereArgs: [id.value],
      )).map(ProductUnit.fromRow).toList();
      for (final (index, part) in initialParts.indexed) {
        final entered = part.input;
        final matched = entered.packLabel == null
            ? null
            : configured
                  .where(
                    (unit) =>
                        normalizeName(unit.label) ==
                            normalizeName(entered.packLabel!) &&
                        unit.factor == entered.packSize,
                  )
                  .singleOrNull;
        if (part.requireConfigured && matched == null) {
          throw const AppError('m511UnitChanged');
        }
        final evaluated = matched == null
            ? entered
            : StockInput.configured(entered.count, matched);
        await _receivePart(
          dbTxn,
          id,
          StockAcquisitionPart(
            evaluated,
            part.cost,
            confirmedFree: part.confirmedFree,
            expiry: part.expiry ?? expiry,
          ),
          operationKey: 'initial-${id.value}/$index',
          initial: true,
        );
      }
      final created = await _product(dbTxn, id);
      for (final unit in input.units.where(
        (unit) => unit.active && unit.sale && unit.price != null,
      )) {
        _requireUnitMargin(unit.price!, unit.factor, created);
      }
    }
    if (input.wholesalePrice != null) {
      await _priceHistory(
        dbTxn,
        id,
        null,
        input.wholesalePrice!.amountMinor,
        1,
        'm31WholesaleChange',
        kind: 'wholesale',
      );
    }
    await access.audit(dbTxn, 'product_created', entityId: id.value);
    if (suppressLowPriceWarning) {
      await _suppressLowPrice(dbTxn, input.sellingPrice.currencyCode);
    }
    return id;
  }

  Future<UndoToken?> edit(
    EntityId id,
    ProductInput input,
    int expectedRevision, {
    CostAmount? referenceCost,
    bool confirmedFree = false,
    bool suppressLowPriceWarning = false,
    CalendarDate? referenceExpiry,
    bool updateReferenceExpiry = false,
    bool clearWarranty = false,
    PhotoCommit? commitPhoto,
  }) => _write((dbTxn) async {
    final result = await _editOn(
      dbTxn,
      id,
      input,
      expectedRevision,
      referenceCost: referenceCost,
      confirmedFree: confirmedFree,
      suppressLowPriceWarning: suppressLowPriceWarning,
      referenceExpiry: referenceExpiry,
      updateReferenceExpiry: updateReferenceExpiry,
      clearWarranty: clearWarranty,
    );
    await commitPhoto?.call(dbTxn, id);
    return result;
  });

  Future<UndoToken?> _editOn(
    Transaction dbTxn,
    EntityId id,
    ProductInput input,
    int expectedRevision, {
    CostAmount? referenceCost,
    bool confirmedFree = false,
    bool suppressLowPriceWarning = false,
    CalendarDate? referenceExpiry,
    bool updateReferenceExpiry = false,
    bool clearWarranty = false,
  }) async {
    final old = await _product(dbTxn, id);
    final expiryHidden =
        database.schemaVersion >= Schema.expiryHandlingVersion &&
        !(await SettingsService.policyOn(dbTxn)).expiry;
    if (!expiryHidden &&
        old['expiry_enabled'] == 1 &&
        !input.expiryEnabled &&
        (await dbTxn.query(
          'stock_batches',
          columns: ['id'],
          where:
              'product_id=? AND remaining_quantity>0 AND expiry_date IS NOT NULL',
          whereArgs: [id.value],
          limit: 1,
        )).isNotEmpty) {
      throw const AppError('datedStockRemainsHandleItBeforeDisabling');
    }
    if (old['revision'] != expectedRevision) {
      throw const AppError('productChangedReloadBeforeSaving');
    }
    final values = await _input(dbTxn, input, exclude: id);
    if (expiryHidden) values.remove('expiry_enabled');
    if (input.warrantyMonths != null || clearWarranty) {
      if (input.warrantyMonths != null && clearWarranty) {
        throw const AppError('m31ConflictingInput');
      }
      await _requireWarrantyOn(dbTxn, input.warrantyMonths);
      values['warranty_months'] = input.warrantyMonths;
    }
    if (old['stock_tracking_enabled'] != 0 &&
        (old['stock_quantity'] as int) > 0) {
      final errors = masterPriceErrors(
        retail: input.sellingPrice,
        costMicros: _complete(old)
            ? old['inventory_value_micros'] as int
            : null,
        costQuantity: old['stock_quantity'] as int,
      );
      if (errors.isNotEmpty) throw AppError(errors.first);
    }
    if (old['stock_tracking_enabled'] == 0) {
      if (!expiryHidden &&
          updateReferenceExpiry &&
          referenceExpiry?.iso != old['reference_expiry_date']) {
        if (referenceExpiry != null) {
          await _validateNewDateOn(dbTxn, referenceExpiry);
        }
        values['reference_expiry_date'] = referenceExpiry?.iso;
      }
      final reference =
          referenceCost?.micros ?? old['reference_cost_micros'] as int?;
      if (referenceCost != null &&
          referenceCost.micros != old['reference_cost_micros']) {
        await _purchaseCost(dbTxn, referenceCost, confirmedFree: confirmedFree);
      }
      if (reference == null && database.schemaVersion < 17) {
        throw const AppError('m52ReferenceCostRequired');
      }
      final errors = masterPriceErrors(
        retail: input.sellingPrice,
        costMicros: reference,
      );
      if (errors.isNotEmpty) throw AppError(errors.first);
      values['reference_cost_micros'] = reference;
      if (database.schemaVersion >= 17) {
        values['cost_complete'] = reference == null ? 0 : 1;
      }
      if (reference != old['reference_cost_micros']) {
        await dbTxn.insert('reference_cost_history', {
          'id': _ids.next().value,
          'product_id': id.value,
          'before_micros': old['reference_cost_micros'],
          'after_micros': reference ?? 0,
          if (database.schemaVersion >= 17)
            'cost_complete': reference == null ? 0 : 1,
          'created_at': access.clock.milliseconds,
        });
      }
    }

    // Revisions also advance on unchanged saves. Compare the actual master
    // fields and child values, ignoring alias order and generated revisions.
    var managed = values.entries.any((e) => old[e.key] != e.value);
    if (!managed && database.schemaVersion >= Schema.warehouseManagedVersion) {
      final existing = await dbTxn.query(
        'product_aliases',
        columns: ['normalized_alias'],
        where: 'product_id=?',
        whereArgs: [id.value],
      );
      managed = !setEquals(
        existing.map((e) => e['normalized_alias'] as String).toSet(),
        input.aliases.map(normalizeName).where((v) => v.isNotEmpty).toSet(),
      );
    }
    final next = expectedRevision + 1;
    final now = access.clock.milliseconds;
    await dbTxn.update(
      'products',
      {...values, 'revision': next, 'updated_at': now},
      where: 'id=? AND revision=?',
      whereArgs: [id.value, expectedRevision],
    );
    final unitsChanged = await _writeUnits(dbTxn, id, input);
    final suppliersChanged = await _syncProductSuppliers(
      dbTxn,
      id,
      input,
      previousPrimary: old['master_supplier_id'] as String?,
    );
    await _aliases(dbTxn, id, input.aliases);
    if (database.schemaVersion >= Schema.warehouseManagedVersion &&
        (managed || unitsChanged || suppliersChanged)) {
      await dbTxn.update(
        'products',
        {'last_warehouse_managed_at': now},
        where: 'id=?',
        whereArgs: [id.value],
      );
    }
    UndoToken? undo;
    if (old['selling_price_rupiah'] != input.sellingPrice.amountMinor) {
      await _priceHistory(
        dbTxn,
        id,
        old['selling_price_rupiah'] as int,
        input.sellingPrice.amountMinor,
        next,
        'priceChange',
      );
      undo = UndoToken(
        productId: id,
        expectedRevision: next,
        expiresAt: now + 5000,
        previousPrice: old['selling_price_rupiah'] as int,
      );
    }
    if (old['wholesale_price_minor'] != input.wholesalePrice?.amountMinor) {
      await _priceHistory(
        dbTxn,
        id,
        old['wholesale_price_minor'] as int?,
        input.wholesalePrice?.amountMinor,
        next,
        'm31WholesaleChange',
        kind: 'wholesale',
      );
      undo = UndoToken(
        productId: id,
        expectedRevision: next,
        expiresAt: now + 5000,
        previousPrice: undo?.previousPrice,
        wholesaleChanged: true,
        previousWholesale: old['wholesale_price_minor'] as int?,
      );
    }
    await access.audit(dbTxn, 'product_edited', entityId: id.value);
    if (suppressLowPriceWarning) {
      await _suppressLowPrice(dbTxn, input.sellingPrice.currencyCode);
    }
    return undo;
  }

  /// Remember only inside the successful product transaction: a cancelled
  /// dialog or failed product write can never suppress later warnings.
  Future<void> _suppressLowPrice(DatabaseExecutor db, String currency) async {
    await access.authorize(db);
    if (database.schemaVersion < 14) return;
    await db.rawInsert(
      '''INSERT INTO low_price_preferences(currency_code,threshold_minor,suppressed)
      VALUES(?,?,1) ON CONFLICT(currency_code) DO UPDATE SET suppressed=1''',
      [currency, currency == 'IDR' ? 100 : 1],
    );
  }

  /// Explicit mode transition: no physical value/batch is discarded. Historical
  /// sale mode/cost snapshots remain authoritative when reversing a sale later.
  Future<void> changeStockTracking(
    EntityId id,
    int expectedRevision, {
    required bool tracked,
    CostAmount? cost,
    bool confirmedFree = false,
    int? initialQuantity,
    int? expectedStockRevision,
    bool confirmClosure = false,
    bool useHistoricalAverage = false,
    String? reason,
    String? operationKey,
  }) => database.schemaVersion >= 18
      ? StockTrackingService(
          database,
          access,
          (sql, id, quantity, cost, key, free, existingExpiry) => _receive(
            sql,
            id,
            quantity,
            cost,
            operationKey: key,
            confirmedFree: free,
            initial: true,
            expiry: existingExpiry,
            existingTrackingExpiry: existingExpiry != null,
          ),
        ).change(
          id,
          expectedRevision,
          tracked: tracked,
          cost: cost,
          confirmedFree: confirmedFree,
          initialQuantity: initialQuantity,
          expectedStockRevision: expectedStockRevision,
          confirmClosure: confirmClosure,
          useHistoricalAverage: useHistoricalAverage,
          reason: reason,
          operationKey: operationKey,
        )
      : _legacyStockTracking(
          id,
          expectedRevision,
          tracked: tracked,
          cost: cost,
          confirmedFree: confirmedFree,
          initialQuantity: initialQuantity ?? 0,
        );

  Future<void> _legacyStockTracking(
    EntityId id,
    int expectedRevision, {
    required bool tracked,
    CostAmount? cost,
    bool confirmedFree = false,
    int initialQuantity = 0,
  }) => _write((dbTxn) async {
    final policy = await SettingsService.policyOn(dbTxn);
    if (policy.enforced &&
        ((policy.stockMode == StockMode.all && !tracked) ||
            (policy.stockMode == StockMode.off && tracked))) {
      throw const AppError('m53StockModeConflict');
    }
    final old = await _product(dbTxn, id);
    if (old['revision'] != expectedRevision) {
      throw const AppError('productChangedReloadBeforeSaving');
    }
    if (!tracked || initialQuantity > 0) {
      await _purchaseCost(dbTxn, cost, confirmedFree: confirmedFree);
    }
    final errors = masterPriceErrors(
      retail: Money.fromStoredMinor(
        old['selling_price_rupiah'] as int,
        old['currency_code'] as String,
        old['currency_scale'] as int,
      ),
      costMicros: cost?.micros,
    );
    if (errors.isNotEmpty) throw AppError(errors.first);
    final wasTracked = old['stock_tracking_enabled'] != 0;
    if (wasTracked == tracked) throw const AppError('m52StockTransition');
    if (!tracked &&
        ((old['stock_quantity'] as int) != 0 ||
            (old['inventory_value_micros'] as int) != 0 ||
            (await dbTxn.query(
              'stock_batches',
              columns: ['id'],
              where: 'product_id=? AND remaining_quantity>0',
              whereArgs: [id.value],
              limit: 1,
            )).isNotEmpty)) {
      throw const AppError('m52StockTransition');
    }
    if (initialQuantity < 0 || initialQuantity > 999999) {
      throw const AppError('m52InitialQuantityLimit');
    }
    await dbTxn.update(
      'products',
      {
        'stock_tracking_enabled': tracked ? 1 : 0,
        'stock_quantity': tracked ? 0 : 999,
        'inventory_value_micros': 0,
        'reference_cost_micros': tracked ? null : cost?.micros,
        if (database.schemaVersion >= 17)
          'cost_complete': tracked || cost != null ? 1 : 0,
        'revision': expectedRevision + 1,
        'updated_at': access.clock.milliseconds,
      },
      where: 'id=?',
      whereArgs: [id.value],
    );
    if (tracked && initialQuantity > 0) {
      await _receive(
        dbTxn,
        id,
        initialQuantity,
        cost,
        confirmedFree: confirmedFree,
        operationKey: 'tracking-${id.value}-${expectedRevision + 1}',
        initial: true,
      );
    }
    await dbTxn.insert('reference_cost_history', {
      'id': _ids.next().value,
      'product_id': id.value,
      'before_micros': old['reference_cost_micros'],
      'after_micros': cost?.micros ?? 0,
      if (database.schemaVersion >= 17) 'cost_complete': cost == null ? 0 : 1,
      'created_at': access.clock.milliseconds,
    });
    await access.audit(dbTxn, 'stock_tracking_changed', entityId: id.value);
  });

  Future<void> _priceHistory(
    DatabaseExecutor db,
    EntityId id,
    int? before,
    int? after,
    int revision,
    String reason, {
    String kind = 'retail',
  }) async => db
      .insert('price_history', {
        'reason_key': reason,
        ...await _currency(db),
        'id': _ids.next().value,
        'product_id': id.value,
        'before_rupiah': before ?? 0,
        'after_rupiah': after ?? 0,
        'price_kind': kind,
        'before_price_minor': before,
        'after_price_minor': after,
        'product_revision_after': revision,
        'reason': reason,
        'created_at': access.clock.milliseconds,
      })
      .then((_) {});

  Future<UndoToken> archive(
    EntityId id,
    int expectedRevision, {
    bool restore = false,
  }) => _write((dbTxn) async {
    final old = await _product(dbTxn, id, active: false);
    if (old['revision'] != expectedRevision) {
      throw const AppError('productChangedReloadFirst');
    }
    if (!restore &&
        old['stock_tracking_enabled'] != 0 &&
        (old['stock_quantity'] as int) > 0) {
      throw const AppError('stockRemainsHandleBeforeArchive');
    }
    final now = access.clock.milliseconds;
    await dbTxn.update(
      'products',
      {
        if (database.schemaVersion >= Schema.warehouseManagedVersion &&
            old['is_deleted'] != (restore ? 0 : 1))
          'last_warehouse_managed_at': now,
        'is_deleted': restore ? 0 : 1,
        'revision': expectedRevision + 1,
        'updated_at': now,
      },
      where: 'id=?',
      whereArgs: [id.value],
    );
    await access.audit(
      dbTxn,
      restore ? 'product_restored' : 'product_archived',
      entityId: id.value,
    );
    return UndoToken(
      productId: id,
      expectedRevision: expectedRevision + 1,
      expiresAt: now + 5000,
      previousDeleted: old['is_deleted'] == 1,
    );
  });
  Future<void> undo(UndoToken token) => _write((dbTxn) async {
    final row = await _product(dbTxn, token.productId, active: false);
    if (access.clock.milliseconds > token.expiresAt ||
        row['revision'] != token.expectedRevision) {
      throw const AppError('cannotUndoTheTimeLimitPassedOr');
    }
    final revision = token.expectedRevision + 1;
    if (token.previousDeleted == true &&
        row['stock_tracking_enabled'] != 0 &&
        (row['stock_quantity'] as int) > 0) {
      throw const AppError('stockRemainsArchivingIsRefused');
    }
    if (token.previousPrice != null || token.wholesaleChanged) {
      final retail = token.previousPrice ?? row['selling_price_rupiah'] as int;
      final wholesale = token.wholesaleChanged
          ? token.previousWholesale
          : row['wholesale_price_minor'] as int?;
      Money amount(int value) => Money.fromStoredMinor(
        value,
        row['currency_code'] as String,
        row['currency_scale'] as int,
      );
      final errors = masterPriceErrors(
        retail: amount(retail),
        wholesale: wholesale == null ? null : amount(wholesale),
        costMicros: !_complete(row)
            ? null
            : row['stock_tracking_enabled'] == 0
            ? row['reference_cost_micros'] as int?
            : row['inventory_value_micros'] as int,
        costQuantity: row['stock_tracking_enabled'] == 0
            ? 1
            : row['stock_quantity'] as int,
      );
      if (errors.isNotEmpty) throw AppError(errors.first);
    }
    await dbTxn.update(
      'products',
      {
        'revision': revision,
        'updated_at': access.clock.milliseconds,
        if (database.schemaVersion >= Schema.warehouseManagedVersion &&
            ((token.previousPrice != null &&
                    token.previousPrice != row['selling_price_rupiah']) ||
                (token.wholesaleChanged &&
                    token.previousWholesale != row['wholesale_price_minor']) ||
                (token.previousDeleted != null &&
                    (token.previousDeleted! ? 1 : 0) != row['is_deleted'])))
          'last_warehouse_managed_at': access.clock.milliseconds,
        if (token.previousPrice != null)
          'selling_price_rupiah': token.previousPrice,
        if (token.wholesaleChanged)
          'wholesale_price_minor': token.previousWholesale,
        if (token.previousDeleted != null)
          'is_deleted': token.previousDeleted! ? 1 : 0,
      },
      where: 'id=?',
      whereArgs: [token.productId.value],
    );
    if (token.previousPrice != null) {
      await _priceHistory(
        dbTxn,
        token.productId,
        row['selling_price_rupiah'] as int,
        token.previousPrice!,
        revision,
        'undoPrice',
      );
    }
    if (token.wholesaleChanged) {
      await _priceHistory(
        dbTxn,
        token.productId,
        row['wholesale_price_minor'] as int?,
        token.previousWholesale,
        revision,
        'undoPrice',
        kind: 'wholesale',
      );
    }
    await access.audit(dbTxn, 'product_undo', entityId: token.productId.value);
  });

  /// Receives a snapshot of base/pack input. Exact total, batches and ledger
  /// commit together. Idempotency includes packaging, not just converted stock.
  Future<EntityId> receivePurchase(
    EntityId id,
    StockPurchase purchase, {
    bool confirmedFree = false,
    required String operationKey,
    EntityId? supplierId,
    CalendarDate? expiry,
    int? expectedRevision,
    int? expectedStockRevision,
  }) => _write(
    (dbTxn) => _receive(
      dbTxn,
      id,
      purchase.input.quantityBase,
      purchase.unitCost,
      operationKey: operationKey,
      supplierId: supplierId,
      expiry: expiry,
      purchase: purchase,
      confirmedFree: confirmedFree,
      expectedRevision: expectedRevision,
      expectedStockRevision: expectedStockRevision,
    ),
  );

  /// Packaging snapshot is kept even when the acquisition cost is unknown.
  Future<EntityId> receiveInput(
    EntityId id,
    StockInput input,
    CostAmount? cost, {
    required String operationKey,
    EntityId? supplierId,
    CalendarDate? expiry,
    bool confirmedFree = false,
    int? expectedRevision,
    int? expectedStockRevision,
    List<ReceiptFundingInput> funding = const [],
    FreshActionProof? fundingProof,
  }) async {
    try {
      final allocations = _confirmedFunding(funding, fundingProof);
      final purchase = cost == null ? null : StockPurchase(input, cost);
      return await _write(
        (dbTxn) async {
          final receipt = await _receive(
            dbTxn,
            id,
            input.quantityBase,
            purchase?.unitCost,
            operationKey: operationKey,
            supplierId: supplierId,
            expiry: expiry,
            purchase: purchase,
            confirmedFree: confirmedFree,
            unknownInput: cost == null ? input : null,
            expectedRevision: expectedRevision,
            expectedStockRevision: expectedStockRevision,
            fundingFingerprint: allocations.isEmpty
                ? null
                : [
                    for (final allocation in allocations)
                      allocation.fingerprint,
                  ],
          );
          for (final allocation in allocations) {
            await _recordReceiptFundingOn(dbTxn, receipt, allocation);
          }
          return receipt;
        },
        capability: allocations.isEmpty
            ? ManagementCapability.inventory
            : ManagementCapability.owner,
        requireIntent: fundingProof == null
            ? null
            : () => access.requireClaim(fundingProof, financePurpose),
      );
    } finally {
      if (fundingProof != null) access.releaseClaim(fundingProof);
    }
  }

  /// Count conversion changes no master config and follows existing valuation.
  Future<void> adjustInput(
    EntityId id,
    StockInput input, {
    required String operationKey,
    required String reason,
    CostAmount? unitCost,
    bool confirmedFree = false,
    StocktakeCause? cause,
  }) => adjust(
    id,
    input.quantityBase,
    operationKey: operationKey,
    reason: reason,
    unitCost: unitCost,
    confirmedFree: confirmedFree,
    cause: cause,
  );

  Future<EntityId> receive(
    EntityId id,
    int quantity,
    CostAmount? unitCost, {
    bool confirmedFree = false,
    required String operationKey,
    EntityId? supplierId,
    CalendarDate? expiry,
  }) => _write(
    (dbTxn) => _receive(
      dbTxn,
      id,
      quantity,
      unitCost,
      confirmedFree: confirmedFree,
      operationKey: operationKey,
      supplierId: supplierId,
      expiry: expiry,
    ),
  );

  /// Uses the same receipt writer for each independent cost and batch. The
  /// operation's ordered inputs and initial stock revision are bound together.
  Future<List<EntityId>> receiveParts(
    EntityId id,
    List<StockAcquisitionPart> parts, {
    required String operationKey,
    required int expectedRevision,
    required int expectedStockRevision,
    EntityId? supplierId,
  }) => _write((db) async {
    if (database.schemaVersion < 68 ||
        parts.isEmpty ||
        parts.length > 32 ||
        operationKey.trim().isEmpty) {
      throw const AppError('m511UnitInvalid');
    }
    final hash = await _hash([
      'receipt-mix',
      id.value,
      expectedRevision,
      expectedStockRevision,
      supplierId?.value,
      for (final part in parts)
        [
          StockInput.encodeComponents([part.input]),
          part.cost?.micros,
          part.cost?.currencyCode,
          part.cost?.currencyScale,
          part.expiry?.iso,
          part.confirmedFree,
        ],
    ]);
    final product = await _product(db, id, active: false);
    final replay = (await db.query(
      'stock_receipt_groups',
      where: 'operation_key=?',
      whereArgs: [operationKey],
    )).firstOrNull;
    if (replay != null && replay['payload_hash'] != hash) {
      throw const AppError('operationIdentifierAlreadyUsedForDifferentData');
    }
    if (replay == null &&
        (product['is_deleted'] == 1 ||
            product['revision'] != expectedRevision ||
            product['stock_revision'] != expectedStockRevision)) {
      throw const AppError('productChangedReloadFirst');
    }
    final receipts = <EntityId>[];
    for (final (index, part) in parts.indexed) {
      receipts.add(
        await _receivePart(
          db,
          id,
          part,
          operationKey: '$operationKey/$hash/$index',
          supplierId: supplierId,
        ),
      );
    }
    if (replay == null) {
      await db.insert('stock_receipt_groups', {
        'operation_key': operationKey,
        'payload_hash': hash,
      });
    }
    return List.unmodifiable(receipts);
  });

  Future<EntityId> _receivePart(
    DatabaseExecutor db,
    EntityId id,
    StockAcquisitionPart part, {
    required String operationKey,
    EntityId? supplierId,
    bool initial = false,
  }) {
    final purchase = part.purchase;
    return _receive(
      db,
      id,
      part.input.quantityBase,
      purchase?.unitCost,
      operationKey: operationKey,
      confirmedFree: part.confirmedFree,
      expiry: part.expiry,
      supplierId: supplierId,
      initial: initial,
      purchase: purchase,
      unknownInput: purchase == null ? part.input : null,
    );
  }

  Future<String> _hash(List<Object?> payload) async => (await Sha256().hash(
    utf8.encode(jsonEncode(payload)),
  )).bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  Future<Map<String, Object?>?> _retry(
    DatabaseExecutor db,
    String key,
    String hash,
  ) async {
    if (key.trim().isEmpty) {
      throw const AppError('invalidOperationIdentifier');
    }
    final rows = await db.query(
      'inventory_operations',
      where: 'operation_key=?',
      whereArgs: [key],
    );
    if (rows.isEmpty) return null;
    if (rows.single['payload_hash'] != hash) {
      throw const AppError('operationIdentifierAlreadyUsedForDifferentData');
    }
    return rows.single;
  }

  Future<void> _validateNewDateOn(
    DatabaseExecutor db,
    CalendarDate date,
  ) async {
    validateNewExpiryForStore(
      date,
      await SettingsService.storeCalendarTodayOn(db, access.clock),
    );
  }

  Future<EntityId> _receive(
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
  }) async {
    Quantity.positive(quantity);
    final inputSnapshot = purchase?.input ?? unknownInput;
    final hash = await _hash([
      initial ? 'initial' : 'receipt',
      id.value,
      quantity,
      unitCost?.micros,
      supplierId?.value,
      expiry?.iso,
      if (document != null) ...[
        'receipt_document',
        document.receipt.value,
        document.item.value,
      ],
      if (expectedRevision != null) ...[
        'expected_product_revision',
        expectedRevision,
      ],
      if (expectedStockRevision != null) ...[
        'expected_stock_revision',
        expectedStockRevision,
      ],
      if (unknownInput != null && unitCost == null) ...[
        unknownInput.unit.name,
        unknownInput.count,
        unknownInput.packSize,
        unknownInput.packLabel,
        'unknown',
      ],
      if (purchase != null) ...[
        purchase.input.unit.name,
        purchase.input.count,
        purchase.input.packSize,
        purchase.input.packLabel,
        purchase.costPerInput.micros,
      ],
      if (inputSnapshot?.productUnitId != null) ...[
        inputSnapshot!.productUnitId!.value,
        inputSnapshot.productUnitRevision,
      ],
      if (fundingFingerprint != null) ['financialFunding', fundingFingerprint],
    ]);
    final retry = await _retry(dbTxn, operationKey, hash);
    if (retry != null) return EntityId(retry['stock_receipt_id'] as String);
    await _purchaseCost(
      dbTxn,
      purchase?.costPerInput ?? unitCost,
      confirmedFree: confirmedFree,
    );

    final old = await _product(dbTxn, id);
    if (inputSnapshot != null) {
      await _requirePurchaseUnitOn(dbTxn, id, inputSnapshot);
    }
    if ((expectedRevision != null && old['revision'] != expectedRevision) ||
        (expectedStockRevision != null &&
            old['stock_revision'] != expectedStockRevision)) {
      throw const AppError('productChangedReloadFirst');
    }
    if (old['stock_tracking_enabled'] == 0 && document == null) {
      throw const AppError('m52StockOperationRequiresTracking');
    }
    if (database.schemaVersion >= 14) {
      // A tracking reconciliation restores a date already stored on this
      // product. It must not turn expired/disabled dated goods into undated
      // saleable stock; new purchase inputs still require a future date.
      if (!existingTrackingExpiry && expiry != null) {
        await _validateNewDateOn(dbTxn, expiry);
      }
      final errors = masterPriceErrors(
        retail: Money.fromStoredMinor(
          old['selling_price_rupiah'] as int,
          old['currency_code'] as String,
          old['currency_scale'] as int,
        ),
        costMicros: purchase?.totalMicros ?? unitCost?.micros,
        costQuantity: purchase?.input.quantityBase ?? 1,
      );
      if (errors.isNotEmpty) throw AppError(errors.first);
    }
    await _relation(dbTxn, 'suppliers', supplierId);
    if (expiry != null &&
        !existingTrackingExpiry &&
        database.schemaVersion >= Schema.expiryHandlingVersion &&
        !(await SettingsService.policyOn(dbTxn)).expiry) {
      throw const AppError('m574TrackingDisabled');
    }
    if (expiry != null &&
        old['expiry_enabled'] != 1 &&
        !existingTrackingExpiry) {
      throw const AppError('enableExpiryTrackingBeforeRecordingDates');
    }
    final value =
        purchase?.totalMicros ??
        checkedNonNegative(
          BigInt.from(unitCost?.micros ?? 0) * BigInt.from(quantity),
        );
    final tracked = old['stock_tracking_enabled'] != 0;
    final newQty = !tracked
        ? 999
        : checkedNonNegative(
            BigInt.from(old['stock_quantity'] as int) + BigInt.from(quantity),
          );
    final newValue = !tracked
        ? 0
        : checkedNonNegative(
            BigInt.from(old['inventory_value_micros'] as int) +
                BigInt.from(value),
          );
    final receipt = document?.receipt ?? _ids.next(),
        item = document?.item ?? _ids.next(),
        batch = _ids.next(),
        operation = _ids.next();
    final now = access.clock.milliseconds;
    if (document == null) {
      await dbTxn.insert('stock_receipts', {
        'id': receipt.value,
        ...await _currency(dbTxn),
        'supplier_id': supplierId?.value,
        'operation_key': operationKey,
        'created_at': now,
      });
    }
    await dbTxn.insert('stock_receipt_items', {
      'id': item.value,
      'stock_receipt_id': receipt.value,
      'product_id': id.value,
      'product_name_snapshot': await productGroupLabel(dbTxn, old),
      'quantity': quantity,
      'unit_cost_micros': unitCost?.micros ?? 0,
      if (database.schemaVersion >= 17)
        'cost_complete': unitCost == null ? 0 : 1,
      'total_cost_micros': value,
      'input_unit':
          purchase?.input.unit.name ?? unknownInput?.unit.name ?? 'base',
      'input_quantity':
          purchase?.input.count ?? unknownInput?.count ?? quantity,
      'pack_size_snapshot': purchase?.input.packSize ?? unknownInput?.packSize,
      'pack_label_snapshot':
          purchase?.input.packLabel ?? unknownInput?.packLabel,
      'base_unit_snapshot': old['base_unit_label'],
      if (inputSnapshot?.productUnitId != null) ...{
        'product_unit_id': inputSnapshot!.productUnitId!.value,
        'product_unit_revision': inputSnapshot.productUnitRevision,
      },
      'input_unit_cost_micros':
          purchase?.costPerInput.micros ?? unitCost?.micros ?? 0,
      ...await _currency(dbTxn),
    });
    if (tracked) {
      await dbTxn.insert('stock_batches', {
        'id': batch.value,
        'product_id': id.value,
        'stock_receipt_item_id': item.value,
        'received_quantity': quantity,
        'remaining_quantity': quantity,
        'expiry_date': expiry?.iso,
        'received_at': now,
      });
    }
    await _operation(
      dbTxn,
      operation,
      id,
      operationKey,
      hash,
      initial ? 'initial' : 'receipt',
      old,
      receiptId: receipt,
      receiptItem: item,
    );
    if (!tracked) {
      await _receiptReferenceOn(dbTxn, id, old, unitCost, item: item);
    } else {
      await _stock(
        dbTxn,
        id,
        old,
        newQty,
        newValue,
        complete: _complete(old) && unitCost != null,
      );
      await _history(
        dbTxn,
        id,
        operation,
        quantity,
        value,
        initial ? 'initial' : 'receipt',
        initial ? 'initialStock' : 'receiveStock',
        batch: batch,
        receipt: receipt,
        complete: unitCost != null,
      );
    }
    await access.audit(
      dbTxn,
      initial ? 'stock_initial' : 'stock_received',
      entityId: receipt.value,
      asRole: auditRole,
    );
    return receipt;
  }

  Future<void> _receiptReferenceOn(
    DatabaseExecutor db,
    EntityId product,
    Map<String, Object?> before,
    CostAmount? cost, {
    EntityId? item,
  }) async {
    final changed = await db.update(
      'products',
      {
        if (database.schemaVersion >= Schema.warehouseManagedVersion)
          'last_warehouse_managed_at': access.clock.milliseconds,
        'reference_cost_micros': cost?.micros,
        'cost_complete': cost == null ? 0 : 1,
        'revision': (before['revision'] as int) + 1,
        'stock_revision': (before['stock_revision'] as int) + 1,
        'updated_at': access.clock.milliseconds,
      },
      where: 'id=? AND stock_revision=?',
      whereArgs: [product.value, before['stock_revision']],
    );
    if (changed != 1) throw const AppError('stockChangedRetryWithCurrentData');
    await db.insert('reference_cost_history', {
      'id': _ids.next().value,
      'product_id': product.value,
      'before_micros': before['reference_cost_micros'],
      'after_micros': cost?.micros ?? 0,
      'cost_complete': cost == null ? 0 : 1,
      'created_at': access.clock.milliseconds,
      'stock_receipt_item_id': item?.value,
    });
  }

  Future<void> _operation(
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
    EntityId? expiryRemoval,
    int? recordedAt,
  }) async => db
      .insert('inventory_operations', {
        ...await _currency(db),
        'id': operation.value,
        'operation_key': key,
        'payload_hash': hash,
        'kind': kind,
        if (expiryRemoval != null) 'expiry_removal_id': expiryRemoval.value,
        'product_id': product.value,
        'stock_receipt_id': receiptId?.value,
        if (database.schemaVersion >= 27) ...{
          'stock_receipt_item_id': receiptItem?.value,
          'before_reference_cost_micros': before['reference_cost_micros'],
        },
        'reverses_operation_id': reverses?.value,
        'before_quantity': before['stock_quantity'],
        'before_value_micros': before['inventory_value_micros'],
        if (database.schemaVersion >= 17)
          'before_cost_complete': _complete(before) ? 1 : 0,
        'stock_revision_after': (before['stock_revision'] as int) + 1,
        'created_at': recordedAt ?? access.clock.milliseconds,
      })
      .then((_) {});
  Future<void> _stock(
    DatabaseExecutor db,
    EntityId id,
    Map<String, Object?> old,
    int quantity,
    int value, {
    bool? complete,
    int? recordedAt,
  }) async {
    final affected = await db.update(
      'products',
      {
        if (database.schemaVersion >= Schema.warehouseManagedVersion)
          'last_warehouse_managed_at': access.clock.milliseconds,
        'stock_quantity': quantity,
        'inventory_value_micros': value,
        if (database.schemaVersion >= 17)
          'cost_complete': quantity == 0 || (complete ?? _complete(old))
              ? 1
              : 0,
        'stock_revision': (old['stock_revision'] as int) + 1,
        'revision': (old['revision'] as int) + 1,
        'updated_at': recordedAt ?? access.clock.milliseconds,
      },
      where: 'id=? AND stock_revision=?',
      whereArgs: [id.value, old['stock_revision']],
    );
    if (affected != 1) {
      throw const AppError('stockChangedRetryWithCurrentData');
    }
  }

  Future<void> _history(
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
  }) async => db
      .insert('stock_history', {
        'reason_key': switch (kind) {
          'initial' => 'initialStock',
          'receipt' => 'receiveStock',
          _ => null,
        },
        ...await _currency(db),
        'id': _ids.next().value,
        'product_id': product.value,
        'inventory_operation_id': operation.value,
        'stock_batch_id': batch?.value,
        'stock_receipt_id': receipt?.value,
        'reverses_history_id': reverses?.value,
        'quantity_delta': quantity,
        'value_delta_micros': value,
        if (database.schemaVersion >= 17) 'cost_complete': complete ? 1 : 0,
        'kind': kind,
        'reason': reason,
        'created_at': recordedAt ?? access.clock.milliseconds,
      })
      .then((_) {});

  /// Reversal restores prior exact totals ONLY while no stock/valuation change
  /// depends on this receipt. Price/name edits do not alter stock_revision.
  Future<void> reverseReceipt(
    EntityId receipt, {
    required String operationKey,
    required String reason,
    bool entireDocument = false,
  }) => _write((dbTxn) async {
    if (reason.trim().isEmpty) {
      throw const AppError('correctionReasonIsRequired');
    }
    final hash = await _hash([
      'reversal',
      receipt.value,
      reason.trim(),
      if (entireDocument) 'entire_document',
    ]);
    if (await _retry(dbTxn, operationKey, hash) != null) return;
    if (database.schemaVersion >= businessIntegrityVersion &&
        (await dbTxn.query(
          'finance_receipt_funding_current',
          columns: ['id'],
          where: 'receipt_id=?',
          whereArgs: [receipt.value],
          limit: 1,
        )).isNotEmpty) {
      throw invalidReceiptFunding;
    }
    if (database.schemaVersion >= 31 &&
        (await dbTxn.query(
          'supplier_invoices',
          columns: ['id'],
          where: "receipt_id=? AND status='posted'",
          whereArgs: [receipt.value],
          limit: 1,
        )).isNotEmpty) {
      throw const AppError('m53SupplierInvoiceBlocksReceiptReversal');
    }
    if (database.schemaVersion >= 32 &&
        (await dbTxn.rawQuery(
          '''SELECT 1 FROM supplier_returns r WHERE r.receipt_id=?
      AND NOT EXISTS(SELECT 1 FROM supplier_return_reversals v WHERE v.return_id=r.id) LIMIT 1''',
          [receipt.value],
        )).isNotEmpty) {
      throw const AppError('m53ReturnBlocksReceiptReversal');
    }
    if (database.schemaVersion >= 27 &&
        (await dbTxn.query(
          'receipt_drafts',
          columns: ['id'],
          where: 'receipt_id=?',
          whereArgs: [receipt.value],
          limit: 1,
        )).isNotEmpty) {
      if (!entireDocument) {
        throw const AppError('m53ReceiptReverseWholeDocument');
      }
      await _reverseReceiptDocumentOn(
        dbTxn,
        receipt,
        operationKey,
        hash,
        reason.trim(),
      );
      return;
    }
    final rows = await dbTxn.query(
      'inventory_operations',
      where: "stock_receipt_id=? AND kind IN ('initial','receipt')",
      whereArgs: [receipt.value],
    );
    if (rows.length != 1) {
      throw const AppError('receiptCannotBeReversedThroughThisFlow');
    }
    final source = rows.single,
        product = EntityId(rows.single['product_id'] as String);
    final old = await _product(dbTxn, product);
    if (old['stock_tracking_enabled'] == 0) {
      throw const AppError('m52StockOperationRequiresTracking');
    }
    if (old['stock_revision'] != source['stock_revision_after']) {
      throw const AppError('stockDependencyBlocksReversal');
    }
    if ((await dbTxn.query(
      'inventory_operations',
      where: 'reverses_operation_id=?',
      whereArgs: [source['id']],
    )).isNotEmpty) {
      throw const AppError('receiptAlreadyReversed');
    }
    final histories = await dbTxn.query(
      'stock_history',
      where: 'inventory_operation_id=?',
      whereArgs: [source['id']],
    );
    final operation = _ids.next();
    await _operation(
      dbTxn,
      operation,
      product,
      operationKey,
      hash,
      'reversal',
      old,
      receiptId: receipt,
      reverses: EntityId(source['id'] as String),
    );
    for (final history in histories) {
      await dbTxn.update(
        'stock_batches',
        {'remaining_quantity': 0},
        where: 'id=?',
        whereArgs: [history['stock_batch_id']],
      );
      await _history(
        dbTxn,
        product,
        operation,
        -(history['quantity_delta'] as int),
        -(history['value_delta_micros'] as int),
        'reversal',
        reason.trim(),
        batch: EntityId(history['stock_batch_id'] as String),
        receipt: receipt,
        reverses: EntityId(history['id'] as String),
        complete: _complete(history),
      );
    }
    await _stock(
      dbTxn,
      product,
      old,
      source['before_quantity'] as int,
      source['before_value_micros'] as int,
      complete: source['before_cost_complete'] != 0,
    );
    await access.audit(dbTxn, 'receipt_reversed', entityId: receipt.value);
  });

  /// Physical count adjustment: gains valued at current average; when stock is
  /// empty a unit cost is mandatory. Loss consumes oldest/expired batches first
  /// (different from sale FEFO), and allocates rounding residue to final ledger.
  Future<void> adjust(
    EntityId id,
    int counted, {
    required String operationKey,
    required String reason,
    CostAmount? unitCost,
    bool confirmedFree = false,
    StocktakeCause? cause,
  }) => _adjust(
    id,
    counted,
    operationKey: operationKey,
    reason: reason,
    unitCost: unitCost,
    confirmedFree: confirmedFree,
    cause: cause,
  );
  Future<void> _adjust(
    EntityId id,
    int counted, {
    required String operationKey,
    required String reason,
    CostAmount? unitCost,
    bool confirmedFree = false,
    StocktakeCause? cause,
  }) => _write((dbTxn) async {
    Quantity(counted);
    if (unitCost != null) await _costCurrency(dbTxn, unitCost);
    if (reason.trim().isEmpty) {
      throw const AppError('stockCountReasonIsRequired');
    }
    final hash = await _hash([
      'adjustment',
      id.value,
      counted,
      reason.trim(),
      unitCost?.micros,
      if (cause != null) cause.name,
    ]);
    if (await _retry(dbTxn, operationKey, hash) != null) return;
    final old = await _product(dbTxn, id);
    if (old['stock_tracking_enabled'] == 0) {
      throw const AppError('m52StockOperationRequiresTracking');
    }
    final quantity = old['stock_quantity'] as int,
        value = old['inventory_value_micros'] as int;
    final delta = counted - quantity;
    if (delta == 0) {
      throw const AppError('physicalQuantityAlreadyMatchesTheRecord');
    }
    if (cause != null &&
        (database.schemaVersion < businessIntegrityVersion ||
            (cause == StocktakeCause.found) != (delta > 0))) {
      throw const AppError('stocktakeCauseAllocation');
    }
    if (delta > 0 && quantity == 0) {
      await _purchaseCost(dbTxn, unitCost, confirmedFree: confirmedFree);
    }
    final operation = _ids.next();
    await _operation(
      dbTxn,
      operation,
      id,
      operationKey,
      hash,
      'adjustment',
      old,
    );
    var nextValue = value;
    if (delta > 0) {
      final cost = quantity == 0
          ? unitCost?.micros ?? 0
          : _complete(old)
          ? averageCost(quantity, value)
          : 0;
      final added = checkedNonNegative(BigInt.from(cost) * BigInt.from(delta));
      nextValue = checkedNonNegative(BigInt.from(value) + BigInt.from(added));
      final batch = _ids.next();
      await dbTxn.insert('stock_batches', {
        'id': batch.value,
        'product_id': id.value,
        'received_quantity': delta,
        'remaining_quantity': delta,
        'received_at': access.clock.milliseconds,
      });
      await _history(
        dbTxn,
        id,
        operation,
        delta,
        added,
        'adjustment',
        reason.trim(),
        batch: batch,
        complete: quantity == 0 ? unitCost != null : _complete(old),
      );
    } else {
      final removed = _removal(old, -delta);
      nextValue = value - removed;
      final reserveStock = database.schemaVersion >= 47;
      final batches = await dbTxn.rawQuery(
        '''SELECT b.*, ${reserveStock ? 'COALESCE(r.quantity,0)' : '0'} AS reserved_quantity
        FROM stock_batches b
        ${reserveStock ? 'LEFT JOIN supplier_stock_reserved_batches r ON r.batch_id=b.id' : ''}
        WHERE b.product_id=? AND b.remaining_quantity>0
        ORDER BY CASE WHEN b.expiry_date IS NULL THEN 1 ELSE 0 END,
          b.expiry_date,b.received_at,b.id''',
        [id.value],
      );
      var remaining = -delta, valueLeft = removed;
      var hasReservation = false;
      for (final row in batches) {
        final physical = row['remaining_quantity'] as int;
        final reserved = row['reserved_quantity'] as int;
        final available = physical - reserved;
        hasReservation = hasReservation || reserved > 0;
        if (available <= 0) continue;
        final take = available < remaining ? available : remaining;
        final share = take == remaining
            ? valueLeft
            : removalCost(
                quantity: remaining,
                valueMicros: valueLeft,
                remove: take,
              );
        await dbTxn.update(
          'stock_batches',
          {'remaining_quantity': physical - take},
          where: 'id=?',
          whereArgs: [row['id']],
        );
        await _history(
          dbTxn,
          id,
          operation,
          -take,
          -share,
          'adjustment',
          reason.trim(),
          batch: EntityId(row['id'] as String),
          complete: _complete(old),
        );
        remaining -= take;
        valueLeft -= share;
        if (remaining == 0) break;
      }
      if (remaining != 0) {
        throw AppError(
          hasReservation
              ? 'm54StockReservedForSupplier'
              : 'batchReconciliationRequired',
        );
      }
    }
    await _stock(
      dbTxn,
      id,
      old,
      counted,
      nextValue,
      complete: delta > 0 && quantity == 0 ? unitCost != null : _complete(old),
    );
    await access.audit(dbTxn, 'stock_adjusted', entityId: id.value);
    if (cause != null) {
      final known = delta > 0 && quantity == 0
          ? unitCost != null
          : _complete(old);
      await _recordDirectStockCause(
        dbTxn,
        operation,
        cause,
        delta.abs(),
        known ? (nextValue - value).abs() : null,
      );
    }
  });

  /// Waste uses a selected batch (including expired); never removes it merely
  /// because a calendar day passes. Zero batches stay in immutable history.
  Future<void> waste(
    EntityId batch,
    int quantity, {
    required String operationKey,
    required String reason,
    StocktakeCause? cause,
  }) => _write((dbTxn) async {
    Quantity.positive(quantity);
    if (reason.trim().isEmpty) {
      throw const AppError('stockRemovalReasonIsRequired');
    }
    if (cause != null &&
        (database.schemaVersion < businessIntegrityVersion ||
            cause == StocktakeCause.found)) {
      throw const AppError('stocktakeCauseAllocation');
    }
    final hash = await _hash([
      'waste',
      batch.value,
      quantity,
      reason.trim(),
      if (cause != null) cause.name,
    ]);
    if (await _retry(dbTxn, operationKey, hash) != null) return;
    final rows = await dbTxn.query(
      'stock_batches',
      where: 'id=?',
      whereArgs: [batch.value],
    );
    if (rows.isEmpty || (rows.single['remaining_quantity'] as int) < quantity) {
      throw const AppError('insufficientBatchQuantity');
    }
    final row = rows.single,
        id = EntityId(rows.single['product_id'] as String),
        old = await _product(
          dbTxn,
          EntityId(rows.single['product_id'] as String),
        );
    if (old['stock_tracking_enabled'] == 0) {
      throw const AppError('m52StockOperationRequiresTracking');
    }
    final effectiveCause =
        database.schemaVersion >= Schema.expiryHandlingVersion
        ? await _validateWasteCause(dbTxn, row, cause)
        : cause;
    await _postWaste(
      dbTxn,
      batch,
      row,
      id,
      old,
      quantity,
      operationKey: operationKey,
      hash: hash,
      reason: reason.trim(),
      cause: effectiveCause,
    );
  });

  Future<StocktakeCause?> _validateWasteCause(
    DatabaseExecutor db,
    Map<String, Object?> row,
    StocktakeCause? cause,
  ) async {
    final expiry = row['expiry_date'] as String?;
    final zone =
        (await db.query(
              'store_settings',
              columns: ['time_zone'],
            )).single['time_zone']
            as String;
    final expired =
        expiry != null && expiry.compareTo(access.clock.today(zone).iso) <= 0;
    if (cause == StocktakeCause.expired && !expired) {
      throw const AppError('m574BatchNotExpired');
    }
    return cause ?? (expired ? StocktakeCause.expired : null);
  }

  /// Shared ledger and valuation writer. Authorization, idempotency and
  /// validation belong to the caller in the same transaction.
  Future<void> _postWaste(
    Transaction dbTxn,
    EntityId batch,
    Map<String, Object?> row,
    EntityId id,
    Map<String, Object?> old,
    int quantity, {
    required String operationKey,
    required String hash,
    required String reason,
    StocktakeCause? cause,
    EntityId? expiryRemoval,
    int? recordedAt,
  }) async {
    final cost = _removal(old, quantity);
    final operation = _ids.next();
    await _operation(
      dbTxn,
      operation,
      id,
      operationKey,
      hash,
      'waste',
      old,
      expiryRemoval: expiryRemoval,
      recordedAt: recordedAt,
    );
    await dbTxn.update(
      'stock_batches',
      {'remaining_quantity': (row['remaining_quantity'] as int) - quantity},
      where: 'id=?',
      whereArgs: [batch.value],
    );
    await _stock(
      dbTxn,
      id,
      old,
      (old['stock_quantity'] as int) - quantity,
      (old['inventory_value_micros'] as int) - cost,
      recordedAt: recordedAt,
    );
    await _history(
      dbTxn,
      id,
      operation,
      -quantity,
      -cost,
      'waste',
      reason,
      batch: batch,
      complete: _complete(old),
      recordedAt: recordedAt,
    );
    // Preserve the source audit required by finance reconciliation for each ledger posting.
    await access.audit(dbTxn, 'stock_wasted', entityId: id.value);
    if (cause != null) {
      await _recordDirectStockCause(
        dbTxn,
        operation,
        cause,
        quantity,
        _complete(old) ? cost : null,
      );
    }
  }

  Future<void> _recordDirectStockCause(
    Transaction db,
    EntityId operation,
    StocktakeCause cause,
    int quantity,
    int? value,
  ) async {
    await db.insert('finance_stock_causes', {
      'operation_id': operation.value,
      'cause': cause.name,
      'quantity': quantity,
      'value_micros': value,
      'position': 0,
      'actor': access.role!.name,
    });
  }

  /// Establishes the entire current pool from explicit evidence. This is an
  /// append-only valuation adjustment, never a rewrite of historical sale HPP.
  /// The quantity/revision check prevents reconciling a stale physical count.
  Future<void> reconcileValuation(
    EntityId id,
    int expectedStockRevision, {
    required int confirmedQuantity,
    required CostAmount total,
    required String operationKey,
    required String reason,
    bool confirmedFree = false,
  }) => _write((dbTxn) async {
    if (database.schemaVersion < 17 || reason.trim().isEmpty) {
      throw const AppError('correctionReasonIsRequired');
    }
    PurchaseCostInput.known(total, confirmedFree: confirmedFree);
    await _costCurrency(dbTxn, total);
    final hash = await _hash([
      'valuation',
      id.value,
      expectedStockRevision,
      confirmedQuantity,
      total.micros,
      reason.trim(),
    ]);
    if (await _retry(dbTxn, operationKey, hash) != null) return;
    final old = await _product(dbTxn, id);
    if (old['stock_tracking_enabled'] == 0 ||
        confirmedQuantity <= 0 ||
        old['stock_quantity'] != confirmedQuantity ||
        old['stock_revision'] != expectedStockRevision) {
      throw const AppError('m53ValuationQuantityMismatch');
    }
    final errors = masterPriceErrors(
      retail: Money.fromStoredMinor(
        old['selling_price_rupiah'] as int,
        old['currency_code'] as String,
        old['currency_scale'] as int,
      ),
      costMicros: total.micros,
      costQuantity: confirmedQuantity,
    );
    if (errors.isNotEmpty) throw AppError(errors.first);
    final operation = _ids.next();
    await _operation(
      dbTxn,
      operation,
      id,
      operationKey,
      hash,
      'adjustment',
      old,
    );
    await dbTxn.insert('valuation_reconciliations', {
      'id': _ids.next().value,
      'product_id': id.value,
      'inventory_operation_id': operation.value,
      'confirmed_quantity': confirmedQuantity,
      'before_complete': _complete(old) ? 1 : 0,
      'before_micros': old['inventory_value_micros'],
      'total_micros': total.micros,
      'reason': reason.trim(),
      'created_at': access.clock.milliseconds,
    });
    final delta = total.micros - (old['inventory_value_micros'] as int);
    if (delta != 0) {
      await _history(
        dbTxn,
        id,
        operation,
        0,
        delta,
        'adjustment',
        reason.trim(),
        complete: _complete(old),
      );
    }
    await _stock(
      dbTxn,
      id,
      old,
      confirmedQuantity,
      total.micros,
      complete: true,
    );
    await access.audit(dbTxn, 'valuation_reconciled', entityId: id.value);
  });

  Future<Page<InventoryProduct, CatalogCursor>> page(
    CatalogFilter filter,
    CatalogCursor? after,
  ) => _read(
    (db) => db.transaction((dbTxn) async {
      await validateSelectionOn(
        dbTxn,
        filter.selection,
        database.schemaVersion,
      );
      final query = catalogQuery(filter, after, 50);
      final rows = await dbTxn.rawQuery(query.sql, query.arguments);
      final selected = rows.take(50).toList();
      if (selected.isEmpty) {
        return Page(items: <InventoryProduct>[], nextCursor: null);
      }
      final ids = selected.map((r) => r['id']).toList();
      final full = await dbTxn.rawQuery('''SELECT p.*,c.name AS category_name
      FROM products p LEFT JOIN categories c ON c.id=p.category_id
      WHERE p.id IN(${List.filled(ids.length, '?').join(',')})''', ids);
      final byId = {for (final row in full) row['id']: row};
      final zone =
          (await dbTxn.query(
                'store_settings',
                columns: ['time_zone'],
              )).single['time_zone']
              as String;
      final items = await warehouseProductsOn(
        dbTxn,
        [for (final id in ids) byId[id]!],
        access.clock.today(zone).iso,
        reserveStock: database.schemaVersion >= 47,
      );
      return Page(
        items: items,
        nextCursor: rows.length > 50
            ? CatalogCursor(
                normalizedName: selected.last['normalized_name'] as String,
                id: EntityId(selected.last['id'] as String),
                filter: filter,
              )
            : null,
      );
    }, exclusive: false),
  );

  Future<bool> expiryTrackingVisible() =>
      database.read((db) async => (await SettingsService.policyOn(db)).expiry);

  /// Warehouse ranking/filtering and DTO enrichment share one SQL snapshot.
  /// Context-bound cursors reject changes instead of appending a reordered page.
  Future<Page<InventoryProduct, WarehouseCursor>> warehousePage(
    WarehouseFilter filter,
    WarehouseCursor? after, {
    int pageSize = 50,
    bool adaptiveSearch = false,
    bool suggestions = false,
    bool rankLiveSuggestions = false,
    int? typoLimit,
  }) => _read(
    (db) => db.transaction((dbTxn) async {
      await validateSelectionOn(
        dbTxn,
        filter.selection,
        database.schemaVersion,
      );
      final filterEpoch = await selectionEpochOn(dbTxn, database.schemaVersion);
      final expiryAware =
          database.schemaVersion >= Schema.expiryHandlingVersion;
      final context = (await dbTxn.rawQuery(
        '''SELECT s.time_zone,v.catalogue_epoch,v.sale_epoch
        ${expiryAware ? ',f.expiry_visible,f.revision AS expiry_revision,a.expiry_warning_days' : ''}
        FROM store_settings s CROSS JOIN cashier_search_versions v
        ${expiryAware ? 'CROSS JOIN store_feature_policy f LEFT JOIN m5_store a ON a.id=1' : ''}
        WHERE s.id=1 AND v.id=1''',
      )).single;
      final expiryVisible = !expiryAware || context['expiry_visible'] == 1;
      final expiryDays = expiryAware
          ? context['expiry_warning_days'] as int? ?? defaultExpiryWarningDays
          : null;
      final expiryRevision = context['expiry_revision'] as int? ?? 0;
      if (!expiryVisible && filter.stock.needsExpiry) {
        throw const AppError('m574TrackingDisabled');
      }
      final zone = context['time_zone'] as String,
          day = access.clock.today(zone).iso,
          epoch = context['catalogue_epoch'] as int,
          generation = database.generation;
      if (after != null &&
          (after.filter != filter ||
              after.filterEpoch != filterEpoch ||
              after.expiryRevision != expiryRevision ||
              after.day != day ||
              after.zone != zone ||
              after.catalogueEpoch != epoch ||
              after.generation != generation)) {
        throw const AppError('m53WarehouseChanged');
      }
      var cacheRevision = 0;
      if (!suggestions && filter.sort == WarehouseSort.popularity) {
        final now = access.clock.milliseconds;
        final saleEpoch = context['sale_epoch'] as int;
        var window = await ProductPopularityStore.window(dbTxn);
        final fresh = ProductPopularityStore.fresh(window, now, saleEpoch);
        if (after != null &&
            (!fresh || after.cacheRevision != window['cache_revision'])) {
          throw const AppError('m53WarehouseChanged');
        }
        if (!fresh) {
          window = await ProductPopularityStore.rebuild(
            dbTxn,
            now,
            saleEpoch,
            schema: database.schemaVersion,
          );
        }
        cacheRevision = window['cache_revision'] as int;
      }
      // Live suggestions are a single top-K, never an explicit-sort page.
      if (suggestions && after != null) {
        throw const AppError('m53WarehouseChanged');
      }
      final managedSuggestions =
          database.schemaVersion >= Schema.warehouseManagedVersion &&
          suggestions &&
          adaptiveSearch &&
          rankLiveSuggestions &&
          RegExp(r'^[a-z]$').hasMatch(normalizeName(filter.rawQuery));
      final query = warehouseQuery(
        filter,
        after,
        day,
        pageSize,
        useSupplierLinks: database.schemaVersion >= 46,
        reserveStock: database.schemaVersion >= 47,
        adaptiveSearch: adaptiveSearch,
        suggestions: suggestions,
        managedSuggestions: managedSuggestions,
        expiryVisible: expiryVisible,
        expiryDays: expiryDays,
        hasManagedTime:
            database.schemaVersion >= Schema.warehouseManagedVersion,
        structuredSize: database.schemaVersion >= 56,
        groupMetadata: database.schemaVersion >= 58,
        groupAliases: database.schemaVersion >= 60,
        includeUnits: database.schemaVersion >= 68,
        typoLimit: typoLimit ?? (suggestions ? 160 : 600),
      );
      final rows = await dbTxn.rawQuery(query.sql, query.arguments);
      final selected = rows.take(pageSize).toList();
      final items = await warehouseProductsOn(
        dbTxn,
        selected,
        day,
        reserveStock: database.schemaVersion >= 47,
        expiryVisible: expiryVisible,
        expiryDays: expiryDays ?? defaultExpiryWarningDays,
        groupChoices: suggestions && database.schemaVersion >= 60,
      );
      if (access.clock.today(zone).iso != day ||
          database.generation != generation) {
        throw const AppError('m53WarehouseChanged');
      }
      return Page(
        items: items,
        nextCursor: !suggestions && rows.length > pageSize
            ? WarehouseCursor(
                filter: filter,
                day: day,
                zone: zone,
                generation: generation,
                catalogueEpoch: epoch,
                cacheRevision: cacheRevision,
                filterEpoch: filterEpoch,
                expiryRevision: expiryRevision,
                sortValues: [
                  for (final column in warehouseSortColumns(filter.sort))
                    selected.last[column]!,
                ],
                id: EntityId(selected.last['id'] as String),
              )
            : null,
      );
    }, exclusive: false),
  );

  Future<CurrencyPolicy> warehouseCurrency() => _read((db) async {
    final value = await _currency(db);
    return CurrencyPolicy.forCode(value['currency_code'] as String);
  });

  Future<InventoryProduct> detail(EntityId id) async {
    access.requireAccess(capability: ManagementCapability.inventory);
    return _read((db) => _detail(db, id));
  }

  /// Read-only purchase suggestion, scoped by literal product and optional
  /// transaction supplier. Hidden-cost UI can leave it unused; no price, stock,
  /// receipt or draft is written merely by opening the receiving form.
  Future<PurchaseCostHint> purchaseCostHint(
    EntityId id, {
    EntityId? supplierId,
  }) => _read(
    (db) => db.transaction(
      (dbTxn) async => PurchaseCostHints.readOn(
        dbTxn,
        await _product(dbTxn, id),
        supplierId: supplierId,
      ),
      exclusive: false,
    ),
  );

  /// The scanner and typed code share literal lookup. No integer conversion,
  /// URL execution, fuzzy match or placeholder product is performed.
  Future<InventoryProduct?> lookupCode(String value) => _read((db) async {
    final code = value.trim();
    if (code.isEmpty || code.length > 256) {
      throw const AppError('m53CameraInvalidCode');
    }
    final rows = await ProductCodeResolver.lookup(
      db,
      code,
      includeUnits: database.schemaVersion >= 68,
    );
    if (rows.isEmpty) return null;
    if (rows.length != 1) throw const AppError('m3AmbiguousCode');
    return _detail(db, EntityId(rows.single['id'] as String));
  });

  Future<InventoryProduct> _detail(DatabaseExecutor db, EntityId id) async {
    final row = await _product(db, id, active: false);
    final zone =
        (await db.query(
              'store_settings',
              columns: ['time_zone'],
            )).single['time_zone']
            as String;
    final today = access.clock.today(zone).iso;
    final details = Map<String, Object?>.of(row);
    final units = database.schemaVersion >= 68
        ? List<ProductUnit>.of(
            (await db.query(
              'product_units',
              where: 'product_id=?',
              whereArgs: [id.value],
              orderBy: 'legacy DESC, active DESC, label COLLATE BINARY, id',
            )).map(ProductUnit.fromRow),
          )
        : const <ProductUnit>[];
    details['aliases'] = (await db.query(
      'product_aliases',
      columns: ['normalized_alias'],
      where: 'product_id=?',
      whereArgs: [id.value],
    )).map((alias) => alias['normalized_alias']).join(', ');
    if (row['category_id'] != null) {
      details['category_name'] = (await db.query(
        'categories',
        columns: ['name'],
        where: 'id=?',
        whereArgs: [row['category_id']],
      )).firstOrNull?['name'];
    }
    if (row['master_supplier_id'] != null) {
      details['master_supplier_name'] = (await db.query(
        'suppliers',
        columns: ['name'],
        where: 'id=?',
        whereArgs: [row['master_supplier_id']],
      )).firstOrNull?['name'];
    }
    if (database.schemaVersion >= 46) {
      final suppliers = await db.rawQuery(
        '''SELECT s.id,s.name,s.is_deleted FROM product_suppliers ps
        JOIN suppliers s ON s.id=ps.supplier_id WHERE ps.product_id=?
        ORDER BY s.normalized_name COLLATE BINARY,s.id COLLATE BINARY''',
        [id.value],
      );
      details['supplier_links'] = List<MasterRecord>.unmodifiable(
        suppliers.map(
          (s) => MasterRecord(
            id: EntityId(s['id'] as String),
            name: s['name'] as String,
            isDeleted: s['is_deleted'] == 1,
          ),
        ),
      );
    }
    return (await warehouseProductsOn(
      db,
      [details],
      today,
      reserveStock: database.schemaVersion >= 47,
      expiryVisible:
          database.schemaVersion < Schema.expiryHandlingVersion ||
          (await SettingsService.policyOn(db)).expiry,
      expiryDays: database.schemaVersion < Schema.expiryHandlingVersion
          ? defaultExpiryWarningDays
          : (await expiryPreferencesOn(db)).days,
      unitsByProduct: {id.value: units},
    )).single;
  }

  Future<Page<StockBatch, BatchCursor>> batches(
    EntityId id, {
    BatchCursor? after,
  }) async {
    access.requireAccess(capability: ManagementCapability.inventory);
    if (after != null && after.productId != id) {
      throw const AppError('batchListChangedReload');
    }
    return _read((db) async {
      final rows = await db.query(
        'stock_batches',
        where:
            'product_id=? AND remaining_quantity>0 ${after == null ? '' : 'AND (received_at,id)<(?,?)'}',
        whereArgs: [
          id.value,
          if (after != null) ...[after.receivedAt, after.id.value],
        ],
        orderBy: 'received_at DESC, id DESC',
        limit: 51,
      );
      final items = rows
          .take(50)
          .map(
            (row) => StockBatch(
              id: EntityId(row['id'] as String),
              remaining: row['remaining_quantity'] as int,
              receivedAt: row['received_at'] as int,
              expiry: row['expiry_date'] == null
                  ? null
                  : CalendarDate(row['expiry_date'] as String),
            ),
          )
          .toList();
      return Page(
        items: items,
        nextCursor: rows.length > 50
            ? BatchCursor(id, items.last.receivedAt, items.last.id)
            : null,
      );
    });
  }

  Future<EntityId?> latestReceipt(EntityId id) async {
    access.requireAccess(capability: ManagementCapability.inventory);
    return _read((db) async {
      final product = await _product(db, id);
      final rows = await db.query(
        'inventory_operations',
        columns: ['stock_receipt_id', 'kind'],
        where: 'product_id=? AND stock_revision_after=?',
        whereArgs: [id.value, product['stock_revision']],
        limit: 1,
      );
      return rows.isNotEmpty &&
              ['initial', 'receipt'].contains(rows.single['kind'])
          ? EntityId(rows.single['stock_receipt_id'] as String)
          : null;
    });
  }

  Future<EntityId> saveMaster(
    MasterKind kind,
    String name, {
    String? contact,
    EntityId? id,
    String? email,
    String? website,
  }) => _write(
    (dbTxn) => _saveMasterOn(
      dbTxn,
      kind,
      name,
      contact: contact,
      id: id,
      email: email,
      website: website,
    ),
  );

  Future<EntityId> _saveMasterOn(
    Transaction dbTxn,
    MasterKind kind,
    String name, {
    String? contact,
    EntityId? id,
    EntityId? creationId,
    String? email,
    String? website,
  }) async {
    if (name.trim().isEmpty) throw const AppError('nameIsRequired');
    final target = id ?? creationId ?? _ids.next();
    String? normalizedContact, normalizedEmail, normalizedWebsite;
    if (kind == MasterKind.supplier) {
      final region = database.schemaVersion >= 14
          ? (await dbTxn.query('store_settings')).single['phone_region']
                as String
          : 'ID';
      normalizedContact = ContactValidation.phone(contact, region: region);
      normalizedEmail = ContactValidation.email(email);
      normalizedWebsite = ContactValidation.website(website);
    }
    if (kind == MasterKind.shelf) {
      if (name.trim().runes.length > 80) {
        throw const AppError('m51AttributesInvalid');
      }
      final duplicate = await dbTxn.query(
        'shelves',
        columns: ['id'],
        where: 'normalized_name=? ${id == null ? '' : 'AND id<>?'}',
        whereArgs: [normalizeName(name), ?id?.value],
        limit: 1,
      );
      if (duplicate.isNotEmpty) throw const AppError('m52ShelfDuplicate');
    }
    final values = {
      'name': name.trim(),
      'normalized_name': normalizeName(name),
      if (kind == MasterKind.supplier) 'contact_number': normalizedContact,
      if (kind == MasterKind.supplier && database.schemaVersion >= 14) ...{
        'email': normalizedEmail,
        'website': normalizedWebsite,
      },
    };
    if (id == null) {
      await dbTxn.insert(kind.table, {
        'id': target.value,
        ...values,
        'created_at': access.clock.milliseconds,
      });
    } else {
      final changed = await dbTxn.update(
        kind.table,
        values,
        where: 'id=? AND is_deleted=0',
        whereArgs: [id.value],
      );
      if (changed != 1) {
        throw const AppError('recordUnavailableReload');
      }
      if (kind == MasterKind.shelf) {
        // Only current labels follow a rename. Immutable sale snapshots retain
        // their original shelf text and legacy unmatched labels remain intact.
        await dbTxn.rawUpdate(
          'UPDATE products SET shelf_location=?,revision=revision+1,updated_at=? WHERE shelf_id=?',
          [name.trim(), access.clock.milliseconds, target.value],
        );
      }
    }
    await access.audit(dbTxn, 'master_saved', entityId: target.value);
    return target;
  }

  Future<void> archiveMaster(
    MasterKind kind,
    EntityId id, {
    bool restore = false,
  }) => _write((dbTxn) async {
    if (kind == MasterKind.category &&
        !restore &&
        (await dbTxn.query(
          'products',
          columns: ['id'],
          where: 'category_id=?',
          whereArgs: [id.value],
          limit: 1,
        )).isNotEmpty) {
      throw const AppError('categoryStillUsed');
    }
    final changed = await dbTxn.update(
      kind.table,
      {'is_deleted': restore ? 0 : 1},
      where: 'id=?',
      whereArgs: [id.value],
    );
    if (changed != 1) throw const AppError('recordNotFound');
    await access.audit(
      dbTxn,
      restore ? 'master_restored' : 'master_archived',
      entityId: id.value,
    );
  });

  /// Append-only inventory/price history is a bounded keyset list, not a report.
  Future<Page<ChangeRecord, ChangeCursor>> history(
    EntityId id,
    ChangeKind kind,
    ChangeCursor? after,
  ) async {
    access.requireAccess(capability: ManagementCapability.inventory);
    if (after != null && (after.productId != id || after.kind != kind)) {
      throw const AppError('historyFilterChangedReload');
    }
    return _read((db) async {
      final table = switch (kind) {
        ChangeKind.stock => 'stock_history',
        ChangeKind.price => 'price_history',
        ChangeKind.valuation => 'valuation_reconciliations',
        ChangeKind.tracking => 'stock_tracking_changes',
      };
      final zone =
          (await db.query(
                'store_settings',
                columns: ['time_zone'],
              )).single['time_zone']
              as String;
      final rows = kind == ChangeKind.tracking
          ? (database.schemaVersion < 18
                ? <Map<String, Object?>>[]
                : await db.rawQuery(
                    """SELECT t.*,p.currency_code,p.currency_scale FROM stock_tracking_changes t
          JOIN products p ON p.id=t.product_id WHERE t.product_id=?
          ${after == null ? '' : 'AND (t.created_at,t.id)<(?,?)'}
          ORDER BY t.created_at DESC,t.id COLLATE BINARY DESC LIMIT 51""",
                    [
                      id.value,
                      if (after != null) ...[after.createdAt, after.id.value],
                    ],
                  ))
          : kind == ChangeKind.valuation
          ? (database.schemaVersion < 17
                ? <Map<String, Object?>>[]
                : await db.rawQuery(
                    """SELECT v.*,p.currency_code,p.currency_scale FROM valuation_reconciliations v
          JOIN products p ON p.id=v.product_id WHERE v.product_id=?
          ${after == null ? '' : 'AND (v.created_at,v.id)<(?,?)'}
          ORDER BY v.created_at DESC,v.id COLLATE BINARY DESC LIMIT 51""",
                    [
                      id.value,
                      if (after != null) ...[after.createdAt, after.id.value],
                    ],
                  ))
          : kind == ChangeKind.stock &&
                database.schemaVersion >= businessIntegrityVersion
          ? await db.rawQuery(
              '''
              SELECT h.*,EXISTS(SELECT 1 FROM finance_stock_review_source s
                WHERE s.id=h.inventory_operation_id AND s.delta<>0) AS can_review_cause
              FROM stock_history h WHERE h.product_id=?
              ${after == null ? '' : 'AND (h.created_at,h.id)<(?,?)'}
              ORDER BY h.created_at DESC,h.id COLLATE BINARY DESC LIMIT 51''',
              [
                id.value,
                if (after != null) ...[after.createdAt, after.id.value],
              ],
            )
          : await db.query(
              table,
              where:
                  'product_id=? ${after == null ? '' : 'AND (created_at,id)<(?,?)'}',
              whereArgs: [
                id.value,
                if (after != null) ...[after.createdAt, after.id.value],
              ],
              orderBy: 'created_at DESC,id DESC',
              limit: 51,
            );
      final enriched = <Map<String, Object?>>[];
      for (final row in rows) {
        final receipt = row['stock_receipt_id'];
        final detail = kind == ChangeKind.stock && receipt != null
            ? await db.query(
                'stock_receipt_items',
                where: 'stock_receipt_id=? AND product_id=?',
                whereArgs: [receipt, id.value],
                limit: 1,
              )
            : <Map<String, Object?>>[];
        enriched.add({
          ...row,
          if (detail.isNotEmpty) 'receipt_input': detail.single,
        });
      }
      access.requireAccess(capability: ManagementCapability.inventory);
      final records = enriched
          .take(50)
          .map(
            (row) => ChangeRecord(
              row,
              localTime: access.clock.displayTime(
                row['created_at'] as int,
                zone,
              ),
            ),
          )
          .toList();
      return Page(
        items: records,
        nextCursor: rows.length > 50
            ? ChangeCursor(
                id,
                kind,
                records.last.row['created_at'] as int,
                EntityId(records.last.row['id'] as String),
              )
            : null,
      );
    });
  }

  Future<Page<MasterRecord, MasterCursor>> masterPage(
    MasterKind kind,
    String prefix,
    MasterCursor? after, {
    bool isDeleted = false,
    int pageSize = 50,
  }) async {
    access.requireAccess(capability: ManagementCapability.inventory);
    validatePageSize(pageSize);
    prefix = normalizeName(prefix);
    if (after != null &&
        (after.kind != kind ||
            after.prefix != prefix ||
            after.isDeleted != isDeleted)) {
      throw const AppError('filterChangedReloadList');
    }
    final queryPrefix = prefix;
    final end = prefixEnd(queryPrefix);
    return _read((db) async {
      final rows = await db.rawQuery(
        '''SELECT * FROM ${kind.table} WHERE is_deleted=?
        AND normalized_name>=? ${end == null ? '' : 'AND normalized_name<?'}
        ${after == null ? '' : 'AND (normalized_name,id)>(?,?)'}
        ORDER BY normalized_name COLLATE BINARY, id COLLATE BINARY LIMIT ?''',
        [
          isDeleted ? 1 : 0,
          queryPrefix,
          ?end,
          if (after != null) ...[after.name, after.id.value],
          pageSize + 1,
        ],
      );
      final records = rows
          .take(pageSize)
          .map(
            (row) => MasterRecord(
              id: EntityId(row['id'] as String),
              name: row['name'] as String,
              contact: row['contact_number'] as String?,
              isDeleted: row['is_deleted'] == 1,
              email: row['email'] as String?,
              website: row['website'] as String?,
            ),
          )
          .toList();
      return Page(
        items: records,
        nextCursor: rows.length > pageSize
            ? MasterCursor(
                normalizeName(records.last.name),
                records.last.id,
                kind,
                queryPrefix,
                isDeleted,
              )
            : null,
      );
    });
  }
}
