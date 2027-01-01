import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/pagination/page.dart';
import '../../../data/database/schema.dart';
import '../../../data/repositories/adaptive_product_query.dart';
import '../../../data/repositories/deep_catalog_query.dart';
import '../../../data/repositories/deep_catalog_stages.dart';
import '../../../data/repositories/product_selection_queries.dart';
import '../../../data/repositories/query_support.dart';
import '../../catalog/domain/deep_search.dart';
import '../../catalog/domain/product_selection_filter.dart';
import '../domain/inventory_models.dart';
import '../domain/warehouse_filter.dart';
import '../../management/domain/management_role.dart';
import 'inventory_service.dart';
import 'warehouse_query.dart';

typedef DeepWarehousePosition = ({
  int rank,
  int hint,
  String normalizedName,
  EntityId id,
});

/// An authorized warehouse adapter never exposes cashier or financial actions.
extension DeepWarehousePositionJson on DeepWarehousePosition {
  List<Object> toJson() => [rank, hint, normalizedName, id.value];
}

DeepWarehousePosition? deepWarehousePosition(Object? data) {
  if (data == null) return null;
  if (data is! List ||
      data.length != 4 ||
      data[0] is! int ||
      data[1] is! int ||
      data[2] is! String ||
      (data[2] as String).length > 250 ||
      data[3] is! String) {
    throw const AppError('m53WarehouseChanged');
  }
  return (
    rank: data[0] as int,
    hint: data[1] as int,
    normalizedName: data[2] as String,
    id: EntityId(data[3] as String),
  );
}

Future<void> validateDeepWarehouse(
  DatabaseExecutor db,
  int schema,
  DeepSearchRequest request,
) async {
  if (schema < 60) throw const AppError('m58SearchVersion');
  await validateSelectionOn(db, request.selection, schema);
  if (request.groupId case final group?) {
    final rows = await db.query(
      'product_groups',
      columns: ['id'],
      where: 'id=? AND archived=0',
      whereArgs: [group.value],
      limit: 1,
    );
    if (rows.isEmpty) throw const AppError('m581GroupUnavailable');
  }
}

Future<Page<InventoryProduct, DeepWarehousePosition>> deepWarehouseOn(
  DatabaseExecutor db,
  DeepSearchRequest request,
  String day, {
  DeepWarehousePosition? after,
  bool archived = false,
  SqlQuery? allowedProducts,
  int limit = 24,
  bool includeUnits = false,
  bool? managedDescending,
}) async {
  validatePageSize(limit);
  final query = DeepCatalogQuery(
    request,
    archived: archived,
    groupAliases: true,
    allowedProducts: allowedProducts,
    unitContext: includeUnits ? UnitSearchContext.purchase : null,
  ).matches();
  // Local explicit management sort reuses the four-part keyset. The LAN
  // adapter never requests it, retaining its relevance/hint position.
  final managed = managedDescending != null;
  final descending = managedDescending == true;
  final projection = managed
      ? '''
    CASE WHEN last_warehouse_managed_at IS NULL THEN ${descending ? -1 : 1} ELSE 0 END AS position_rank,
    COALESCE(last_warehouse_managed_at,0) AS rank_hint'''
      : 'deep_relevance AS position_rank,COALESCE(deep_hint,999) AS rank_hint';
  const keys = [
    'position_rank',
    'rank_hint',
    'normalized_name COLLATE BINARY',
    'id COLLATE BINARY',
  ];
  final order = keys.map((key) => descending ? '$key DESC' : key).join(',');
  final rows = await db.rawQuery(
    '''
    ${query.sql},warehouse_order AS (
      SELECT *,$projection FROM deep_matches
    )
    SELECT * FROM warehouse_order
    ${after == null ? '' : "WHERE (${keys.join(',')})${descending ? '<' : '>'}(?,?,?,?)"}
    ORDER BY $order LIMIT ?
  ''',
    [...query.arguments, ...?after?.toJson(), limit + 1],
  );
  final selected = rows.take(limit).toList();
  final items = await warehouseProductsOn(
    db,
    selected,
    day,
    reserveStock: true,
    groupChoices: true,
  );
  final last = selected.lastOrNull;
  return Page(
    items: items,
    nextCursor: rows.length <= limit || last == null
        ? null
        : (
            rank: last['position_rank'] as int,
            hint: last['rank_hint'] as int,
            normalizedName: last['normalized_name'] as String,
            id: EntityId(last['id'] as String),
          ),
  );
}

typedef LocalWarehouseCursor = ({
  DeepWarehousePosition position,
  String request,
  WarehouseFilter scope,
  String epoch,
});

extension LocalWarehouseDeepSearch on InventoryService {
  Future<Page<InventoryProduct, LocalWarehouseCursor>> deepPage(
    DeepSearchRequest request,
    WarehouseFilter scope, {
    LocalWarehouseCursor? after,
  }) => database.read((db) async {
    final (day, stamp) = await _deepContext(db, request);
    if (after != null &&
        (after.epoch != stamp ||
            after.request != request.fingerprint ||
            after.scope != scope)) {
      throw const AppError('m53WarehouseChanged');
    }
    final page = await deepWarehouseOn(
      db,
      request,
      day,
      after: after?.position,
      managedDescending:
          scope.sort == WarehouseSort.modified &&
              database.schemaVersion >= Schema.warehouseManagedVersion
          ? scope.descending
          : null,
      archived: scope.isDeleted,
      allowedProducts: _warehouseScope(scope, day),
      includeUnits: database.schemaVersion >= 68,
    );
    await access.authorize(db, capability: ManagementCapability.inventory);
    final cursor = page.nextCursor;
    return Page(
      items: page.items,
      nextCursor: cursor == null
          ? null
          : (
              position: cursor,
              request: request.fingerprint,
              scope: scope,
              epoch: stamp,
            ),
    );
  });

  Future<CatalogFacetPage> deepFacet(
    DeepSearchRequest request,
    WarehouseFilter scope,
    CatalogFacet facet,
    String prefix, {
    CatalogFacetCursor? after,
    void Function()? requireCurrent,
  }) async {
    if (await _stageWarehouse(request, scope, requireCurrent)) {
      final pages = await _warehouseStages(
        request,
        requireCurrent,
      ).facets([facet], prefix: prefix, after: after);
      return pages[facet]!;
    }
    return database.read((db) async {
      requireCurrent?.call();
      final (day, stamp) = await _deepContext(db, request);
      final page =
          await DeepCatalogQuery(
            request,
            archived: scope.isDeleted,
            groupAliases: true,
            unitContext: database.schemaVersion >= 68
                ? UnitSearchContext.purchase
                : null,
            allowedProducts: _warehouseScope(scope, day),
          ).readFacet(
            db,
            facet,
            prefix: prefix,
            after: after,
            scope: jsonEncode([
              stamp,
              scope.isDeleted,
              scope.categoryId?.value,
              scope.supplierId?.value,
              scope.shelfId?.value,
              scope.stock.name,
            ]),
          );
      await access.authorize(db, capability: ManagementCapability.inventory);
      return page;
    });
  }

  Future<Map<CatalogFacet, CatalogFacetPage>?> deepAutomaticFacets(
    DeepSearchRequest request,
    WarehouseFilter scope,
    void Function() requireCurrent,
  ) async {
    if (request.facets.isNotEmpty ||
        !await _stageWarehouse(request, scope, requireCurrent)) {
      return null;
    }
    return _warehouseStages(
      request,
      requireCurrent,
    ).facets(CatalogFacet.values);
  }

  Future<bool> _stageWarehouse(
    DeepSearchRequest request,
    WarehouseFilter scope,
    void Function()? requireCurrent,
  ) async {
    if (!DeepCatalogStages.enabled(database) ||
        request.groupId != null ||
        scope.isDeleted ||
        _warehouseScope(scope, '') != null) {
      return false;
    }
    return database.read((db) {
      requireCurrent?.call();
      return DeepCatalogStages.hasCatalogue(db, 18000);
    });
  }

  DeepCatalogStages _warehouseStages(
    DeepSearchRequest request,
    void Function()? requireCurrent,
  ) => DeepCatalogStages(
    database,
    DeepCatalogQuery(
      request,
      groupAliases: true,
      unitContext: database.schemaVersion >= 68
          ? UnitSearchContext.purchase
          : null,
    ),
    (db) async {
      requireCurrent?.call();
      await access.authorize(db, capability: ManagementCapability.inventory);
      await validateDeepWarehouse(db, database.schemaVersion, request);
      final context = await DeepCatalogStages.context(db);
      final day = access.clock.today(context.zone).iso;
      requireCurrent?.call();
      return '${database.generation}:${access.generation}:$day:${context.zone}:'
          '${context.membership}:${context.filter}';
    },
    batchSize: 2048,
  );

  Future<(String, String)> _deepContext(
    DatabaseExecutor db,
    DeepSearchRequest request,
  ) async {
    await access.authorize(db, capability: ManagementCapability.inventory);
    await validateDeepWarehouse(db, database.schemaVersion, request);
    final zone =
        (await db.query(
              'store_settings',
              columns: ['time_zone'],
              where: 'id=1',
            )).single['time_zone']
            as String;
    final day = access.clock.today(zone).iso;
    final catalogue = (await db.query(
      'cashier_search_versions',
      columns: ['catalogue_epoch'],
      where: 'id=1',
    )).single['catalogue_epoch'];
    final filters = await selectionEpochOn(db, database.schemaVersion);
    return (
      day,
      '${database.generation}:${access.generation}:$day:$zone:$catalogue:$filters',
    );
  }

  SqlQuery? _warehouseScope(WarehouseFilter filter, String day) {
    if (filter.categoryId == null &&
        filter.supplierId == null &&
        filter.shelfId == null &&
        filter.stock == WarehouseStockFilter.all) {
      return null;
    }
    return warehouseQuery(
      filter.copyWith(namePrefix: '', selection: ProductSelectionFilter.none),
      null,
      day,
      1,
      useSupplierLinks: true,
      reserveStock: true,
      selectionOnly: true,
      hasManagedTime: database.schemaVersion >= Schema.warehouseManagedVersion,
    );
  }
}
