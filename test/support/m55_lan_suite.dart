import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/appearance_scope.dart';
import 'package:kasir_app/app/theme.dart';
import 'package:kasir_app/features/settings/application/appearance_store.dart';
import 'package:kasir_app/features/settings/domain/appearance_preferences.dart';
import 'package:kasir_app/features/settings/presentation/appearance_controller.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/installation_identity.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/catalog/domain/product_selection_filter.dart';
import 'package:kasir_app/features/catalog/domain/deep_search.dart';
import 'package:kasir_app/features/inventory/domain/product_group.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/application/deep_cashier_search.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/lan/application/lan_host.dart';
import 'package:kasir_app/features/lan/application/lan_host_lifetime.dart';
import 'package:kasir_app/features/lan/application/lan_transport.dart';
import 'package:kasir_app/features/lan/application/lan_warehouse.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:kasir_app/features/lan/presentation/lan_warehouse_screen.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:kasir_app/features/lan/presentation/lan_host_screen.dart';
import 'package:kasir_app/features/management/application/management_service.dart';
import 'package:kasir_app/features/tax/application/tax_store.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';

/// Creates a locked synthetic store through the normal owner and warehouse setup.
Future<void> provisionM55LanStore(AppServices app) async {
  await app.management.configure('Synthetic LAN Store', '8041', '8041');
  await app.management.unlock('8041');
  await app.management.reauthenticate('8041', 'security');
  await app.management.setTaskPattern(
    3,
    warehousePin: '3790',
    confirmation: '3790',
  );
}

void m55LanSuite({
  required Future<DatabaseCoordinator> Function({int? version, String? path})
  open,
  required KasirPlatform Function() platform,
  Future<DatabaseCoordinator> Function()? openProvisioned,
  bool migration = false,
}) {
  late DatabaseCoordinator db;
  late AppServices app;
  late LanHost host;
  late LanTlsIdentity identity;
  late LanWarehouse warehouse;
  late KasirPlatform storage;
  late EntityId product;
  String? fault;
  late String operationPayload;
  String? lastOperation;

  Future<void> wireFault(String stage, HttpRequest request) async {
    if (request.uri.path != '/v1/receipt' || fault != stage) return;
    fault = null;
    final socket = await request.response.detachSocket(writeHeaders: false);
    socket.destroy();
    throw const SocketException('synthetic response loss');
  }

  // Replacement hosts and databases are closed explicitly before reopening.
  void ownHost(LanHost acquired) {
    host = acquired;
    addTearDown(() async {
      if (identical(host, acquired)) await acquired.close();
    });
  }

  void ownDatabase(DatabaseCoordinator acquired) {
    db = acquired;
    addTearDown(() async {
      if (identical(db, acquired)) await acquired.close();
    });
  }

  Future<void> setupHost() async {
    ownHost(
      LanHost(
        app.inventory,
        app.management,
        storage,
        fixtureIdentity: identity,
        testStage: wireFault,
        lifetime: FixtureLanHostLifetime(storage),
      ),
    );
    await host.start(InternetAddress.loopbackIPv4.address);
  }

  setUpAll(() => identity = LanTlsIdentity.generate());
  setUp(() async {
    fault = null;
    ownDatabase(
      openProvisioned == null ? await open() : await openProvisioned(),
    );
    final acquiredStorage = platform();
    storage = acquiredStorage;
    addTearDown(() => acquiredStorage.removeSecret('lan-warehouse-v1'));
    app = AppServices(db, backupPlatform: storage);
    if (openProvisioned == null) await provisionM55LanStore(app);
    await app.management.unlock('8041');
    product = await app.inventory.create(
      ProductInput(name: 'Fixture Rice', sellingPrice: Money(20000, 'IDR', 0)),
      initialQuantity: 1,
      unitCost: CostAmount.fromMoney(Money(1000, 'IDR', 0)),
    );
    await setupHost();
    warehouse = LanWarehouse(storage, allowLoopbackForTest: true);
    await warehouse.load();
    await warehouse.pair(await host.invite());
  });

  Future<void> draft(int count) async {
    final page = await warehouse.catalog('Fixture');
    final item = (page['products'] as List).single as LanJson;
    final line = <String, dynamic>{
      'id': item['id'],
      'name': item['name'],
      'revision': item['revision'],
      'stockRevision': item['stockRevision'],
      'count': count,
      'costMicros': 3000 * CostAmount.scale,
      'confirmedFree': false,
    };
    await warehouse.saveLines(
      [line],
      currency: page['currency'] as String,
      zone: page['zone'] as String,
    );
    operationPayload = jsonEncode({
      'currency': warehouse.currency,
      'zone': warehouse.zone,
      'lines': warehouse.lines,
    });
  }

  Future<List<Map<String, Object?>>> table(String name) =>
      db.read((sql) => sql.query(name));

  Future<String> token() async =>
      (jsonDecode(await storage.key('lan-warehouse-v1', allowCreate: false))
              as LanJson)['token']
          as String;

  Future<LanJson> send(String id, String payload, String token) =>
      host.endpoint!.call('receipt', {
        'id': id,
        'payload': payload,
        'token': token,
      }, allowLoopbackForTest: true);

  Matcher failure(String message) =>
      isA<AppError>().having((e) => e.message, 'code', message);

  if (migration) {
    test(
      'M515 LAN host records one inventory posting across receipt retry',
      () async {
        final preview = await app.finance.previewOpening();
        await app.management.reauthenticate('8041', financePurpose);
        await app.finance.activate(
          preview,
          {},
          proof: app.management.claimFresh(financePurpose),
        );
        await draft(3);
        fault = 'beforeResponse';
        await expectLater(warehouse.submit(), throwsA(anything));
        await warehouse.submit();
        final rows = (await app.finance.journal()).entries;
        final stock = rows.singleWhere((e) => e['kind'] == 'stock');
        final lines = (await app.finance.detail(
          stock['id'] as String,
          db.generation,
        )).lines;
        expect(
          {for (final l in lines) l['account_key']: l['minor']},
          {'inventory': 9000, 'inventoryFunding': -9000},
        );
        expect(rows.where((e) => e['kind'] == 'supplierInvoice'), isEmpty);
        await app.management.unlock('3790', role: ManagementRole.warehouse);
        await expectLater(
          app.finance.journal(),
          throwsA(failure('m53OwnerRequired')),
        );
      },
    );

    test(
      'M514 LAN catalog and receipt keep authoritative host tax assignments',
      () async {
        const money = Rupiah.new;
        final owner = TaxSettings(app.paymentSettings);
        final category = await app.inventory.saveMaster(
          MasterKind.category,
          'Exclusive category',
        );
        final p = await owner.load()
          ..enabled = true
          ..pkp = PkpStatus.nonPkp
          ..fallback = 'custom'
          ..admin = 'outside';
        p.rules.add(
          const TaxRule('custom', 'Fixture tax', TaxKind.custom, 500),
        );
        final productKey = 'product:${product.value}';
        final edits = {
          'category:${category.value}': (rule: null, inclusive: false),
          productKey: (rule: 'custom', inclusive: null),
        };
        await owner.confirm(p, edits, (await owner.preview(p, edits)).proof);
        final created = await app.inventory.create(
          ProductInput(name: 'New host item', sellingPrice: money(100000)),
          initialQuantity: 1,
          unitCost: CostAmount.fromMoney(money(15000)),
        );
        final details = await app.inventory.detail(product);
        await app.inventory.edit(
          product,
          ProductInput(
            name: details.name,
            sellingPrice: money(100000),
            categoryId: category,
          ),
          details.revision,
        );
        await draft(3);
        await warehouse.submit();
        final rows = await table('tax_assignments');
        expect(rows.map((e) => e['target']), contains(productKey));
        var cart = await app.cart.open();
        cart = await app.cart.add(cart.id, created);
        cart = await app.cart.add(cart.id, product);
        final defaultTax = cart.tax!.parts[created.value]!;
        expect(defaultTax.origin, 'store');
        expect(defaultTax.included, 4762);
        final edited = cart.tax!.parts[product.value]!;
        expect(edited.origin, productKey);
        expect(edited.modeOrigin, 'category:${category.value}');
        expect(edited.added, 5000);
        final sale = await app.checkout.submit(
          cart.id,
          cart.revision,
          CheckoutInput(taxReview: cart.tax!.review),
        );
        expect(sale.total.amountMinor, 205000);
        final before = await table('tax_profiles');
        final q = await owner.load()
          ..enabled = false;
        final proof = (await owner.preview(q, {})).proof;
        // The paired role may receive stock. Owner configuration still uses
        // the ordinary management authorization path.
        await app.management.unlock('3790', role: ManagementRole.warehouse);
        await expectLater(
          owner.confirm(q, {}, proof),
          throwsA(failure('m53OwnerRequired')),
        );
        expect(await table('tax_profiles'), before);
        expect(await table('tax_assignments'), rows);
      },
    );
  }

  test(
    'M511 LAN negotiates purchase units and rejects a stale factor',
    () async {
      const barcode = '00030199';
      ProductInput master({EntityId? unit, int factor = 24}) => ProductInput(
        name: 'Fixture Rice',
        sellingPrice: Money(20000, 'IDR', 0),
        units: [
          ProductUnitInput(
            id: unit,
            label: 'Case',
            factor: factor,
            barcode: barcode,
            sale: false,
          ),
        ],
      );
      await app.inventory.edit(
        product,
        master(),
        (await app.inventory.detail(product)).revision,
      );
      final page = await warehouse.catalog('Fixture');
      expect(warehouse.supportsUnits, true);
      final result = (await warehouse.exactProduct(barcode))!;
      final unit = (result['units'] as List).single as LanJson;
      expect(result['matchedUnit'], unit['id']);
      expect(unit['factor'], 24);
      expect(unit.containsKey('costMicros'), false);
      final line = <String, dynamic>{
        for (final key in ['id', 'name', 'revision', 'stockRevision'])
          key: result[key],
        'unitId': unit['id'],
        'unitRevision': unit['revision'],
        'packLabel': unit['label'],
        'packSize': unit['factor'],
        'count': 1,
        'costMicros': 48000 * CostAmount.scale,
        'confirmedFree': false,
      };
      final payload = jsonEncode({
        'currency': page['currency'],
        'zone': page['zone'],
        'unitsVersion': 1,
        'lines': [line],
      });
      final old = await host.endpoint!
          .call('catalog-deep', {
            'version': 1,
            'request': DeepSearchRequest().toJson(),
            'exactCode': barcode,
            'token': await token(),
          }, allowLoopbackForTest: true)
          .then<Object?>((value) => value, onError: (Object error) => error);
      expect(old, failure('m511UnitsDisabled'));
      final committed = await send(
        const IdGenerator().next().value,
        payload,
        await token(),
      );
      expect(committed['receipt'], isNotNull);
      final received = await app.inventory.detail(product);
      expect(received.quantity, 25);
      await app.inventory.edit(
        product,
        master(unit: EntityId(unit['id'] as String), factor: 20),
        received.revision,
      );
      final stale = await send(
        const IdGenerator().next().value,
        payload,
        await token(),
      );
      expect(stale['rejection'], isNotNull);
      expect((await app.inventory.detail(product)).quantity, 25);
    },
  );

  test(
    'M583 LAN negotiates deep search and counts only scoped public SKUs',
    () async {
      final group = const IdGenerator().next();
      await app.management.unlock('8041');
      await db.transaction(
        (sql) => sql.update('store_feature_policy', {
          'product_groups_enabled': 1,
        }, where: 'id=1'),
      );
      await app.inventory.createProductGroup(
        draftId: group,
        name: 'Public LAN collection',
        products: [
          for (final measure in [400000, 800000])
            GroupedProductInput(
              ProductInput(
                name: 'Public SKU $measure',
                barcode: '00$measure',
                sellingPrice: Money(12000, 'IDR', 0),
                attributes: ProductAttributes(sizeMilli: measure, unit: 'g'),
              ),
              initialQuantity: 2,
              unitCost: CostAmount.fromMoney(Money(7000, 'IDR', 0)),
            ),
        ],
      );
      expect(warehouse.supportsDeepSearch, isFalse);
      await expectLater(
        warehouse.deepCatalog(DeepSearchRequest(query: 'Public')),
        throwsA(isA<AppError>()),
      );
      await warehouse.catalog('');
      expect(warehouse.supportsDeepSearch, isTrue);
      final request = DeepSearchRequest(groupId: group, rankingHint: '400g');
      final scoped = await warehouse.deepCatalog(request);
      final products = (scoped['products'] as List).cast<LanJson>();
      expect(products, hasLength(2));
      expect(products.every((item) => !item.containsKey('costMicros')), isTrue);
      expect(products.first['name'], contains('400'));
      final byCode = await warehouse.exactProduct('00800000');
      expect(byCode?['id'], products.last['id']);
      expect(await warehouse.exactProduct('Public SKU 800000'), isNull);
      expect(await warehouse.exactProduct('800000'), isNull);
      final facets = await warehouse.deepCatalog(
        request,
        facet: CatalogFacet.size,
      );
      expect(
        (facets['options'] as List).map((value) => (value as LanJson)['id']),
        unorderedEquals(['weight:400000', 'weight:800000']),
      );
      final only = await warehouse.deepCatalog(
        DeepSearchRequest(groupId: group, query: '400g'),
      );
      expect(only['products'], hasLength(1));
      final global = await warehouse.deepCatalog(
        DeepSearchRequest(query: 'Public 400g'),
      );
      final groupResult = (global['products'] as List).cast<LanJson>().single;
      expect(groupResult['group'], group.value);
      final many = const IdGenerator().next();
      await app.inventory.createProductGroup(
        draftId: many,
        name: 'Public high cardinality',
        products: [
          for (var i = 1; i <= 27; i++)
            GroupedProductInput(
              ProductInput(
                name: 'Public size $i',
                sellingPrice: Money(12000, 'IDR', 0),
                attributes: ProductAttributes(sizeMilli: i * 1000, unit: 'g'),
              ),
              initialQuantity: 2,
              unitCost: CostAmount.fromMoney(Money(7000, 'IDR', 0)),
            ),
        ],
      );
      final manyRequest = DeepSearchRequest(groupId: many);
      final first = await warehouse.deepCatalog(
        manyRequest,
        facet: CatalogFacet.size,
      );
      final position = catalogFacetPosition(first['facetAfter']);
      expect(first['options'], hasLength(24));
      expect(position, isNotNull);
      final following = await warehouse.deepCatalog(
        manyRequest,
        facet: CatalogFacet.size,
        facetAfter: position,
      );
      expect(following['options'], hasLength(3));
      expect(following['facetAfter'], isNull);
      expect(
        [
          ...first['options'] as List,
          ...following['options'] as List,
        ].map((option) => (option as LanJson)['id']),
        unorderedEquals([for (var i = 1; i <= 27; i++) 'weight:${i * 1000}']),
      );
      await expectLater(
        warehouse.deepCatalog(
          request,
          facet: CatalogFacet.size,
          facetAfter: position,
        ),
        throwsA(isA<AppError>()),
      );
      await app.management.unlock('8041');
      await host.revoke();
      await expectLater(
        warehouse.deepCatalog(request),
        throwsA(isA<AppError>()),
      );
    },
  );

  test(
    'M58 negotiated remote search keeps hard filters and public DTOs',
    () async {
      await warehouse.catalog('');
      expect(warehouse.supportsAdaptiveSearch, isTrue);
      final suggestions = await warehouse.catalog(
        'rice fix',
        suggestions: true,
      );
      final row = (suggestions['products'] as List<dynamic>).single as LanJson;
      expect(row['id'], product.value);
      expect(row.keys, isNot(contains('reference_cost_micros')));
      expect(suggestions['after'], isNull);
      final submitted = await warehouse.catalog('fixtuer rice');
      expect(
        (submitted['products'] as List<dynamic>).single['id'],
        product.value,
      );
      final filter = ProductSelectionFilter(
        minimumPriceMinor: 25000,
        currencyCode: 'IDR',
      );
      expect(
        (await warehouse.catalog(
          'rice fix',
          filter: filter,
          suggestions: true,
        ))['products'],
        isEmpty,
      );
      await host.revoke();
      await expectLater(
        warehouse.catalog('rice fix', suggestions: true),
        throwsA(failure('m55Access')),
      );
    },
  );

  test(
    'offline draft, checkout snapshot, stale rejection and reviewed receipt',
    () async {
      await draft(2);
      expect((await app.inventory.detail(product)).quantity, 1);
      var cart = await app.cart.open();
      cart = await app.cart.add(cart.id, product);
      await app.checkout.submit(cart.id, cart.revision, const CheckoutInput());
      await warehouse.submit();
      expect(warehouse.result, 'productChangedReloadFirst');
      expect(warehouse.operation, isNull);
      expect(warehouse.lines.single['count'], 2);
      expect(await table('receipt_drafts'), isEmpty);
      expect((await app.inventory.detail(product)).quantity, 0);
      final sales = await table('sale_transaction_items');
      expect(sales.single['quantity'], 1);
      expect(
        (await table('sale_transactions')).single['cost_micros'],
        1000 * CostAmount.scale,
      );

      await draft(2);
      await warehouse.submit();
      expect(warehouse.receipt, isNotNull);
      expect(warehouse.lines, isEmpty);
      final after = await app.inventory.detail(product);
      expect(after.quantity, 2);
      expect(after.valueMicros, 6000 * CostAmount.scale);
      expect(await table('sale_transaction_items'), sales);
      expect(await table('sale_transactions'), hasLength(1));
      expect(await table('payments'), hasLength(1));
      expect(await table('receipt_drafts'), hasLength(1));
      final audit = (await table(
        'audit_log',
      )).where((row) => row['entity_id'] == warehouse.receipt).toList();
      expect(
        audit.map((row) => row['action']),
        containsAll(['stock_received', 'receipt_document_posted']),
      );
      expect(audit.map((row) => row['actor_role']).toSet(), {'warehouse'});
      expect(await table('lan_receipt_operations'), hasLength(2));
      expect((await warehouse.catalog('Fixture'))['products'][0]['free'], 2);
    },
  );

  test(
    'before commit loss, client restart and concurrent exact replay',
    () async {
      await draft(2);
      fault = 'beforeCommit';
      await expectLater(warehouse.submit(), throwsA(anything));
      expect((await app.inventory.detail(product)).quantity, 1);
      lastOperation = warehouse.operation;
      expect(lastOperation, isNotNull);
      warehouse = LanWarehouse(storage, allowLoopbackForTest: true);
      await warehouse.load();
      expect(warehouse.operation, lastOperation);
      final credential = await token();
      final watch = Stopwatch()..start();
      final results = await Future.wait(
        List.generate(
          6,
          (_) => send(lastOperation!, operationPayload, credential),
        ),
      );
      watch.stop();
      // Aggregate sample, not a production latency benchmark.
      debugPrint(
        'M55 same-operation concurrency: 6 TLS requests in ${watch.elapsedMilliseconds} ms',
      );
      expect(results.map((r) => r['receipt']).toSet(), hasLength(1));
      await expectLater(
        send(lastOperation!, '$operationPayload ', credential),
        throwsA(failure('m55PayloadChanged')),
      );
      await warehouse.submit();
      expect(warehouse.receipt, results.first['receipt']);
      expect((await app.inventory.detail(product)).quantity, 3);
      expect(await table('receipt_drafts'), hasLength(1));
      expect(await table('lan_receipt_operations'), hasLength(1));
    },
  );

  test(
    'response loss after commit, host restart and new authority barrier',
    () async {
      await draft(2);
      fault = 'beforeResponse';
      await expectLater(warehouse.submit(), throwsA(anything));
      final operation = warehouse.operation!;
      final credential = await token();
      final status = await host.endpoint!.call('receipt-status', {
        'id': operation,
        'hash': lanHash(operationPayload),
        'token': credential,
      }, allowLoopbackForTest: true);
      expect(status, contains('receipt'));
      await expectLater(
        host.endpoint!.call('receipt-status', {
          'id': operation,
          'hash': lanHash('different payload'),
          'token': credential,
        }, allowLoopbackForTest: true),
        throwsA(failure('m55PayloadChanged')),
      );
      expect((await app.inventory.detail(product)).quantity, 3);
      final oldEndpoint = host.endpoint!;
      await host.close();
      await db.close();
      ownDatabase(await open(path: db.databasePath));
      app = AppServices(db, backupPlatform: storage);
      await app.management.unlock('8041');
      await setupHost();
      expect(host.endpoint!.authority, oldEndpoint.authority);
      expect(
        await send(operation, operationPayload, credential),
        contains('receipt'),
      );
      final committed = await host.reconcile(operation);
      expect(committed, isNotNull);
      await host.close();
      await db.transaction(
        (sql) => InstallationIdentity.restored(
          sql,
          DateTime.now().millisecondsSinceEpoch,
        ),
      );
      await app.management.unlock('8041');
      await setupHost();
      final current = host.endpoint!;
      final oldAuthority = LanEndpoint(
        current.address,
        current.port,
        current.pin,
        oldEndpoint.store,
        oldEndpoint.authority,
      );
      await expectLater(
        oldAuthority.call('receipt', {
          'id': operation,
          'payload': operationPayload,
          'token': credential,
        }, allowLoopbackForTest: true),
        throwsA(failure('m55GenerationChanged')),
      );
      await expectLater(
        send(operation, operationPayload, credential),
        throwsA(failure('m55Access')),
      );
      expect(await host.reconcile(operation), committed);
      expect((await app.inventory.detail(product)).quantity, 3);
      expect(await table('receipt_drafts'), hasLength(1));
    },
  );

  test(
    'TLS pin, foreign device, revocation and warehouse epoch protect reads and writes',
    () async {
      final endpoint = host.endpoint!;
      final wrongPin = LanEndpoint(
        endpoint.address,
        endpoint.port,
        lanSecret(),
        endpoint.store,
        endpoint.authority,
      );
      final credential = await token();
      await expectLater(
        wrongPin.call('catalog', {
          'token': credential,
          'query': '',
        }, allowLoopbackForTest: true),
        throwsA(anything),
      );
      await draft(1);
      final id = const IdGenerator().next().value;
      await expectLater(
        send(id, operationPayload, lanSecret()),
        throwsA(failure('m55Access')),
      );
      await db.transaction(
        (sql) => sql.update('employee_access_attempts', {
          'hard_locked': 1,
          'failures': 8,
        }, where: "target='warehouse'"),
      );
      await expectLater(
        warehouse.catalog('Fixture'),
        throwsA(failure('m55Access')),
      );
      await db.transaction(
        (sql) => sql.update('employee_access_attempts', {
          'hard_locked': 0,
          'failures': 0,
        }, where: "target='warehouse'"),
      );
      await app.management.reauthenticate('8041', 'security');
      await app.management.setTaskPattern(
        3,
        warehousePin: '3791',
        confirmation: '3791',
      );
      await expectLater(
        send(id, operationPayload, credential),
        throwsA(failure('m55Access')),
      );
      await app.management.unlock('8041');
      await host.revoke();
      await expectLater(
        warehouse.catalog('Fixture'),
        throwsA(failure('m55Access')),
      );
      expect(await table('lan_receipt_operations'), isEmpty);
      expect((await app.inventory.detail(product)).quantity, 1);
    },
  );

  test(
    'price drift and supplier reservation remain authoritative across LAN receiving',
    () async {
      await draft(1);
      final previous = await app.inventory.detail(product);
      await app.inventory.edit(
        product,
        ProductInput(
          name: previous.name,
          sku: previous.sku,
          sellingPrice: Money(24000, 'IDR', 0),
        ),
        previous.revision,
      );
      await warehouse.submit();
      expect(warehouse.result, 'productChangedReloadFirst');
      expect(await table('receipt_drafts'), isEmpty);

      final supplier = await app.inventory.saveMaster(
        MasterKind.supplier,
        'Synthetic supplier',
      );
      final receipt = await app.inventory.receive(
        product,
        2,
        CostAmount.fromMoney(Money(1000, 'IDR', 0)),
        supplierId: supplier,
        operationKey: 'synthetic-supplier-batch',
      );
      final source = (await table(
        'stock_receipt_items',
      )).singleWhere((row) => row['stock_receipt_id'] == receipt.value);
      var cart = await app.cart.open();
      cart = await app.cart.add(cart.id, product);
      cart = await app.cart.quantity(cart.id, product, 3);
      var hold = await app.inventory.createSupplierReturnDraft(receipt);
      hold = await app.inventory.addSupplierReturnLine(
        hold.id,
        hold.revision,
        EntityId(source['id'] as String),
        quantity: 2,
      );
      final held =
          (await warehouse.catalog('Fixture'))['products'][0] as LanJson;
      expect(held['quantity'], 3);
      expect(held['free'], 1);
      expect(held['price'], 24000);
      final search = await app.search.deepPage(
        DeepSearchRequest(query: 'Fixture'),
      );
      final availability = search.items.single;
      expect(availability.physicalStock, 3);
      expect(availability.reservedStock, 2);
      expect(availability.saleable, 1);
      expect(availability.canSell(1), isTrue);
      expect(availability.canSell(2), isFalse);
      await draft(1);
      await warehouse.submit();
      expect(warehouse.receipt, isNotNull);
      expect((await warehouse.catalog('Fixture'))['products'][0]['free'], 2);
      await expectLater(
        app.checkout.submit(cart.id, cart.revision, const CheckoutInput()),
        throwsA(isA<AppError>()),
      );
      expect(await table('sale_transactions'), isEmpty);
      cart = await app.cart.quantity(cart.id, product, 2);
      final sales = await Future.wait(
        List.generate(
          2,
          (_) => app.checkout.submit(
            cart.id,
            cart.revision,
            const CheckoutInput(),
          ),
        ),
      );
      expect(sales[0].id, sales[1].id);
      expect(await table('sale_transactions'), hasLength(1));
      expect(await table('payments'), hasLength(1));
      final after = await app.inventory.detail(product);
      expect(after.quantity, 2);
      expect(after.saleable, 0);
      expect(after.valueMicros, 3000 * CostAmount.scale);
      expect(
        (await app.inventory.supplierReturnDraft(
          hold.id,
        )).lines.single.reserved,
        isTrue,
      );
    },
  );

  test(
    'local and paired catalog share exact filters and revoked master access',
    () async {
      final supplier = await app.inventory.saveMaster(
        MasterKind.supplier,
        'North',
      );
      final secondary = await app.inventory.saveMaster(
        MasterKind.supplier,
        'South',
      );
      final category = await app.inventory.saveMaster(
        MasterKind.category,
        'Food',
      );
      final before = await app.inventory.detail(product);
      await app.inventory.edit(
        product,
        ProductInput(
          name: before.name,
          sellingPrice: Money(20000, 'IDR', 0),
          categoryId: category,
          supplierIds: [supplier, secondary],
          attributes: ProductAttributes(sizeMilli: 1000, unit: 'kg'),
        ),
        before.revision,
      );
      final filter = ProductSelectionFilter(
        supplierId: secondary,
        categoryId: category,
        dimension: SelectionDimension.weight,
        unit: 'g',
        minimumSizeMilli: 1000000,
        maximumSizeMilli: 1000000,
        minimumPriceMinor: 20000,
        maximumPriceMinor: 20000,
        currencyCode: 'IDR',
      );
      final local = await app.search.page('Fixture', filter: filter);
      final remote = await warehouse.catalog('Fixture', filter: filter);
      expect(
        (remote['products'] as List).map((row) => row['id']).toList(),
        local.items.map((row) => row.id.value).toList(),
      );
      expect(local.items.single.id, product);
      // Cross the host's fixed 50-row boundary. All size predicates run before
      // paging, including mixed g/kg units and missing metadata exclusion.
      for (var n = 0; n <= 60; n++) {
        await app.inventory.create(
          ProductInput(
            name: 'Fixture Rice ${n.toString().padLeft(3, '0')}',
            sellingPrice: Money(20000, 'IDR', 0),
            categoryId: category,
            supplierIds: [supplier, secondary],
            attributes: n == 60
                ? null
                : ProductAttributes(
                    sizeMilli: n.isEven ? 1000 : 1000000,
                    unit: n.isEven ? 'kg' : 'g',
                  ),
          ),
          initialQuantity: 0,
        );
      }
      var localPage = await app.search.page(
        'Fixture',
        filter: filter,
        pageSize: 13,
      );
      final localIds = localPage.items.map((row) => row.id.value).toList();
      while (localPage.nextCursor != null) {
        localPage = await app.search.page(
          'Fixture',
          filter: filter,
          pageSize: 13,
          after: localPage.nextCursor,
        );
        localIds.addAll(localPage.items.map((row) => row.id.value));
      }
      var remotePage = await warehouse.catalog('Fixture', filter: filter);
      final remoteIds = (remotePage['products'] as List)
          .map((row) => row['id'] as String)
          .toList();
      expect(remotePage['after'], isNotNull);
      while (remotePage['after'] != null) {
        remotePage = await warehouse.catalog(
          'Fixture',
          filter: filter,
          after: remotePage['after'] as List,
          revision: remotePage['revision'] as String,
        );
        remoteIds.addAll(
          (remotePage['products'] as List).map((row) => row['id'] as String),
        );
      }
      expect(remoteIds, hasLength(61));
      expect(remoteIds.toSet(), hasLength(61));
      expect(remoteIds..sort(), localIds..sort());
      final names = await warehouse.filterMasters('supplier', '', null);
      expect(
        (names['items'] as List).map((row) => row['name']),
        containsAll(['North', 'South']),
      );
      expect(
        (names['items'] as List).every(
          (row) => (row as Map).keys.toSet().difference({'id', 'name'}).isEmpty,
        ),
        isTrue,
      );
      await app.inventory.archiveMaster(MasterKind.supplier, secondary);
      await expectLater(
        app.search.page('Fixture', filter: filter),
        throwsA(failure('selectionMasterUnavailable')),
      );
      await expectLater(
        warehouse.catalog('Fixture', filter: filter),
        throwsA(failure('selectionMasterUnavailable')),
      );
      await host.revoke();
      await expectLater(
        warehouse.filterMasters('supplier', '', null),
        throwsA(failure('m55Access')),
      );
      expect((await app.inventory.detail(product)).quantity, before.quantity);
      expect(await table('sale_transactions'), isEmpty);
    },
  );

  if (migration) {
    test(
      'failed host lifetime activation releases the listener and lease',
      () async {
        await host.close();
        final failing = _FailingLanLifetime(storage);
        ownHost(
          LanHost(
            app.inventory,
            app.management,
            storage,
            fixtureIdentity: identity,
            lifetime: failing,
          ),
        );
        await expectLater(
          host.start(InternetAddress.loopbackIPv4.address),
          throwsA(failure('m55Unavailable')),
        );
        expect(host.endpoint, isNull);
        expect(failing.starts, 1);
        expect(failing.stops, 1);
        await setupHost();
        expect(host.endpoint, isNotNull);
      },
    );

    testWidgets('Owner revocation UI confirms committed access change', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(800, 1400);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const confirmation =
          'Warehouse device revoked. Create a new invitation to pair again.';
      Future<void> waitFor(Finder target) async {
        for (var attempt = 0; attempt < 160; attempt++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump(const Duration(milliseconds: 20));
          if (target.hitTestable().evaluate().isNotEmpty) return;
        }
        fail('Owner revocation feedback was not visible');
      }

      try {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AppServices>.value(value: app),
              ChangeNotifierProvider(
                create: (_) => ManagementSessionProvider(app.management),
              ),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: LanHostScreen(host: host),
            ),
          ),
        );
        final revoke = find.text('Revoke Warehouse device');
        await waitFor(revoke);
        expect(find.text(confirmation), findsNothing);
        await tester.tap(revoke);
        await waitFor(find.text(confirmation));
        expect(
          await tester.runAsync(() => table('lan_warehouse_devices')),
          isEmpty,
        );
        await tester.runAsync(
          () => expectLater(
            warehouse.catalog('Fixture'),
            throwsA(failure('m55Access')),
          ),
        );
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });

    test('synthetic 12-cycle stock visibility and checkout sample', () async {
      final receiving = <int>[], checkout = <int>[];
      final watch = Stopwatch();
      var cart = await app.cart.open();
      for (var round = 0; round < 12; round++) {
        await draft(1);
        watch
          ..reset()
          ..start();
        await warehouse.submit();
        final posted = await warehouse.catalog('Fixture');
        receiving.add(watch.elapsedMicroseconds);
        expect(posted['products'][0]['free'], 2);
        cart = await app.cart.add(cart.id, product);
        watch.reset();
        await app.checkout.submit(
          cart.id,
          cart.revision,
          const CheckoutInput(),
        );
        checkout.add(watch.elapsedMicroseconds);
        cart = await app.cart.next(cart.id);
      }
      watch.stop();
      expect((await app.inventory.detail(product)).quantity, 1);
      expect(await table('sale_transactions'), hasLength(12));
      expect(await table('payments'), hasLength(12));
      expect(await table('receipt_drafts'), hasLength(12));
      expect(await table('lan_receipt_operations'), hasLength(12));

      final credential = await token();
      await host.close();
      watch
        ..reset()
        ..start();
      await setupHost();
      final refreshed = await host.endpoint!.call('catalog', {
        'token': credential,
        'query': 'Fixture',
      }, allowLoopbackForTest: true);
      final reconnect = watch.elapsedMicroseconds;
      expect(refreshed['products'][0]['free'], 1);
      receiving.sort();
      checkout.sort();
      debugPrint(
        'M55 Windows synthetic, 12 cycles, microseconds. '
        'Submit to stock read median ${receiving[5]}, max ${receiving.last}. '
        'Checkout median ${checkout[5]}, max ${checkout.last}. '
        'Listener restart to first authenticated read $reconnect.',
      );
    });

    testWidgets(
      'Warehouse UI retains a stale draft and posts once after explicit review',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(800, 1200);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        Future<void> waitFor(Finder target) async {
          for (var attempt = 0; attempt < 160; attempt++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)),
            );
            await tester.pump(const Duration(milliseconds: 20));
            if (target.hitTestable().evaluate().isNotEmpty) return;
          }
          final labels = tester
              .widgetList<Text>(find.byType(Text))
              .map((widget) => widget.data)
              .whereType<String>()
              .join(' | ');
          fail(
            'Warehouse UI target did not become visible: $target. Visible labels: $labels',
          );
        }

        final appearance = AppearanceController(_LanAppearanceMemory());
        await appearance.load();
        try {
          await tester.pumpWidget(
            ChangeNotifierProvider.value(
              value: appearance,
              child: _LanAppearanceFixture(warehouse),
            ),
          );
          final productTile = find.widgetWithText(ListTile, 'Fixture Rice');
          await waitFor(productTile);
          await tester.tap(productTile);
          await tester.pump(const Duration(milliseconds: 350));
          await waitFor(find.text('Save draft'));
          final cost = find.byWidgetPredicate(
            (widget) =>
                widget is TextField &&
                widget.decoration?.labelText?.startsWith(
                      'Cost per input unit',
                    ) ==
                    true,
          );
          await waitFor(cost);
          await tester.enterText(cost, '3000');
          await tester.pump();
          await tester.tap(find.text('Save draft').hitTestable());
          await waitFor(find.byTooltip('Remove draft line'));
          expect(warehouse.lines.single['count'], 1);
          final savedLines = jsonEncode(warehouse.lines);
          final pairing = await tester.runAsync(token);
          await tester.runAsync(
            () => appearance.save(
              appearance.preferences.copyWith(
                theme: AppearanceTheme.light,
                font: AppearanceFont.large,
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(warehouse.paired, isTrue);
          expect(jsonEncode(warehouse.lines), savedLines);
          expect(await tester.runAsync(token), pairing);
          expect(
            (await tester.runAsync(
              () => app.inventory.detail(product),
            ))!.quantity,
            1,
          );
          final confirm = find.text('Confirm receiving');
          await tester.runAsync(() async {
            var cart = await app.cart.open();
            cart = await app.cart.add(cart.id, product);
            await app.checkout.submit(
              cart.id,
              cart.revision,
              const CheckoutInput(),
            );
          });
          await tester.tap(confirm);
          await tester.pump(const Duration(milliseconds: 350));
          final dialogConfirm = find.descendant(
            of: find.byType(AlertDialog),
            matching: confirm,
          );
          await waitFor(dialogConfirm);
          await tester.tap(dialogConfirm);
          await waitFor(find.text('Product changed. Reload first.'));
          expect(warehouse.lines.single['count'], 1);
          expect(warehouse.operation, isNull);
          expect(await tester.runAsync(() => table('receipt_drafts')), isEmpty);
          final draftTile = find.ancestor(
            of: find.byTooltip('Remove draft line'),
            matching: find.byType(ListTile),
          );
          await tester.tap(draftTile);
          await waitFor(find.text('Review current product data'));
          await tester.tap(find.text('Review current product data'));
          await waitFor(find.text('Save draft'));
          await tester.tap(find.text('Save draft').hitTestable());
          await waitFor(find.byTooltip('Remove draft line'));
          await tester.tap(confirm);
          await waitFor(dialogConfirm);
          await tester.tap(dialogConfirm);
          await waitFor(find.text('Confirmed'));
          expect(
            (await tester.runAsync(
              () => app.inventory.detail(product),
            ))!.quantity,
            1,
          );
          expect(warehouse.lines, isEmpty);
          expect(
            await tester.runAsync(() => table('receipt_drafts')),
            hasLength(1),
          );
          expect(
            await tester.runAsync(() => table('sale_transactions')),
            hasLength(1),
          );
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          appearance.dispose();
        }
      },
    );

    for (final oldVersion in [54, 55]) {
      test(
        'schema $oldVersion populated fixture migrates additively to current schema',
        () async {
          final legacy = await open(version: oldVersion);
          final oldApp = AppServices(legacy);
          await oldApp.management.configure(
            'Legacy synthetic shop',
            '1730',
            '1730',
          );
          await oldApp.management.unlock('1730');
          final id = await oldApp.inventory.create(
            ProductInput(
              name: 'Legacy rice',
              sellingPrice: Money(50, 'IDR', 0),
            ),
            initialQuantity: 2,
            unitCost: CostAmount.fromMoney(Money(20, 'IDR', 0)),
          );
          if (oldVersion == 55) {
            var sale = await oldApp.cart.open();
            sale = await oldApp.cart.add(sale.id, id);
            await oldApp.checkout.submit(
              sale.id,
              sale.revision,
              const CheckoutInput(),
            );
          }
          final oldRows = <String, List<String>>{};
          final oldColumns = <String, List<String>>{};
          if (oldVersion == 55) {
            await legacy.read((sql) async {
              final tables = await sql.rawQuery(
                "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'",
              );
              for (final table in tables) {
                final name = table['name'] as String;
                expect(RegExp(r'^[A-Za-z0-9_]+$').hasMatch(name), isTrue);
                oldColumns[name] = (await sql.rawQuery(
                  'PRAGMA table_info("$name")',
                )).map((column) => column['name'] as String).toList();
                oldRows[name] = (await sql.query(name)).map(jsonEncode).toList()
                  ..sort();
              }
            });
          }
          final path = legacy.databasePath;
          final oldProducts = await legacy.read((sql) => sql.query('products'));
          final oldBatches = await legacy.read(
            (sql) => sql.query('stock_batches'),
          );
          await legacy.close();
          final upgraded = await open(path: path);
          try {
            // Compare before an intentional unlock can update attempt/audit rows.
            for (final entry in oldRows.entries) {
              final rows = await upgraded.read(
                (sql) => sql.query(entry.key, columns: oldColumns[entry.key]!),
              );
              expect(
                rows.map(jsonEncode).toList()..sort(),
                entry.value,
                reason:
                    'Every old row survives additive migration: ${entry.key}',
              );
            }
            expect(
              await upgraded.read(
                (sql) => sql.rawQuery('PRAGMA foreign_key_check'),
              ),
              isEmpty,
            );
            expect(
              (await upgraded.read(
                (sql) => sql.rawQuery('PRAGMA quick_check'),
              )).single.values.single,
              'ok',
            );
            final current = AppServices(upgraded);
            await current.management.unlock('1730');
            expect(
              (await upgraded.read(
                (sql) => sql.rawQuery('PRAGMA user_version'),
              )).single.values.single,
              Schema.version,
            );
            expect(
              await upgraded.read(
                (sql) => sql.query(
                  'products',
                  columns: oldProducts.single.keys.toList(),
                ),
              ),
              oldProducts,
            );
            expect(
              await upgraded.read((sql) => sql.query('stock_batches')),
              oldBatches,
            );
            expect(
              (await current.inventory.detail(id)).quantity,
              oldVersion == 55 ? 1 : 2,
            );
            expect(
              await upgraded.read((sql) => sql.query('lan_receipt_operations')),
              isEmpty,
            );
          } finally {
            await upgraded.close();
          }
        },
      );
    }
  }
}

class _FailingLanLifetime extends LanHostLifetime {
  _FailingLanLifetime(super.platform);
  int starts = 0, stops = 0;
  @override
  Future<void> start({required String title, required String text}) async {
    starts++;
    throw const AppError('m55Unavailable');
  }

  @override
  Future<void> stop() async {
    stops++;
  }
}

final class _LanAppearanceMemory implements AppearanceStore {
  AppearancePreferences? value;
  @override
  Future<AppearancePreferences?> read() async => value;
  @override
  Future<void> write(AppearancePreferences next) async {
    value = next;
  }
}

class _LanAppearanceFixture extends StatelessWidget {
  const _LanAppearanceFixture(this.warehouse);
  final LanWarehouse warehouse;
  @override
  Widget build(BuildContext context) {
    final appearance = context.watch<AppearanceController>();
    return MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: kasirTheme(brightness: Brightness.light),
      darkTheme: kasirTheme(),
      themeMode: appearance.mode,
      builder: appearanceBuilder,
      home: LanWarehouseScreen(workspace: warehouse),
    );
  }
}

/// Loopback contract tests exercise SQL and retry without a visible Android
/// owner screen. The native lifecycle suite tests the production service.
class FixtureLanHostLifetime extends LanHostLifetime {
  FixtureLanHostLifetime(super.platform);
  @override
  Future<void> start({required String title, required String text}) async {}
  @override
  Future<void> stop() async {}
}
