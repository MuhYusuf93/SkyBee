import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/cashier/application/deep_cashier_search.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/product_search_page.dart';
import 'package:kasir_app/features/cashier/presentation/cashier_favorites_sheet.dart';
import 'package:kasir_app/features/cashier/presentation/product_search_provider.dart';
import 'package:kasir_app/features/catalog/domain/deep_search.dart';
import 'package:kasir_app/l10n/app_localizations.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

const _samples = 20;
const _togglesPerLayout = 32;
const _coldOnly = bool.fromEnvironment('KASIR_E1_COLD_PROFILE');
const _coldSamples = 12;
const _query = 'arabika';
const _group = '00000000-0000-4000-8000-000000000001';
const _clockTime = '2026-12-14T10:00:00Z';

String _id(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

void _check(bool condition, String evidence) {
  if (!condition) throw StateError(evidence);
}

Map<String, Object> _summary(List<int> micros) {
  _check(micros.isNotEmpty, 'No timing samples');
  final sorted = [...micros]..sort();
  final n = sorted.length;
  return {
    'n': n,
    'median_us': (sorted[(n - 1) ~/ 2] + sorted[n ~/ 2]) ~/ 2,
    'p95_us': sorted[(n * .95).ceil() - 1],
    'max_us': sorted.last,
  };
}

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  final nonce = RegExp(
    r'^m5_acceptance_(\d{13})\.db$',
  ).firstMatch(DatabaseCoordinator.androidDatabaseName)?.group(1);
  if (!kProfileMode ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      nonce == null) {
    throw StateError('Isolated profile build required');
  }
  final databases = Directory(await getDatabasesPath());
  final directory = Directory('${databases.path}/m572-e1-$nonce');
  _check(!directory.existsSync(), 'Fixture already exists');
  directory.createSync();
  final platform = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
  final result = <String, Object>{'mode': 'profile'};
  final content = ValueNotifier<Widget>(const Text('Synthetic profile'));
  runApp(
    MaterialApp(
      locale: const Locale('id'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SafeArea(
          child: ValueListenableBuilder(
            valueListenable: content,
            builder: (_, body, _) => body,
          ),
        ),
      ),
    ),
  );
  await binding.waitUntilFirstFrameRasterized;
  var stage = 'prepare';
  try {
    for (final total in _coldOnly ? [10000] : [1000, 10000]) {
      stage = 'catalogue-$total';
      final keyName = 'profile-$total';
      final path = '${directory.path}/$keyName.db';
      AppServices open() => AppServices(
        DatabaseCoordinator(
          factory: databaseFactory,
          databasePath: path,
          encryption: EncryptedDatabase(
            path,
            keyName: keyName,
            platform: platform,
          ),
        ),
        clock: StoreClock(now: () => DateTime.parse(_clockTime)),
        backupPlatform: platform,
      );

      final seed = open();
      late final CartSnapshot cart;
      try {
        cart = await _seed(seed, total);
      } finally {
        await seed.database.close();
      }
      if (_coldOnly) {
        result['$total'] = await _coldProfile(open);
        continue;
      }
      final app = open();
      try {
        result['$total'] = await _measure(app, cart, content);
        await app.database.read((db) async {
          await EncryptedDatabase.requireCipher(db);
          await DatabaseValidation.integrity(db);
          _check(await db.getVersion() == 64, 'Unexpected schema');
        });
        debugPrint('E1 PROFILE verified $total SKU');
      } finally {
        await app.database.close();
      }
    }
    result['result'] = 'PASS';
  } on Object catch (error, stack) {
    debugPrint('E1 PROFILE $stage: $error\n$stack');
    result.addAll({
      'result': 'FAIL',
      'stage': stage,
      'errorType': '${error.runtimeType}',
    });
  } finally {
    try {
      for (final total in [1000, 10000]) {
        await platform.removeSecret('profile-$total');
      }
      await directory.delete(recursive: true);
    } on Object {
      result.addAll({'result': 'FAIL', 'cleanup': false});
    }
    await File(
      '${databases.parent.path}/cache/m572-e1-$nonce.json',
    ).writeAsString(jsonEncode(result), flush: true);
  }
}

Future<CartSnapshot> _seed(AppServices app, int total) async {
  await app.management.configure('Synthetic profile store', '7777', '7777');
  await app.database.transaction((sql) async {
    await sql.insert('product_groups', {'id': _group, 'name': 'Kopi Arabika'});
    for (var first = 0; first < total; first += 100) {
      final batch = sql.batch();
      for (var i = first; i < first + 100; i++) {
        final id = _id(i + 100);
        final grouped = i < 120;
        final name = grouped
            ? 'Kopi Arabika pilihan varian kemasan isi ulang $i'
            : 'Produk kategori ${i % 95} varian sintetis $i';
        batch.insert('products', {
          'id': id,
          'sku': 'E1-$i',
          'name': name,
          'normalized_name': name.toLowerCase(),
          'compact_name': name.toLowerCase().replaceAll(' ', ''),
          'selling_price_rupiah': 12000 + i,
          'stock_quantity': 80,
          'created_at': 1,
          'updated_at': 1,
          if (grouped) 'product_group_id': _group,
          if (grouped) ...{'size_milli': (500 + i) * 1000, 'size_unit': 'g'},
        });
        batch.insert('stock_batches', {
          'id': _id(20000 + i),
          'product_id': id,
          'received_quantity': 80,
          'remaining_quantity': 80,
          'received_at': 1,
        });
      }
      await batch.commit(noResult: true);
    }
  }, inventoryChanged: true);
  var cart = await app.cart.open();
  for (var receipt = 0; receipt < 3; receipt++) {
    for (var i = 0; i < 8; i++) {
      cart = await app.cart.add(cart.id, EntityId(_id(i + 100)));
    }
    await app.checkout.submit(
      cart.id,
      cart.revision,
      const CheckoutInput(mode: PaymentMode.paid),
    );
    cart = await app.cart.next(cart.id);
  }
  for (var i = 0; i < 16; i++) {
    cart = await app.cart.add(cart.id, EntityId(_id(i + 100)));
  }
  _check(cart.lines.length == 16, 'Expected 16 persisted cart lines');
  return cart;
}

Future<Map<String, Object>> _measure(
  AppServices app,
  CartSnapshot cart,
  ValueNotifier<Widget> content,
) async {
  final binding = SchedulerBinding.instance;
  final search = ProductSearchProvider(
    app.search,
    order: ProductSearchOrder.adaptive,
  );

  final result = <String, Object>{'cart_lines': cart.lines.length};
  try {
    result['first_quick'] = _summary([
      await _firstAvailable(search, () => search.change(_query)),
    ]);
    // Drain the final rank read before starting the next independent sample.
    Future<void> drain() async {
      await Future<void>.delayed(const Duration(milliseconds: 60));
      await app.database.read((_) async {});
    }

    Future<List<int>> refocus(List<String?> mutations) async {
      final samples = <int>[];
      for (final column in mutations) {
        await drain();
        search.setQuickSearchFocus(false);
        if (column != null) {
          await app.database.transaction((sql) async {
            if (column == 'stock') {
              await sql.rawUpdate(
                'UPDATE stock_batches SET remaining_quantity = '
                'remaining_quantity - 1 WHERE product_id=?',
                [_id(100)],
              );
              await sql.rawUpdate(
                'UPDATE products SET stock_quantity = '
                'stock_quantity - 1 WHERE id=?',
                [_id(100)],
              );
            } else if (column == 'price') {
              await sql.rawUpdate(
                'UPDATE products SET selling_price_rupiah = '
                'selling_price_rupiah + 1 WHERE id=?',
                [_id(100)],
              );
            } else {
              final name = 'Kopi Arabika varian ${samples.length} pilihan baru';
              await sql.update(
                'products',
                {
                  'name': name,
                  'normalized_name': name.toLowerCase(),
                  'compact_name': name.toLowerCase().replaceAll(' ', ''),
                },
                where: 'id=?',
                whereArgs: [_id(101)],
              );
            }
          }, inventoryChanged: true);
        }
        samples.add(
          await _firstAvailable(search, () => search.setQuickSearchFocus(true)),
        );
      }
      return samples;
    }

    result['refocus_warm'] = _summary(
      await refocus(List.filled(_samples, null)),
    );
    for (final column in ['stock', 'price', 'catalogue']) {
      result['refocus_$column'] = _summary(
        await refocus(List.filled(_samples, column)),
      );
    }
    search.setQuickSearchFocus(false);
    await drain();

    for (final (scope, request) in [
      ('global', DeepSearchRequest(query: _query)),
      (
        'scoped',
        DeepSearchRequest(groupId: EntityId(_group), rankingHint: _query),
      ),
    ]) {
      final samples = <int>[];
      for (var i = 0; i <= _samples; i++) {
        final clock = Stopwatch()..start();
        final page = await app.search.deepPage(request);
        _check(page.items.isNotEmpty, 'Empty $scope result');
        samples.add(clock.elapsedMicroseconds);
      }
      result['${scope}_first'] = _summary(samples.take(1).toList());
      result['${scope}_warm'] = _summary(samples.skip(1).toList());
    }
    _check(
      (await app.cart.read(cart.id)).revision == cart.revision,
      'Cart changed',
    );
    final favoritesQuery = Stopwatch()..start();
    final items = await app.search.favoriteSelection(cart.id);
    result['favorites_query'] = _summary([favoritesQuery.elapsedMicroseconds]);
    _check(
      items.items.length == 8,
      'Expected eight organically ranked fixture products',
    );
    final expanded = ValueNotifier(false);
    final data = Future.value(items);
    final frames = <int, FrameTiming>{};
    final layouts = <int, bool>{};
    void record(List<FrameTiming> batch) {
      for (final frame in batch) {
        frames[frame.frameNumber] = frame;
      }
    }

    content.value = SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ValueListenableBuilder(
        valueListenable: expanded,
        builder: (_, value, _) => CashierFavoritesBar(
          draft: cart,
          expanded: value,
          onToggle: () => expanded.value = !value,
          load: (_) => data,
          onAdd: (_) {},
        ),
      ),
    );
    for (var i = 0; i < 8; i++) {
      expanded.value = !expanded.value;
      await binding.endOfFrame;
      await Future<void>.delayed(const Duration(milliseconds: 60));
    }
    binding.addTimingsCallback(record);
    try {
      for (var i = 0; i < _togglesPerLayout * 2; i++) {
        expanded.value = !expanded.value;
        await binding.endOfFrame;
        layouts[binding.platformDispatcher.frameData.frameNumber] =
            expanded.value;
        await Future<void>.delayed(const Duration(milliseconds: 60));
      }
      await Future<void>.delayed(const Duration(seconds: 2));
    } finally {
      binding.removeTimingsCallback(record);
      content.value = const Text('Synthetic profile');
      await binding.endOfFrame;
      expanded.dispose();
    }
    for (final (name, expanded) in [('compact', false), ('expanded', true)]) {
      final samples = [
        for (final entry in layouts.entries)
          if (entry.value == expanded) ?frames[entry.key],
      ];
      _check(samples.length >= 26, 'Insufficient $name frame samples');
      result[name] = {
        'build': _summary(
          samples.map((f) => f.buildDuration.inMicroseconds).toList(),
        ),
        'raster': _summary(
          samples.map((f) => f.rasterDuration.inMicroseconds).toList(),
        ),
        'over_16_67ms': samples
            .where(
              (f) =>
                  f.buildDuration.inMicroseconds > 16667 ||
                  f.rasterDuration.inMicroseconds > 16667,
            )
            .length,
      };
    }
    return result;
  } finally {
    search.dispose();
  }
}

Future<int> _firstAvailable(
  ProductSearchProvider search,
  VoidCallback trigger,
) async {
  final visible = Completer<void>();
  void listen() {
    if (visible.isCompleted || search.loading) return;
    if (search.error != null) {
      visible.completeError(StateError(search.error!));
    } else if (search.results.isNotEmpty) {
      visible.complete();
    }
  }

  search.addListener(listen);
  final clock = Stopwatch()..start();
  try {
    trigger();
    await visible.future.timeout(const Duration(seconds: 25));
    return clock.elapsedMicroseconds;
  } finally {
    search.removeListener(listen);
  }
}

/// Paired cold-connection reads separate reopen cost from search after open.
/// The same process and corpus are reused, so OS storage caches can be warm.
Future<Map<String, Object>> _coldProfile(AppServices Function() open) async {
  final cold = <int>[], openOnly = <int>[], preopened = <int>[];
  for (var i = 0; i < _coldSamples; i++) {
    for (final preopen in [false, true]) {
      final app = open();
      final search = ProductSearchProvider(
        app.search,
        order: ProductSearchOrder.adaptive,
      );
      try {
        if (preopen) {
          final clock = Stopwatch()..start();
          await app.database.read((_) async {});
          openOnly.add(clock.elapsedMicroseconds);
        }
        final sample = await _firstAvailable(
          search,
          () => search.change(_query),
        );
        (preopen ? preopened : cold).add(sample);
      } finally {
        search.dispose();
        await app.database.close();
      }
    }
  }
  return {
    'cold_quick': _summary(cold),
    'cold_open': _summary(openOnly),
    'preopened_quick': _summary(preopened),
  };
}
