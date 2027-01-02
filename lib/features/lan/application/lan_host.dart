import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../data/database/installation_identity.dart';
import '../../catalog/domain/product_repository.dart';
import '../../settings/application/settings_service.dart';
import '../../inventory/application/inventory_service.dart';
import '../../inventory/domain/receipt_line_input.dart';
import '../../inventory/domain/stock_input.dart';
import '../../management/application/management_service.dart';
import 'lan_transport.dart';
import 'wifi_direct.dart';
import 'lan_host_lifetime.dart';
import '../../catalog/domain/product_selection_filter.dart';
import '../../catalog/application/live_search_schedule.dart';
import '../../../data/repositories/product_selection_queries.dart';
import '../../../data/repositories/deep_catalog_query.dart';
import '../../../data/repositories/adaptive_product_query.dart';
import '../../../data/repositories/product_code_resolver.dart';
import '../../../data/repositories/query_support.dart';
import '../../catalog/domain/deep_search.dart';
import '../../inventory/application/warehouse_deep_search.dart';
import '../../inventory/domain/inventory_models.dart';

/// One optional listener on the owner's chosen interface. Its only business
/// write is the inventory receipt command; local checkout keeps its own gate.
final class LanHost {
  LanHost(
    this.inventory,
    this.access,
    this.platform, {
    @visibleForTesting this.fixtureIdentity,
    @visibleForTesting this.testStage,
    LanHostLifetime? lifetime,
  }) : lifetime = lifetime ?? LanHostLifetime(platform);
  final InventoryService inventory;
  final ManagementService access;
  final KasirPlatform platform;
  final LanHostLifetime lifetime;
  final LanTlsIdentity? fixtureIdentity;
  final Future<void> Function(String, HttpRequest)? testStage;

  HttpServer? _server;
  LanEndpoint? endpoint;
  String? _invitationHash;
  int _invitationDeadline = 0;
  int _requests = 0, _lifecycle = 0;
  bool _starting = false;
  WifiDirectSession? _direct;
  Timer? _pathMonitor;
  String? directOwnerName;
  bool get isDirect => _direct != null;

  Future<LanTlsIdentity> _identity() async {
    if (fixtureIdentity != null) return fixtureIdentity!;
    const alias = 'lan-tls-v1';
    final value = await readLanSecret(platform, alias);
    if (value != null) {
      final json = jsonDecode(value) as LanJson;
      return LanTlsIdentity(json['cert'] as String, json['key'] as String);
    }
    final identity = await compute((_) => LanTlsIdentity.generate(), null);
    await platform.saveSecret(alias, jsonEncode(identity.toJson()));
    return identity;
  }

  static Future<List<String>> addresses() async => [
    for (final interface in await NetworkInterface.list(
      type: InternetAddressType.IPv4,
    ))
      for (final address in interface.addresses)
        if (privateLanAddress(address)) address.address,
  ];

  Future<void> start(
    String address, {
    WifiDirectSession? direct,
    String notificationTitle = 'SkyBee LAN host',
    String notificationText =
        'LAN hosting is active. Open SkyBee to manage the host.',
  }) async {
    if (_starting || _server != null) throw const AppError('m55Unavailable');
    final ip = InternetAddress.tryParse(address);
    if (ip == null ||
        !(fixtureIdentity != null && ip.isLoopback) &&
            (!privateLanAddress(ip) ||
                !(await addresses()).contains(ip.address))) {
      throw const AppError('m55PrivateAddress');
    }
    final path = await direct?.requirePath();
    if (path != null &&
        (path.local != ip || path.owner != ip || !direct!.host)) {
      throw const AppError('m55DirectWrongOwner');
    }
    // Recheck after interface enumeration to serialize concurrent start taps.
    if (_starting || _server != null) throw const AppError('m55Unavailable');
    _starting = true;
    final lifecycle = _lifecycle, session = access.generation;
    final generation = inventory.database.generation;
    HttpServer? opened;
    try {
      final (store, authority) = await inventory.database.transaction((
        db,
      ) async {
        await access.authorize(db);
        await access.requirePinAccessOn(db);
        if (session != access.generation) throw const AppError('m55Access');
        await db.rawInsert(
          'INSERT OR IGNORE INTO m5_store(id,store_id) VALUES(1,?)',
          [const IdGenerator().next().value],
        );
        return (
          (await db.query('m5_store')).single['store_id'] as String,
          await InstallationIdentity.current(db, access.clock.milliseconds),
        );
      });
      final identity = await _identity();
      opened = await HttpServer.bindSecure(
        ip,
        fixtureIdentity == null ? lanPort : 0,
        identity.context(),
        backlog: 16,
      );
      await access.authorizeCurrent();
      if (session != access.generation ||
          lifecycle != _lifecycle ||
          generation != inventory.database.generation) {
        throw const AppError('m55Access');
      }
      await lifetime.start(title: notificationTitle, text: notificationText);
      await access.authorizeCurrent();
      if (session != access.generation ||
          lifecycle != _lifecycle ||
          generation != inventory.database.generation) {
        throw const AppError('m55Access');
      }
      final binding = LanEndpoint(
        address,
        opened.port,
        identity.pin,
        store,
        authority,
      );
      if (path != null && !path.sameLink(await direct!.requirePath())) {
        throw const AppError('m55DirectDisconnected');
      }
      _direct = direct;
      directOwnerName = path?.ownerName;
      endpoint = binding;
      _server = opened;
      opened.idleTimeout = const Duration(seconds: 8);
      opened.listen(
        (request) =>
            unawaited(_handle(request, binding, generation, path, direct)),
        onError: (Object _) {},
      );
      opened = null;
      if (path != null) _monitorPath(binding, direct!, path);
    } finally {
      _starting = false;
      if (opened != null) {
        try {
          await opened.close(force: true);
        } finally {
          await lifetime.stop();
        }
      }
    }
  }

  void _monitorPath(
    LanEndpoint binding,
    WifiDirectSession direct,
    WifiDirectPath path,
  ) {
    _pathMonitor = Timer(const Duration(seconds: 2), () async {
      if (endpoint != binding) return;
      try {
        if (path.sameLink(await direct.requirePath())) {
          if (endpoint == binding) _monitorPath(binding, direct, path);
          return;
        }
      } catch (_) {
        // Loss of the group revokes this listener before any new group can use it.
      }
      if (endpoint == binding) {
        try {
          await close();
        } catch (_) {
          // The listener is already invalidated, even if native cleanup fails.
        }
      }
    });
  }

  /// Called by the composition root before replacing its service graph.
  Future<void> close() async {
    _lifecycle++;
    _invitationHash = null;
    endpoint = null;
    _pathMonitor?.cancel();
    _pathMonitor = null;
    final direct = _direct;
    _direct = null;
    directOwnerName = null;
    final server = _server;
    _server = null;
    try {
      await server?.close(force: true);
    } finally {
      try {
        await lifetime.stop();
      } finally {
        await direct?.close();
      }
    }
  }

  Future<void> stop() async {
    await access.authorizeCurrent();
    await close();
  }

  Future<String> invite() => inventory.database.read((db) async {
    await access.authorize(db);
    final binding = endpoint;
    if (binding == null) throw const AppError('m55Unavailable');
    if (await _device(db, binding) != null) {
      throw const AppError('m55SlotOccupied');
    }
    await _warehouseEpoch(db);
    await access.authorize(db);
    if (endpoint != binding) throw const AppError('m55Unavailable');
    final code = lanSecret();
    _invitationHash = lanHash(code);
    _invitationDeadline = access.clock.elapsedMilliseconds + 120000;
    return [
      'SKYBEE1',
      binding.address,
      binding.port,
      binding.pin,
      binding.store,
      binding.authority,
      code,
    ].join('|');
  });

  /// Owner reconciliation may consult historical journal rows, including
  /// those present in a restored snapshot. An absent row proves nothing.
  Future<String?> reconcile(String operationId) => inventory.database.read((
    db,
  ) async {
    await access.authorize(db);
    final rows = await db.query(
      'lan_receipt_operations',
      where: 'id=?',
      whereArgs: [EntityId(operationId).value],
      limit: 2,
    );
    await access.authorize(db);
    if (rows.length != 1) return null;
    return (rows.single['receipt_id'] ?? rows.single['rejection']) as String?;
  });

  Future<void> revoke() async {
    final binding = endpoint;
    if (binding == null) throw const AppError('m55Unavailable');
    await inventory.database.transaction((db) async {
      await access.authorize(db);
      if (endpoint != binding) throw const AppError('m55Unavailable');
      _invitationHash = null;
      await db.delete(
        'lan_warehouse_devices',
        where: 'authority=?',
        whereArgs: [binding.authority],
      );
      await access.audit(db, 'lan_warehouse_revoked');
      await access.authorize(db);
    });
  }

  Future<void> _handle(
    HttpRequest request,
    LanEndpoint binding,
    int generation,
    WifiDirectPath? path,
    WifiDirectSession? direct,
  ) async {
    final response = request.response;
    final peer = request.connectionInfo?.remoteAddress;
    if (peer == null ||
        !(privateLanAddress(peer) ||
            fixtureIdentity != null && peer.isLoopback) ||
        path != null && !path.contains(peer) ||
        request.method != 'POST' ||
        request.contentLength < 1 ||
        request.contentLength > lanRequestLimit ||
        _requests >= 8) {
      response.statusCode = HttpStatus.badRequest;
      await response.close().catchError((Object _) {});
      return;
    }
    _requests++;
    try {
      response.headers.contentType = ContentType.json;
      response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
      response.persistentConnection = false;
      final body = await readLanJson(request, lanRequestLimit);
      if (path != null && !path.sameLink(await direct!.requirePath())) {
        throw const AppError('m55DirectDisconnected');
      }
      if (body['authority'] != binding.authority ||
          body['store'] != binding.store) {
        throw const AppError('m55GenerationChanged');
      }
      final token = body['token'];
      if (!isLanSecret(token)) throw const AppError('m55Access');
      final tokenHash = lanHash(token as String);
      final result = switch (request.uri.path) {
        '/v1/pair' => await _pair(body['code'], tokenHash, binding, generation),
        '/v1/catalog' => await _catalog(body, tokenHash, binding, generation),
        '/v1/catalog-deep' => await _deepCatalog(
          body,
          tokenHash,
          binding,
          generation,
        ),
        '/v1/filter-masters' => await _filterMasters(
          body,
          tokenHash,
          binding,
          generation,
        ),
        '/v1/receipt-status' => await _receiptStatus(
          body,
          tokenHash,
          binding,
          generation,
        ),
        '/v1/receipt' => await _submit(
          body,
          tokenHash,
          binding,
          generation,
          request,
        ),
        _ => throw const AppError('m55Access'),
      };
      if (testStage != null) await testStage!('beforeResponse', request);
      response.write(jsonEncode(result));
    } catch (error) {
      try {
        response.write(
          jsonEncode({
            'error': error is AppError ? error.message : 'm55Unavailable',
          }),
        );
      } catch (_) {
        // A lost response does not change a committed operation.
      }
    } finally {
      _requests--;
      await response.close().catchError((Object _) {});
    }
  }

  Future<Map<String, Object?>?> _device(
    DatabaseExecutor db,
    LanEndpoint binding,
  ) async => (await db.query(
    'lan_warehouse_devices',
    where: 'authority=?',
    whereArgs: [binding.authority],
  )).firstOrNull;

  Future<void> _requireBinding(
    DatabaseExecutor db,
    LanEndpoint binding,
    int generation,
  ) async {
    if (endpoint != binding ||
        generation != inventory.database.generation ||
        (await db.query('active_installation')).single['installation_id'] !=
            binding.authority ||
        (await db.query('m5_store')).single['store_id'] != binding.store ||
        endpoint != binding) {
      throw const AppError('m55GenerationChanged');
    }
  }

  Future<String> _warehouseEpoch(DatabaseExecutor db) async {
    try {
      return await access.warehouseDeviceEpochOn(db);
    } on AppError {
      throw const AppError('m55Access');
    }
  }

  Future<String> _authorize(
    DatabaseExecutor db,
    String tokenHash,
    LanEndpoint binding,
    int generation,
  ) async {
    await _requireBinding(db, binding, generation);
    final device = await _device(db, binding);
    if (device == null ||
        !lanEquals(device['token_hash'] as String, tokenHash) ||
        device['access_epoch'] != await _warehouseEpoch(db) ||
        endpoint != binding) {
      throw const AppError('m55Access');
    }
    return device['device_id'] as String;
  }

  Future<LanJson> _pair(
    Object? code,
    String tokenHash,
    LanEndpoint binding,
    int generation,
  ) => inventory.database.transaction((db) async {
    await _requireBinding(db, binding, generation);
    if (!isLanSecret(code)) throw const AppError('m55Access');
    final epoch = await _warehouseEpoch(db);
    final hash = lanHash(code as String);
    final device = await _device(db, binding);
    if (device != null) {
      if (!lanEquals(device['token_hash'] as String, tokenHash) ||
          device['access_epoch'] != epoch) {
        throw const AppError('m55Access');
      }
      // Proof of the same installed token resolves a lost pairing response.
      return {'paired': true};
    }
    final invitation = _invitationHash;
    if (invitation == null ||
        !lanEquals(invitation, hash) ||
        access.clock.elapsedMilliseconds >= _invitationDeadline) {
      throw const AppError('m55Access');
    }
    await db.insert('lan_warehouse_devices', {
      'authority': binding.authority,
      'device_id': const IdGenerator().next().value,
      'token_hash': tokenHash,
      'access_epoch': epoch,
    });
    await access.audit(
      db,
      'lan_warehouse_paired',
      asRole: ManagementRole.owner,
    );
    await _requireBinding(db, binding, generation);
    // Keep the invitation until commit is known. A second token is blocked by
    // the durable slot, and revocation clears the invitation under the lease.
    return {'paired': true};
  }, expectedGeneration: generation);

  bool _suggestionActive = false;
  final _searchPerformance = SearchPerformance();

  Future<LanJson> _catalog(
    LanJson body,
    String tokenHash,
    LanEndpoint binding,
    int generation,
  ) async {
    final mode = body['search'];
    if (mode != null && mode != 'catalogue1' && mode != 'suggestion1') {
      throw const AppError('m58SearchVersion');
    }
    final suggestions = mode == 'suggestion1';
    if (suggestions && (_suggestionActive || _requests > 2)) {
      throw const AppError('m58SearchLater');
    }
    if (suggestions) _suggestionActive = true;
    final watch = Stopwatch()..start();
    try {
      return await _catalogOn(
        body,
        tokenHash,
        binding,
        generation,
        adaptive: mode != null,
        suggestions: suggestions,
      );
    } finally {
      if (suggestions) {
        _suggestionActive = false;
        _searchPerformance.observe(watch.elapsed);
      }
    }
  }

  Future<LanJson> _catalogOn(
    LanJson body,
    String tokenHash,
    LanEndpoint binding,
    int generation, {
    required bool adaptive,
    required bool suggestions,
  }) => inventory.database.read((db) async {
    await _authorize(db, tokenHash, binding, generation);
    final query = body['query'] as String;
    if (query.length > 200) throw const FormatException();
    final settings = (await db.query('store_settings')).single;
    final zone = settings['time_zone'] as String;
    final day = access.clock.today(zone).iso;
    final catalogue = (await db.query(
      'cashier_search_versions',
    )).single['catalogue_epoch'];
    final selection = ProductSelectionFilter.fromJson(
      body['filter'] as LanJson?,
    );
    await validateSelectionOn(db, selection, inventory.database.schemaVersion);
    final filterEpoch = await selectionEpochOn(
      db,
      inventory.database.schemaVersion,
    );
    final revision =
        '${adaptive ? 'm58:' : ''}${jsonEncode([catalogue, day, filterEpoch, normalizeName(query), selection.toJson(), if (adaptive) query])}';
    final filter = CatalogFilter(namePrefix: query, selection: selection);
    final cursor = body['after'] as List<dynamic>?;
    if (cursor != null &&
        (suggestions || cursor.length != 2 || body['revision'] != revision)) {
      throw const AppError('m53WarehouseChanged');
    }
    final page = await inventory.lanCatalogOn(
      db,
      filter,
      cursor == null
          ? null
          : CatalogCursor(
              filter: filter,
              normalizedName: cursor[0] as String,
              id: EntityId(cursor[1] as String),
            ),
      day,
      adaptiveQuery: adaptive ? query : null,
      suggestions: suggestions,
      typoLimit: suggestions ? _searchPerformance.typoLimit : null,
    );
    final unitsCapability =
        inventory.database.schemaVersion >= 68 && body['unitsVersion'] == 1;
    final products = await _catalogProducts(db, page.items, unitsCapability);
    await _authorize(db, tokenHash, binding, generation);
    return {
      'currency': settings['currency_code'],
      'zone': zone,
      'revision': revision,
      'selectionVersion': inventory.database.schemaVersion >= 56 ? 1 : 0,
      'searchVersion': 1,
      'deepSearchVersion': inventory.database.schemaVersion >= 60 ? 1 : 0,
      'exactCatalogCodeVersion': inventory.database.schemaVersion >= 60 ? 1 : 0,
      'unitsVersion': unitsCapability ? 1 : 0,
      'after': page.nextCursor == null
          ? null
          : [page.nextCursor!.normalizedName, page.nextCursor!.id.value],
      'products': products,
    };
  });

  LanJson _catalogProduct(InventoryProduct product, bool expiryVisible) => {
    'id': product.id.value,
    'name': product.displayName,
    if (product.groupWithAlternatives case final group?) 'group': group.value,
    'sku': product.sku,
    'revision': product.revision,
    'stockRevision': product.stockRevision,
    'quantity': product.quantity,
    'free': product.saleable,
    'tracked': product.stockTracked,
    'expiryAllowed': expiryVisible && product.expiryEnabled,
    'price': product.priceMinor,
    'packSize': product.packSize,
    'packLabel': product.packLabel,
  };

  Future<List<LanJson>> _catalogProducts(
    DatabaseExecutor db,
    List<InventoryProduct> items,
    bool includeUnits, {
    String? matchedUnit,
  }) async {
    if (items.isEmpty) return const [];
    final expiryVisible = (await SettingsService.policyOn(db)).expiry;
    if (!includeUnits) {
      return items.map((item) => _catalogProduct(item, expiryVisible)).toList();
    }
    final marks = List.filled(items.length, '?').join(',');
    final rows = await db.rawQuery(
      '''SELECT u.id,u.product_id,u.label,u.factor,u.revision
       FROM product_units u JOIN store_feature_policy f ON f.id=1 AND f.packaging_visible=1
       WHERE u.product_id IN($marks) AND u.active=1 AND u.purchase_enabled=1 AND u.legacy=0
       ORDER BY u.label COLLATE BINARY,u.id COLLATE BINARY''',
      [for (final product in items) product.id.value],
    );
    if (matchedUnit != null && !rows.any((row) => row['id'] == matchedUnit)) {
      throw const AppError('m511UnitUnavailable');
    }
    final byProduct = <Object?, List<LanJson>>{};
    for (final row in rows) {
      byProduct.putIfAbsent(row['product_id'], () => []).add({
        'id': row['id'],
        'label': row['label'],
        'factor': row['factor'],
        'revision': row['revision'],
      });
    }
    return [
      for (final product in items)
        {
          ..._catalogProduct(product, expiryVisible),
          'baseUnit': product.baseUnit,
          'units': byProduct[product.id.value] ?? const <LanJson>[],
          'matchedUnit': ?matchedUnit,
        },
    ];
  }

  Future<LanJson> _deepCatalog(
    LanJson body,
    String tokenHash,
    LanEndpoint binding,
    int generation,
  ) async {
    if (body['version'] != 1 || inventory.database.schemaVersion < 60) {
      throw const AppError('m58SearchVersion');
    }
    if (_suggestionActive || _requests > 2) {
      throw const AppError('m58SearchLater');
    }
    _suggestionActive = true;
    try {
      return await inventory.database.read((db) async {
        final device = await _authorize(db, tokenHash, binding, generation);
        final source = DeepSearchRequest.fromJson(body['request'] as LanJson);
        final budget = _searchPerformance.typoLimit;
        final request = DeepSearchRequest(
          query: source.query,
          groupId: source.groupId,
          rankingHint: source.rankingHint,
          selection: source.selection,
          facets: source.facets,
          typoBudget: source.typoBudget < budget ? source.typoBudget : budget,
        );
        await validateDeepWarehouse(
          db,
          inventory.database.schemaVersion,
          request,
        );
        final zone =
            (await db.query(
                  'store_settings',
                  where: 'id=1',
                )).single['time_zone']
                as String;
        final day = access.clock.today(zone).iso;
        final schema = inventory.database.schemaVersion;
        final unitsCapability = schema >= 68 && body['unitsVersion'] == 1;
        final catalogue = (await db.query(
          'cashier_search_versions',
          columns: ['catalogue_epoch'],
          where: 'id=1',
        )).single['catalogue_epoch'];
        final revision = lanHash(
          jsonEncode([
            'deep1',
            device,
            binding.store,
            generation,
            day,
            zone,
            catalogue,
            await selectionEpochOn(db, schema),
            await _warehouseEpoch(db),
            request.fingerprint,
          ]),
        );
        final after = deepWarehousePosition(body['after']);
        final facetAfter = catalogFacetPosition(body['facetAfter']);
        if (after != null && body['revision'] != revision) {
          throw const AppError('m53WarehouseChanged');
        }
        LanJson result;
        if (body['exactCode'] case final String input) {
          final code = input.trim();
          if (after != null ||
              facetAfter != null ||
              body['facet'] != null ||
              source.query.isNotEmpty ||
              source.groupId != null ||
              source.selection.active ||
              source.facets.isNotEmpty ||
              code.isEmpty ||
              code.length > 200) {
            throw const AppError('selectionInvalid');
          }
          final matches = await ProductCodeResolver.lookup(
            db,
            code,
            includeUnits: schema >= 68,
          );
          if (matches.length > 1) throw const AppError('m3AmbiguousCode');
          final matchedUnit = matches.firstOrNull?['unit_id'] as String?;
          if (matchedUnit != null && !unitsCapability) {
            throw const AppError('m511UnitsDisabled');
          }
          final items = matches.isEmpty
              ? const <InventoryProduct>[]
              : (await deepWarehouseOn(
                  db,
                  request,
                  day,
                  limit: 1,
                  allowedProducts: SqlQuery('SELECT ? AS id', [
                    matches.single['id'],
                  ]),
                )).items;
          result = {
            'exactCatalogCodeVersion': 1,
            'products': await _catalogProducts(
              db,
              items,
              unitsCapability,
              matchedUnit: matchedUnit,
            ),
          };
        } else if (body['exactCode'] != null) {
          throw const AppError('selectionInvalid');
        } else if (body['facet'] case final String name) {
          if (after != null ||
              !CatalogFacet.values.any((value) => value.name == name)) {
            throw const AppError('selectionInvalid');
          }
          final prefix = body['prefix'] as String? ?? '';
          final facet = CatalogFacet.values.byName(name);
          final page =
              await DeepCatalogQuery(
                request,
                groupAliases: true,
                unitContext: unitsCapability
                    ? UnitSearchContext.purchase
                    : null,
              ).readFacet(
                db,
                facet,
                prefix: prefix,
                after: facetAfter,
                scope: revision,
              );
          result = {
            'options': [
              for (final option in page.options)
                {
                  'id': option.id,
                  'label': option.label,
                  'detail': option.detail,
                  'sku_count': option.skuCount,
                },
            ],
            'hasMore': page.hasMore,
            'facetAfter': catalogFacetPositionJson(page.nextCursor),
          };
        } else {
          if (facetAfter != null || body['facet'] != null) {
            throw const AppError('selectionInvalid');
          }
          final page = await deepWarehouseOn(
            db,
            request,
            day,
            after: after,
            includeUnits: unitsCapability,
          );
          final currency = (await db.query(
            'store_settings',
            columns: ['currency_code'],
            where: 'id=1',
          )).single['currency_code'];
          result = {
            'products': await _catalogProducts(db, page.items, unitsCapability),
            'after': page.nextCursor?.toJson(),
            'currency': currency,
            'zone': zone,
          };
        }
        await _authorize(db, tokenHash, binding, generation);
        return {
          'version': 1,
          'revision': revision,
          'unitsVersion': unitsCapability ? 1 : 0,
          ...result,
        };
      });
    } finally {
      _suggestionActive = false;
    }
  }

  Future<LanJson> _filterMasters(
    LanJson body,
    String tokenHash,
    LanEndpoint binding,
    int generation,
  ) => inventory.database.read((db) async {
    await _authorize(db, tokenHash, binding, generation);
    final result = await selectionMastersOn(
      db,
      kind: body['kind'] as String,
      query: body['query'] as String,
      after: body['after'] as LanJson?,
      schema: inventory.database.schemaVersion,
      generation: generation,
      selectedId: body['selected'] as String?,
    );
    await _authorize(db, tokenHash, binding, generation);
    return result;
  });

  /// The admission binds the exact bytes to a device before execution. The
  /// successful receipt and its retry result are written in the same commit.
  Future<LanJson> _submit(
    LanJson body,
    String tokenHash,
    LanEndpoint binding,
    int generation,
    HttpRequest request,
  ) async {
    final id = EntityId(body['id'] as String).value;
    final payload = body['payload'] as String;
    final hash = lanHash(payload);
    final database = inventory.database;
    Future<(List<Object?>, LanJson?)> inspect(DatabaseExecutor db) async {
      final device = await _authorize(db, tokenHash, binding, generation);
      final key = <Object?>[binding.authority, device, id];
      final row = (await db.query(
        'lan_receipt_operations',
        where: _operationKey,
        whereArgs: key,
      )).firstOrNull;
      if (row == null) return (key, null);
      if (row['request_hash'] != hash) {
        throw const AppError('m55PayloadChanged');
      }
      final receipt = row['receipt_id'];
      final rejection = row['rejection'];
      return (
        key,
        receipt != null
            ? {'receipt': receipt}
            : rejection != null
            ? {'rejection': rejection}
            : <String, dynamic>{},
      );
    }

    final admitted = await database.transaction((db) async {
      final (key, result) = await inspect(db);
      if (result == null) {
        await db.insert('lan_receipt_operations', {
          'authority': key[0],
          'device_id': key[1],
          'id': key[2],
          'request_hash': hash,
        });
      }
      await _authorize(db, tokenHash, binding, generation);
      return result;
    }, expectedGeneration: generation);
    if (admitted != null && admitted.isNotEmpty) return admitted;
    if (testStage != null) await testStage!('beforeCommit', request);

    String? rejection;
    final committed = await database
        .transaction(
          (db) async {
            final (key, prior) = await inspect(db);
            if (prior!.isNotEmpty) return (prior, false);
            EntityId receipt;
            try {
              final command = jsonDecode(payload) as LanJson;
              final currency = CurrencyPolicy.forCode(
                command['currency'] as String,
              );
              final lines = command['lines'] as List<dynamic>;
              if (lines.isEmpty || lines.length > 100) {
                throw const FormatException();
              }
              if (lines.any((line) => (line as LanJson)['unitId'] != null) &&
                  (command['unitsVersion'] != 1 ||
                      inventory.database.schemaVersion < 68)) {
                throw const AppError('m511UnitsDisabled');
              }

              receipt = await inventory.postLanReceiptOn(
                db,
                [
                  for (final line in lines)
                    _line(line as LanJson, id, currency),
                ],
                currency,
                command['zone'] as String,
              );
            } on AppError catch (error) {
              rejection = error.message;
              rethrow;
            } on FormatException {
              rejection = 'checkQuantityAmountAndDateUseWhole';
              rethrow;
            } on ArgumentError {
              rejection = 'checkQuantityAmountAndDateUseWhole';
              rethrow;
            } on TypeError {
              rejection = 'checkQuantityAmountAndDateUseWhole';
              rethrow;
            }
            await _authorize(db, tokenHash, binding, generation);
            await db.update(
              'lan_receipt_operations',
              {'receipt_id': receipt.value},
              where: _operationKey,
              whereArgs: key,
            );
            await _authorize(db, tokenHash, binding, generation);
            return (<String, dynamic>{'receipt': receipt.value}, true);
          },
          inventoryChangedWhen: (result) => result.$2,
          expectedGeneration: generation,
        )
        .then<(LanJson, bool)?>(
          (value) => value,
          onError: (Object error, StackTrace stack) {
            if (rejection == null) Error.throwWithStackTrace(error, stack);
            return null;
          },
        );
    if (committed != null) return committed.$1;

    // The business transaction rolled back. A concurrent retry may already
    // have produced a terminal result. Never overwrite that result.
    return database.transaction((db) async {
      final (key, prior) = await inspect(db);
      if (prior!.isNotEmpty) return prior;
      await db.update(
        'lan_receipt_operations',
        {'rejection': rejection!},
        where: _operationKey,
        whereArgs: key,
      );
      await _authorize(db, tokenHash, binding, generation);
      return {'rejection': rejection};
    }, expectedGeneration: generation);
  }

  /// An authenticated status read never admits or posts an operation.
  Future<LanJson> _receiptStatus(
    LanJson body,
    String tokenHash,
    LanEndpoint binding,
    int generation,
  ) => inventory.database.read((db) async {
    final device = await _authorize(db, tokenHash, binding, generation);
    final id = EntityId(body['id'] as String).value;
    final hash = body['hash'];
    if (!isLanSecret(hash)) throw const FormatException();
    final row = (await db.query(
      'lan_receipt_operations',
      where: _operationKey,
      whereArgs: [binding.authority, device, id],
    )).firstOrNull;
    await _authorize(db, tokenHash, binding, generation);
    if (row == null) return {'known': false};
    if (row['request_hash'] != hash) throw const AppError('m55PayloadChanged');
    if (row['receipt_id'] case final String receipt) {
      return {'receipt': receipt};
    }
    if (row['rejection'] case final String rejection) {
      return {'rejection': rejection};
    }
    return {'known': false};
  });

  static const _operationKey = 'authority=? AND device_id=? AND id=?';

  ReceiptLineInput _line(LanJson value, String id, CurrencyPolicy currency) {
    final cost = value['costMicros'] as int?;
    final expiry = value['expiry'] as String?;
    final packSize = value['packSize'] as int?;
    return ReceiptLineInput(
      productId: EntityId(value['id'] as String),
      expectedRevision: value['revision'] as int,
      expectedStockRevision: value['stockRevision'] as int,
      operationKey: id,
      stock: StockInput(
        value['count'] as int,
        unit: packSize == null ? StockInputUnit.base : StockInputUnit.pack,
        packSize: packSize,
        packLabel: value['packLabel'] as String?,
        productUnitId: value['unitId'] == null
            ? null
            : EntityId(value['unitId'] as String),
        productUnitRevision: value['unitRevision'] as int?,
      ),
      cost: cost == null
          ? null
          : CostAmount(
              cost,
              currencyCode: currency.code,
              currencyScale: currency.scale,
            ),
      confirmedFree: value['confirmedFree'] as bool,
      expiry: expiry == null ? null : CalendarDate(expiry),
    );
  }
}
