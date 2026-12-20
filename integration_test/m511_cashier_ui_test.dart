import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/theme.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/application/cashier_search_trace.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/presentation/cart_provider.dart';
import 'package:kasir_app/features/cashier/presentation/cashier_screen.dart';
import 'package:kasir_app/features/cashier/presentation/deep_cashier_search_screen.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/features/settings/presentation/locale_provider.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';

import 'support/encrypted_fixture_factory.dart';
import 'package:kasir_app/features/tax/application/tax_store.dart';

const _backgroundCatalogSize = int.fromEnvironment(
  'KASIR_M511_CATALOG_SIZE',
  defaultValue: 10000,
);
const _plainCode = '000511001';
const _baseCode = '000511002';
const _packCode = '000511003';
const _cartonCode = '000511004';
const _samples = 20;
const _searchOnly = bool.fromEnvironment('KASIR_M511_SEARCH_ONLY');
const _taxSearch = bool.fromEnvironment('KASIR_M514_TAX_SEARCH');
const _trace = CashierSearchTrace.enabled;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated retained fixture required');
  }
  testWidgets('M511 scan to rendered cart on SQLCipher at 10,002 SKUs', (
    tester,
  ) async {
    tester.testTextInput.register();
    final factory = EncryptedFixtureFactory();
    final root = await Directory(
      await factory.getDatabasesPath(),
    ).createTemp('m511_cashier_ui_');
    final path = '${root.path}/m5_regression_511_10000.db';
    DatabaseCoordinator open(int schemaVersion) => DatabaseCoordinator(
      factory: factory,
      databasePath: path,
      schemaVersion: schemaVersion,
    );
    var db = open(67);
    var app = AppServices(db);
    final numbers = <String, Object?>{};
    try {
      await app.management.configure('SYNTHETIC M511 UI', '0001', '0001');
      await app.management.unlock('0001');
      await app.settings.applyStoreProfile(
        await app.settings.previewStoreProfile(
          template: StoreProfileTemplate.growing,
        ),
      );
      final plain = await app.inventory.create(
        ProductInput(
          name: 'Synthetic Plain',
          barcode: _plainCode,
          sellingPrice: Rupiah(3000),
        ),
        initialQuantity: 1000,
        unitCost: CostAmount.fromRupiah(Rupiah(1000)),
      );
      final mixed = await app.inventory.create(
        ProductInput(
          name: 'Synthetic Spring Water',
          barcode: _baseCode,
          sellingPrice: Rupiah(3000),
        ),
        initialQuantity: 1000,
        unitCost: CostAmount.fromRupiah(Rupiah(1000)),
      );
      await _seedCatalog(db, plain);
      debugPrint('M511_UI_STAGE V67 fixture ready');
      if (_trace) {
        await _measureSeries(
          tester,
          app,
          plain,
          mixed,
          'v67',
          'synthetic spring water',
          count: 6,
        );
      }
      if (!_searchOnly) {
        await _showCashier(tester, app);
        numbers['v67Base'] = await _scans(tester, plain, _plainCode, 1, 3000);
        debugPrint('M511_UI_STAGE V67 base ${jsonEncode(numbers['v67Base'])}');
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await app.cart.remove((await app.cart.open()).id);
      }
      await db.close();

      db = open(68);
      app = AppServices(db);
      await app.management.unlock('0001');
      await app.inventory.edit(
        mixed,
        ProductInput(
          name: 'Synthetic Spring Water',
          barcode: _baseCode,
          baseUnit: 'Bottle',
          sellingPrice: Rupiah(3000),
          units: [
            ProductUnitInput(
              label: 'Pack',
              factor: 6,
              barcode: _packCode,
              price: Rupiah(16000),
            ),
            ProductUnitInput(
              label: 'Carton',
              factor: 24,
              barcode: _cartonCode,
              price: Rupiah(60000),
            ),
          ],
        ),
        (await app.inventory.detail(mixed)).revision,
      );
      await _seedUnits(db);
      debugPrint('M511_UI_STAGE V68 fixture ready');
      if (_trace) {
        await _measureSeries(
          tester,
          app,
          plain,
          mixed,
          'v68Common',
          'synthetic spring water',
          count: 6,
        );
        await _measureSeries(
          tester,
          app,
          plain,
          mixed,
          'v68Unit',
          'synthetic spring water carton',
          count: _samples,
        );
        _report({'phaseTrace': true});
        return;
      }
      if (_taxSearch) {
        await db.close();
        for (final schema in [71, 72]) {
          db = open(schema);
          app = AppServices(db);
          await app.management.unlock('0001');
          if (schema == 71) {
            final draft = await app.cart.open();
            await app.cart.add(draft.id, plain);
            await app.cart.add(draft.id, mixed);
          } else {
            final settings = TaxSettings(app.paymentSettings);
            final profile = await settings.load();
            profile
              ..enabled = true
              ..pkp = PkpStatus.pkp
              ..fallback = 'ppn'
              ..admin = 'outside';
            profile.rules.add(
              const TaxRule(
                'ppn',
                'PPN',
                TaxKind.ppn,
                1200,
                from: 1738368000000,
                numerator: 11,
                denominator: 12,
              ),
            );
            final preview = await settings.preview(profile, {});
            await settings.confirm(profile, {}, preview.proof);
            expect((await app.cart.open()).tax!.parts.length, 2);
          }
          await _showCashier(tester, app);
          final evidence = await _searchSamples(tester, mixed);
          debugPrint(
            'M510_SAMPLE ${jsonEncode({'schema': schema, ...evidence})}',
          );
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await db.close();
        }
        _report({'samples': 2, 'repetitions': _samples});
        return;
      }
      if (_searchOnly) {
        final draft = await app.cart.open();
        await app.cart.add(draft.id, plain);
        await app.cart.add(draft.id, mixed);
      }
      await _showCashier(tester, app);
      if (_searchOnly) {
        _report(await _searchSamples(tester, mixed));
        return;
      }
      numbers['v68Base'] = await _scans(tester, plain, _plainCode, 1, 3000);
      numbers['v68MultisatuanBase'] = await _scans(
        tester,
        mixed,
        _baseCode,
        1,
        3000,
      );
      numbers['v68Pack'] = await _scans(tester, mixed, _packCode, 6, 16000);
      numbers['v68Carton'] = await _scans(
        tester,
        mixed,
        _cartonCode,
        24,
        60000,
      );
      debugPrint('M511_UI_STAGE exact scan results ${jsonEncode(numbers)}');

      final search = await _measureSearch(tester, mixed);
      numbers['quickToResultUs'] = search.quick;
      numbers['deepToResultUs'] = search.deep;
      final cart = await app.cart.open();
      final submit = Stopwatch()..start();
      final sale = await app.checkout.submit(
        cart.id,
        cart.revision,
        const CheckoutInput(),
      );
      numbers['serviceCheckoutUs'] = submit.elapsedMicroseconds;
      expect(sale.total.amountMinor, cart.total.amountMinor);
      expect((await app.inventory.detail(mixed)).quantity, 349);
      expect(tester.takeException(), isNull);
      _report(numbers);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
      await factory.deleteDatabase(path);
      await root.delete(recursive: true);
    }
  });
}

Future<Map<String, Object?>> _searchSamples(
  WidgetTester tester,
  EntityId product,
) async {
  final quick = <int>[], deep = <int>[];
  for (var attempt = 0; attempt <= _samples; attempt++) {
    final sample = await _measureSearch(tester, product);
    quick.add(sample.quick);
    deep.add(sample.deep);
    Navigator.of(tester.element(_deepQuery)).pop();
    await _ready(tester, _hasSearchFocus, 'Return from Global search');
    await tester.enterText(_search, '');
    await tester.pump();
  }
  expect(tester.takeException(), isNull);
  return {'quick': _summary(quick), 'deep': _summary(deep)};
}

Future<void> _measureSeries(
  WidgetTester tester,
  AppServices app,
  EntityId plain,
  EntityId mixed,
  String scenario,
  String query, {
  required int count,
}) async {
  final draft = await app.cart.open();
  if (draft.lines.isEmpty) {
    await app.cart.add(draft.id, plain);
    await app.cart.add(draft.id, mixed);
  }
  await _showCashier(tester, app);
  for (var attempt = 0; attempt <= count; attempt++) {
    final phases = <(String, int)>[];
    final watch = Stopwatch()..start();
    CashierSearchTrace.onPhase = (phase) {
      phases.add((phase, watch.elapsedMicroseconds));
    };
    try {
      final sample = await _measureSearch(tester, mixed, query: query);
      Navigator.of(tester.element(_deepQuery)).pop();
      await _ready(tester, _hasSearchFocus, 'Return from Global search');
      await tester.enterText(_search, '');
      await tester.pump();
      debugPrint(
        'M511_TRACE_SAMPLE $scenario $attempt ${sample.quick} ${sample.deep}',
      );
      for (final (index, chunk) in Iterable.generate(
        (phases.length + 7) ~/ 8,
        (i) => phases.skip(i * 8).take(8),
      ).indexed) {
        debugPrint(
          'M511_TRACE_PHASE $scenario $attempt $index ${jsonEncode([
            for (final (phase, time) in chunk) [phase, time],
          ])}',
        );
      }
    } finally {
      CashierSearchTrace.onPhase = null;
    }
  }
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

void _report(Map<String, Object?> numbers) => debugPrint(
  'M511_UI_RESULT ${jsonEncode({'catalogSkus': _backgroundCatalogSize + 2, 'configuredUnits': _backgroundCatalogSize * 2 + 2, ...numbers})}',
);

final _deepQuery = find.byKey(const ValueKey('cashier-deep-query'));

Future<({int quick, int deep})> _measureSearch(
  WidgetTester tester,
  EntityId product, {
  String query = 'synthetic spring water carton',
}) async {
  await _ready(tester, _hasSearchFocus, 'Focus search with active cart');
  final result = find.byKey(ValueKey(product));
  final seeAll = find.byKey(const ValueKey('cashier-deep-search'));
  final quick = Stopwatch()..start();
  CashierSearchTrace.mark('ui.quick.input');
  await tester.enterText(_search, query);
  await _ready(
    tester,
    () =>
        seeAll.hitTestable().evaluate().isNotEmpty &&
        result.hitTestable().evaluate().isNotEmpty,
    'Quick result and Global search button',
  );
  quick.stop();
  CashierSearchTrace.mark('ui.quick.result');
  await tester.tap(seeAll);
  CashierSearchTrace.mark('ui.deep.tap');
  final deep = Stopwatch()..start();
  final deepResult = find.descendant(
    of: find.byType(DeepCashierSearchScreen),
    matching: result,
  );
  await _ready(
    tester,
    () => _deepQuery.evaluate().isNotEmpty && deepResult.evaluate().isNotEmpty,
    'Deep result',
  );
  CashierSearchTrace.mark('ui.deep.result');
  return (quick: quick.elapsedMicroseconds, deep: deep.elapsedMicroseconds);
}

Future<void> _showCashier(WidgetTester tester, AppServices app) async {
  final settings = await app.settings.preferences();
  final observer = RouteObserver<ModalRoute<dynamic>>();
  await tester.pumpWidget(
    MultiProvider(
      key: UniqueKey(),
      providers: [
        Provider<AppServices>.value(value: app),
        Provider<RouteObserver<ModalRoute<dynamic>>>.value(value: observer),
        ChangeNotifierProvider(
          create: (_) => ManagementSessionProvider(app.management),
        ),
        ChangeNotifierProvider(
          create: (_) => LocaleProvider(app.settings, settings),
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
}

final _search = find.descendant(
  of: find.byKey(const ValueKey('cashier-product-search')),
  matching: find.byType(EditableText),
);

bool _hasSearchFocus() =>
    _search.evaluate().singleOrNull?.widget is EditableText &&
    (_search.evaluate().single.widget as EditableText).focusNode.hasFocus;

Future<void> _ready(
  WidgetTester tester,
  bool Function() condition,
  String action,
) async {
  final clock = Stopwatch()..start();
  while (!condition() && clock.elapsed < const Duration(seconds: 15)) {
    await Future<void>.delayed(const Duration(milliseconds: 12));
    await tester.pump();
  }
  expect(condition(), isTrue, reason: action);
}

/// The stopwatch starts at the same IME search action on both schema versions
/// and stops when the priced quantity is present after a Flutter frame.
Future<Map<String, int>> _scans(
  WidgetTester tester,
  EntityId product,
  String code,
  int factor,
  int price,
) async {
  final item = find.byKey(ValueKey('cart-row-${product.value}'));
  CartLine? line() => item
      .evaluate()
      .singleOrNull
      ?.read<CartProvider>()
      .snapshot
      ?.lines
      .where((line) => line.product.id == product)
      .singleOrNull;
  await _ready(tester, _hasSearchFocus, 'Focus barcode field');
  var quantity = line()?.quantity ?? 0;
  var lineTotal = line()?.total.amountMinor ?? 0;
  final times = <int>[];
  for (var sample = 0; sample <= _samples; sample++) {
    await _ready(tester, _hasSearchFocus, 'Focus barcode field');
    await tester.enterText(_search, code);
    final clock = Stopwatch()..start();
    await tester.testTextInput.receiveAction(TextInputAction.search);
    quantity += factor;
    lineTotal += price;
    await _ready(tester, () => line()?.quantity == quantity, 'Add $code');
    times.add(clock.elapsedMicroseconds);
    expect(line()!.total.amountMinor, lineTotal);
    expect(find.byType(AlertDialog), findsNothing);
  }
  return _summary(times);
}

Map<String, int> _summary(List<int> times) {
  final first = times.removeAt(0);
  times.sort();
  return {
    'coldUs': first,
    'samples': times.length,
    'medianUs': (times[9] + times[10]) ~/ 2,
    'p95Us': times[18],
    'maxUs': times.last,
  };
}

/// Fixtures use bounded set-based inserts and the real SKU projection so all
/// standard search triggers and indexes are exercised during setup.
Future<void> _seedCatalog(DatabaseCoordinator db, EntityId template) async {
  final seed = await db.read(
    (sql) async => (await sql.query(
      'products',
      where: 'id=?',
      whereArgs: [template.value],
    )).single,
  );
  final columns = seed.keys.toList();
  const replacements = {
    'id': "'51100000-0000-4000-8000-' || printf('%012d', n)",
    'name': "'Background catalog ' || n",
    'normalized_name': "'background catalog ' || n",
    'compact_name': "'backgroundcatalog' || n",
    'sku': "'M511-BACKGROUND-' || printf('%06d', n)",
    'barcode': 'NULL',
    'stock_quantity': '0',
    'inventory_value_micros': '0',
  };
  final fields = columns.map((name) => '"$name"').join(',');
  final expressions = columns
      .map((name) => replacements[name] ?? '?')
      .join(',');
  for (var offset = 0; offset < _backgroundCatalogSize; offset += 1000) {
    await db.transaction(
      (sql) => sql.rawInsert(
        '''
      WITH RECURSIVE seq(n) AS (VALUES(?) UNION ALL SELECT n+1 FROM seq WHERE n<?)
      INSERT INTO products($fields) SELECT $expressions FROM seq
      ''',
        [
          offset + 1,
          (offset + 1000).clamp(0, _backgroundCatalogSize),
          for (final name in columns)
            if (!replacements.containsKey(name)) seed[name],
        ],
      ),
    );
  }
}

Future<void> _seedUnits(DatabaseCoordinator db) async {
  for (var offset = 0; offset < _backgroundCatalogSize; offset += 1000) {
    await db.transaction(
      (sql) => sql.rawInsert(
        '''
      WITH RECURSIVE seq(n) AS (VALUES(?) UNION ALL SELECT n+1 FROM seq WHERE n<?),
      factors(factor, label) AS (VALUES(6, 'Pack'), (24, 'Carton'))
      INSERT INTO product_units(id,product_id,label,factor,purchase_enabled,sale_enabled)
      SELECT printf('51100%03d-0000-4000-8000-%012d', factor, n),
        printf('51100000-0000-4000-8000-%012d', n), label, factor, 1, 1
      FROM seq CROSS JOIN factors
      ''',
        [offset + 1, (offset + 1000).clamp(0, _backgroundCatalogSize)],
      ),
    );
  }
}
