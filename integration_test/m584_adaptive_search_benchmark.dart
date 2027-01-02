import 'dart:convert';
import 'dart:io';
import 'dart:ffi';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/features/cashier/application/cashier_search_trace.dart';
import 'package:kasir_app/app/theme.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/cashier/application/deep_cashier_search.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/product_search_page.dart';
import 'package:kasir_app/features/cashier/presentation/cart_provider.dart';
import 'package:kasir_app/features/cashier/presentation/cashier_screen.dart';
import 'package:kasir_app/features/catalog/domain/deep_search.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/presentation/inventory_screen.dart';
import 'package:kasir_app/features/inventory/presentation/inventory_provider.dart';
import 'package:kasir_app/features/catalog/presentation/live_product_overlay.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/settings/presentation/locale_provider.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import 'support/m5132_benchmark.dart' show addLeaseStats;
import 'support/m584_extra.dart';

const _repetitions = int.fromEnvironment(
  'KASIR_M584_SAMPLES',
  defaultValue: 30,
);
const _barcode = '00584001';
const _queries = ['s', 'z', 'sa', 'xabun', 'sabun'];

/// Run the same encrypted fixture and real cashier UI on baseline and candidate.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated benchmark required');
  }
  testWidgets('M5.8.4 matched search and transaction baseline', (tester) async {
    var samples = 0;
    // M5.7.4 reruns the ordinary catalog tier for the affected eligibility path.
    // The historical benchmark and its stress tiers remain the default.
    final tiers = const bool.fromEnvironment('KASIR_M574_SEARCH_REGRESSION')
        ? [500]
        : const bool.fromEnvironment('KASIR_M584_DIAGNOSTIC')
        ? [10002]
        : [500, 10002, if (Abi.current() == Abi.androidArm) 5000];
    for (final size in tiers) {
      samples += await _runTier(tester, size);
    }
    final result = jsonEncode({'samples': samples, 'tiers': tiers});
    debugPrint('M584_RESULT $result');
  });
}

Future<int> _runTier(WidgetTester tester, int size) async {
  final root = await Directory(await getDatabasesPath()).createTemp('m584_');
  final path = '${root.path}/search.db';
  final platform = KasirPlatform(
    fixtureNamespace: 'test-m51-${DateTime.now().microsecondsSinceEpoch}',
  );
  final leases = <DatabaseLeaseTiming>[];
  final db = DatabaseCoordinator(
    databasePath: path,
    factory: databaseFactory,
    gate: AndroidDatabaseGate(platform),
    encryption: EncryptedDatabase(path, keyName: 'm584', platform: platform),
    onLeaseBreakdown: leases.add,
  );
  final app = AppServices(db, backupPlatform: platform);
  var frames = 0, slowFrames = 0;
  void receive(List<ui.FrameTiming> values) {
    frames += values.length;
    slowFrames += values
        .where((frame) => frame.totalSpan.inMilliseconds > 32)
        .length;
  }

  tester.binding.addTimingsCallback(receive);
  final input = find.descendant(
    of: find.byKey(const ValueKey('cashier-product-search')),
    matching: find.byType(EditableText),
  );
  final deep = find.byKey(const ValueKey('cashier-deep-search'));
  final deepQuery = find.byKey(const ValueKey('cashier-deep-query'));
  final results = find.byWidgetPredicate(
    (widget) => widget is ListTile && widget.key is ValueKey<EntityId>,
  );
  bool visible(Finder finder) => finder.hitTestable().evaluate().isNotEmpty;
  Future<bool> waitFor(bool Function() ready) async {
    final watch = Stopwatch()..start();
    while (!ready() && watch.elapsedMilliseconds < 12000) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await tester.pump();
    }
    return ready();
  }

  Future<void> checkout(CartSnapshot draft) async {
    final sale = await app.checkout.submit(
      draft.id,
      draft.revision,
      CheckoutInput(
        cash: true,
        tender: draft.total,
        tenderRaw: '${draft.total.amountMinor}',
      ),
    );
    expect(sale.total.amountMinor, draft.total.amountMinor);
  }

  try {
    debugPrint('M584_STAGE seed $size');
    await app.management.configure(
      'Synthetic search benchmark',
      '8417',
      '8417',
    );
    await app.management.unlock('8417');
    Future<EntityId> create(String name, String barcode) =>
        app.inventory.create(
          ProductInput(
            name: name,
            barcode: barcode,
            sellingPrice: Rupiah(3500),
          ),
          initialQuantity: 200,
          unitCost: CostAmount.fromRupiah(Rupiah(1000)),
        );
    final soap = await create('Sabun', _barcode);
    final oil = await create('Minyak Sania', '00584002');
    await _seed(db, soap, size);

    for (var i = 0; i < 12; i++) {
      final draft = await app.cart.open();
      var updated = await app.cart.add(draft.id, oil, units: 1 + i % 3);
      if (i % 4 == 0) updated = await app.cart.add(draft.id, soap);
      await checkout(updated);
      await app.cart.next(draft.id);
    }

    Future<List<String>> quick(String query) async => (await app.search.page(
      query,
      order: ProductSearchOrder.adaptive,
    )).items.map((item) => item.name).toList();
    final before = await quick('s');
    await app.search.favoriteSelection((await app.cart.open()).id);
    final after = await quick('s');
    final deepItems = await app.search.deepPage(DeepSearchRequest(query: 's'));
    final corpus = jsonEncode({
      'size': size,
      'schema': db.schemaVersion,
      'empty': before.take(5).toList(),
      'warm': after.take(5).toList(),
      'deep': deepItems.items.take(5).map((item) => item.name).toList(),
      'positives': {
        for (final query in [
          'sabun',
          'sabu',
          'bun',
          'aabun',
          'wabun',
          'dabun',
          'xabun',
          'zabun',
          'eabun',
          'qabun',
          'sbaun',
          'sabbun',
          'sabn',
        ])
          query: (await quick(query)).indexOf('Sabun') + 1,
      },
      'negatives': {
        for (final query in ['jabun', 'mabun', 'xabn', 'xqbun'])
          query: (await quick(query)).indexOf('Sabun') + 1,
      },
    });
    debugPrint('M584_CORPUS $corpus');

    final preferences = await app.settings.preferences();
    final observer = RouteObserver<ModalRoute<dynamic>>();
    tester.testTextInput.register();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppServices>.value(value: app),
          Provider<RouteObserver<ModalRoute<dynamic>>>.value(value: observer),
          ChangeNotifierProvider(
            create: (_) => ManagementSessionProvider(app.management),
          ),
          ChangeNotifierProvider(
            create: (_) => LocaleProvider(app.settings, preferences),
          ),
        ],
        child: MaterialApp(
          navigatorObservers: [observer],
          locale: const Locale('en'),
          theme: kasirTheme(),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const CashierScreen(),
        ),
      ),
    );
    expect(await waitFor(() => visible(input)), isTrue);
    final cart = tester.element(input).read<CartProvider>();
    expect(await waitFor(() => cart.snapshot != null), isTrue);
    final cartRow = find.byKey(ValueKey('cart-row-${soap.value}'));
    debugPrint('M584_STAGE measure $size');

    for (var i = -1; i < _repetitions; i++) {
      // The previous control sale invalidates popularity. Prime the same
      // existing cache path outside both builds' timed work.
      await app.search.favoriteSelection(cart.snapshot!.id);
      for (final query in _queries) {
        await tester.enterText(input, '');
        expect(await waitFor(() => !visible(results)), isTrue);
        leases.clear();
        final quickWatch = Stopwatch()..start();
        final trace = <String, int>{};
        if (CashierSearchTrace.enabled) {
          CashierSearchTrace.onPhase = (phase) {
            trace.putIfAbsent(phase, () => quickWatch.elapsedMicroseconds);
          };
        }
        await tester.enterText(input, query);
        final quickReady = await waitFor(() => visible(results));
        final sample = <String, Object?>{
          'size': size,
          'query': query,
          'sample': i,
        };
        if (quickReady) {
          sample['quickUs'] = quickWatch.elapsedMicroseconds;
          addLeaseStats(sample, 'quick', leases);
          expect(await waitFor(() => visible(deep)), isTrue);
          leases.clear();
          final deepWatch = Stopwatch()..start();
          await tester.tap(deep);
          await tester.pump();
          final deepReady = await waitFor(
            () => visible(deepQuery) && visible(results),
          );
          if (deepReady) {
            sample['deepUs'] = deepWatch.elapsedMicroseconds;
            addLeaseStats(sample, 'deep', leases);
          } else {
            sample['deepTimeout'] = true;
          }
          if (deepQuery.evaluate().isNotEmpty) {
            await tester.pageBack();
            expect(await waitFor(() => visible(input)), isTrue);
          }
        } else {
          sample['quickTimeout'] = true;
        }
        if (CashierSearchTrace.enabled) {
          CashierSearchTrace.onPhase = null;
          debugPrint(
            'M584_TRACE ${jsonEncode({'q': query, 'i': i, 'us': trace})}',
          );
        }
        if (i >= 0) debugPrint('M510_SAMPLE ${jsonEncode(sample)}');
      }

      await tester.enterText(input, _barcode);
      leases.clear();
      final scan = Stopwatch()..start();
      await tester.testTextInput.receiveAction(TextInputAction.search);
      final scanReady = await waitFor(() => cartRow.evaluate().isNotEmpty);
      final sample = <String, Object?>{
        'size': size,
        'query': 'operations',
        'sample': i,
      };
      if (scanReady) {
        sample['scanUs'] = scan.elapsedMicroseconds;
        addLeaseStats(sample, 'scan', leases);
        final draft = await app.cart.open();
        leases.clear();
        final commit = Stopwatch()..start();
        await checkout(draft);
        sample['commitUs'] = commit.elapsedMicroseconds;
        addLeaseStats(sample, 'commit', leases);
        expect(await cart.next(), isTrue);
      } else {
        sample['scanTimeout'] = true;
      }
      if (i >= 0) debugPrint('M510_SAMPLE ${jsonEncode(sample)}');
      expect(scanReady, isTrue);
    }
    // Use the production overlay and its actual debounce, authorization and
    // top twelve. A provider result alone is not a usable rendered row.
    debugPrint('M584_STAGE warehouse $size');
    final context = tester.element(input);
    expect(
      await context.read<ManagementSessionProvider>().unlock('8417'),
      isTrue,
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    if (!context.mounted) throw StateError('Cashier unmounted');
    Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => const InventoryScreen()));
    final field = find.descendant(
      of: find.descendant(
        of: find.byType(InventoryScreen),
        matching: find.byType(LiveProductOverlay),
      ),
      matching: find.byType(EditableText),
    );
    expect(await waitFor(() => field.evaluate().length == 1), isTrue);
    final state = tester.element(field).read<InventoryProvider>();
    expect(await waitFor(() => !state.paging.isLoading), isTrue);
    expect(state.paging.error, isNull);
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    final startFrames = frames, startSlow = slowFrames;
    for (var i = -1; i < _repetitions; i++) {
      for (final query in _queries) {
        await tester.enterText(field, '');
        await tester.pump();
        expect(state.suggestions, isEmpty);
        leases.clear();
        final watch = Stopwatch()..start();
        await tester.enterText(field, query);
        final ready = await waitFor(
          () =>
              state.liveQuery == query &&
              !state.suggestionsLoading &&
              state.suggestions.isNotEmpty &&
              visible(
                find.byKey(
                  ValueKey(
                    'warehouse-suggestion-${state.suggestions.first.id.value}',
                  ),
                ),
              ),
        );
        final sample = <String, Object?>{
          'size': size,
          'query': query,
          'sample': i,
          if (ready)
            'warehouseUs': watch.elapsedMicroseconds
          else
            'warehouseTimeout': true,
          'profile': state.suggestionSchedule.performance.profile.name,
        };
        addLeaseStats(sample, 'warehouse', leases);
        if (i >= 0) debugPrint('M584_WAREHOUSE ${jsonEncode(sample)}');
        expect(state.suggestionError, isNull);
        if (ready) {
          final first = state.suggestions.first.id;
          if (query == 's') expect(first, oil);
          if (query.endsWith('abun')) expect(first, soap);
        }
      }
    }
    debugPrint(
      'M584_WAREHOUSE_FRAMES ${jsonEncode({'size': size, 'frames': frames - startFrames, 'slow': slowFrames - startSlow})}',
    );
    if (size == 10002 && !const bool.fromEnvironment('KASIR_M584_DIAGNOSTIC')) {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      debugPrint('M584_STAGE extra $size');
      await additionalSearchEvidence(app, soap, oil);
    }
    final integrity = await db.read(
      (sql) async => (
        await sql.rawQuery('PRAGMA quick_check'),
        await sql.rawQuery('PRAGMA foreign_key_check'),
      ),
    );
    expect(integrity.$1.single.values.single, 'ok');
    expect(integrity.$2, isEmpty);
    final metrics = jsonEncode({
      'size': size,
      'frames': frames,
      'framesOver32ms': slowFrames,
      'peakRssBytes': ProcessInfo.maxRss,
    });
    debugPrint('M584_INTEGRITY $metrics');
    return (_queries.length + 1) * _repetitions;
  } finally {
    tester.binding.removeTimingsCallback(receive);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    app.photoLoader?.dispose();
    app.productPhotos?.dispose();
    await db.close();
    await root.delete(recursive: true);
    await platform.removeSecret('m584');
  }
}

Future<void> _seed(
  DatabaseCoordinator db,
  EntityId templateId,
  int size,
) async {
  final template = await db.read(
    (sql) async => (await sql.query(
      'products',
      where: 'id=?',
      whereArgs: [templateId.value],
    )).single,
  );
  final words = [
    'Sirup',
    'Sereal',
    'Deterjen',
    'Kopi',
    'Air',
    'Beras',
    'Teh',
    'Roti',
    'Gula',
    'Pasta',
  ];
  for (var start = 2; start < size; start += 200) {
    await db.transaction((sql) async {
      final batch = sql.batch();
      for (var i = start; i < size && i < start + 200; i++) {
        final id = '58400000-0000-4000-8000-${i.toString().padLeft(12, '0')}';
        final name = i == 2
            ? 'Zaitun'
            : '${words[i % words.length]} Display $i';
        final normalized = normalizeName(name);
        batch.insert('products', {
          ...template,
          'last_warehouse_managed_at': i % 4 == 0
              ? null
              : (template['created_at'] as int) - 60000 * (1 + i % 1440),
          'id': id,
          'sku': 'BENCH-$i',
          'barcode': '584${i.toString().padLeft(8, '0')}',
          'name': name,
          'normalized_name': normalized,
          'compact_name': normalized.replaceAll(' ', ''),
          'stock_tracking_enabled': i % 11 == 0 ? 1 : 0,
          'stock_quantity': i % 11 == 0 ? 0 : 999,
          'inventory_value_micros': 0,
          'cost_complete': i % 11 == 0 ? 1 : 0,
          'reference_cost_micros': null,
        });
        if (i % 13 == 0) {
          batch.insert('product_aliases', {
            'product_id': id,
            'normalized_alias': 'market choice $i',
          });
        }
      }
      await batch.apply(noResult: true);
    });
  }
}
