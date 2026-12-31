import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/theme.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/cashier/application/cashier_search_trace.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/presentation/cashier_screen.dart';
import 'package:kasir_app/features/cashier/presentation/cart_provider.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/settings/presentation/locale_provider.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

const _catalogSize = int.fromEnvironment(
  'KASIR_M5132_SKUS',
  defaultValue: 10000,
);
const _samples = int.fromEnvironment('KASIR_M5132_SAMPLES', defaultValue: 60);
const _searchSamples = int.fromEnvironment(
  'KASIR_M5132_SEARCH_SAMPLES',
  defaultValue: 24,
);
const _mainName = 'Orbit Citrus Sparkling Drink';
const _barcode = '00513201';
const _capture = bool.fromEnvironment('KASIR_M5132_BENCH_CAPTURE');
const _matched = bool.fromEnvironment('KASIR_M5132_MATCHED');
const _steady = bool.fromEnvironment('KASIR_M5132_STEADY_VIEWPORT');
const _photoSamples = int.fromEnvironment(
  'KASIR_M5132_THUMBNAIL_SAMPLES',
  defaultValue: 24,
);

String _matchedName(int sample) =>
    'Orbit ${['Citrus', 'Berry', 'Ginger', 'Mango', 'Apple', 'Lime'][(sample ~/ 5) % 6]} ${['Granola', 'Yogurt', 'Biscuits', 'Coffee', 'Sparkling'][sample % 5]} Pack ${sample + 1}';
String _matchedAlias(int sample) => 'Market Select ${sample + 1}';

typedef SeedBenchmarkPhotos =
    Future<void> Function(AppServices app, List<String> ids);
typedef BenchmarkMode = Future<void> Function(AppServices app, String mode);

/// This fixture uses the same cashier routes for baseline and candidate.
/// Only the candidate entrypoint supplies asset generation and mode control.
void runM5132Benchmark({
  SeedBenchmarkPhotos? seedPhotos,
  BenchmarkMode? setMode,
  bool activeOnly = false,
  bool retainedOffOnly = false,
  void Function(AppServices)? memoryPressure,
  void Function(AppServices)? dispose,
}) {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated benchmark required');
  }
  testWidgets(
    'Product photo search, scan-to-cart and SQLCipher commit',
    (tester) async {
      if (_matched) {
        expect(_catalogSize, greaterThan(2 * _searchSamples));
        expect(_samples, greaterThanOrEqualTo(_searchSamples));
        expect(_searchSamples, inInclusiveRange(3, 30));
        expect(_photoSamples, inInclusiveRange(1, _searchSamples));
        expect(!activeOnly || !retainedOffOnly, isTrue);
      }
      if (_steady && !_matched) {
        throw StateError('Steady matched fixture required');
      }
      final root = await Directory(
        await getDatabasesPath(),
      ).createTemp('m5132_perf_');
      final path = '${root.path}/benchmark.db';
      final platform = KasirPlatform(
        fixtureNamespace: 'test-m51-${DateTime.now().microsecondsSinceEpoch}',
      );
      final timings = <DatabaseLeaseTiming>[];
      final frames = <ui.FrameTiming>[];
      AppServices open(String location) => AppServices(
        DatabaseCoordinator(
          factory: databaseFactory,
          databasePath: location,
          gate: AndroidDatabaseGate(platform),
          encryption: EncryptedDatabase(
            location,
            keyName: 'm5132-bench',
            platform: platform,
          ),
          onLeaseBreakdown: timings.add,
        ),
        backupPlatform: platform,
      );
      final source = open(path);
      final cases = <String, AppServices>{};
      final capture = GlobalKey();
      Future<AppServices> fork(String label, {bool photos = false}) async {
        final destination = '${root.path}/case-$label.db';
        await source.database.exclusive((db) async {
          await EncryptedDatabase.quiesce(db);
          await File(path).copy(destination);
        });
        if (photos) {
          final from = Directory('$path.product-photos');
          // Every case stays in this temporary fixture. Only immutable
          // masters are shared; all derived cache writes go to this same
          // synthetic working directory during the interleaved campaign.
          await Link('$destination.product-photos').create(from.path);
        }
        return open(destination);
      }

      final cashierInput = find.descendant(
        of: find.byKey(const ValueKey('cashier-product-search')),
        matching: find.byType(EditableText),
      );
      final deep = find.byKey(const ValueKey('cashier-deep-search'));
      final deepQuery = find.byKey(const ValueKey('cashier-deep-query'));
      final rows = <String, int>{};
      var recorded = 0;
      bool visible(Finder element) =>
          element.hitTestable().evaluate().isNotEmpty;
      Future<void> waitFor(
        bool Function() ready, {
        int milliseconds = 12000,
      }) async {
        final watch = Stopwatch()..start();
        while (!ready() && watch.elapsedMilliseconds < milliseconds) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          await tester.pump();
        }
        expect(ready(), isTrue);
      }

      void receive(List<ui.FrameTiming> batch) => frames.addAll(batch);
      tester.binding.addTimingsCallback(receive);
      tester.testTextInput.register();
      try {
        await source.management.configure(
          'Synthetic benchmark',
          '8417',
          '8417',
        );
        await source.management.unlock('8417');
        final target = await source.inventory.create(
          ProductInput(
            name: _mainName,
            barcode: _barcode,
            sellingPrice: Rupiah(3500),
          ),
          initialQuantity: 10000,
          unitCost: CostAmount.fromRupiah(Rupiah(1000)),
        );
        final ids = await _seed(source.database, target);
        final preferences = await source.settings.preferences();
        final cartRow = find.byKey(ValueKey('cart-row-${target.value}'));
        Finder productRow(EntityId product) => find.byWidgetPredicate(
          (widget) => widget is ListTile && widget.key == ValueKey(product),
        );
        Finder productImage(EntityId product) =>
            find.byKey(ValueKey('product-photo-${product.value}'));

        Future<void> resetScreen(AppServices app) async {
          final observer = RouteObserver<ModalRoute<dynamic>>();
          await tester.pumpWidget(
            MultiProvider(
              key: UniqueKey(),
              providers: [
                Provider<AppServices>.value(value: app),
                Provider<RouteObserver<ModalRoute<dynamic>>>.value(
                  value: observer,
                ),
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
                home: RepaintBoundary(
                  key: capture,
                  child: const CashierScreen(),
                ),
              ),
            ),
          );
          await waitFor(() => visible(cashierInput));
          final cart = tester.element(cashierInput).read<CartProvider>();
          await waitFor(() => cart.snapshot != null || cart.error != null);
          expect(cart.error, isNull);
          if (cart.snapshot!.lines.isNotEmpty) {
            expect(await cart.remove(), isTrue);
            await tester.pump();
          }
        }

        Future<void> round(String mode, int sample) async {
          final app = cases[mode]!;
          if (!_matched && setMode != null) await setMode(app, mode);
          if (!_steady || sample == -1) await resetScreen(app);
          final measureSearch = sample >= 0 && sample < _searchSamples;
          final searchProduct = _matched && measureSearch
              ? EntityId(ids[sample + 1])
              : target;
          final row = productRow(searchProduct);
          final image = productImage(searchProduct);
          var query = sample.isEven ? _mainName : 'Orbit Citrus Sparkling';
          var queryClass = sample.isEven ? 'exactName' : 'partialName';
          if (_matched && measureSearch) {
            final name = _matchedName(sample);
            (query, queryClass) = switch (sample % 3) {
              0 => (name, 'exactName'),
              1 => (name.split(' ').take(4).join(' '), 'partialName'),
              _ => (_matchedAlias(sample), 'exactAlias'),
            };
          }
          final result = <String, Object?>{'condition': mode, 'sample': sample};
          if (measureSearch) {
            result['queryClass'] = queryClass;
            timings.clear();
            final quick = Stopwatch()..start();
            final phases = <String, int>{};
            if (CashierSearchTrace.enabled) {
              CashierSearchTrace.onPhase = (phase) {
                if (phase.startsWith('quick.')) {
                  phases[phase] = quick.elapsedMicroseconds;
                }
              };
            }
            try {
              await tester.enterText(cashierInput, query);
              await waitFor(
                () =>
                    visible(row) && tester.widget<ListTile>(row).onTap != null,
              );
              result['quickUs'] = quick.elapsedMicroseconds;
              if (phases.isNotEmpty) result['quickTraceUs'] = phases;
              if (_matched) addLeaseStats(result, 'quick', timings);
            } finally {
              if (CashierSearchTrace.enabled) CashierSearchTrace.onPhase = null;
            }
            if (!_matched && mode == 'D') {
              final photo = Stopwatch()..start();
              try {
                await waitFor(() => visible(image), milliseconds: 1500);
                result['thumbnailUs'] = photo.elapsedMicroseconds;
                if (_capture && sample == 0) {
                  final boundary =
                      capture.currentContext!.findRenderObject()!
                          as RenderRepaintBoundary;
                  await tester.runAsync(() async {
                    final raster = await boundary.toImage(pixelRatio: 1);
                    try {
                      final png = (await raster.toByteData(
                        format: ui.ImageByteFormat.png,
                      ))!;
                      final file = File(
                        '${root.parent.parent.path}/cache/m5132-cashier-d.png',
                      );
                      file.writeAsBytesSync(
                        png.buffer.asUint8List(
                          png.offsetInBytes,
                          png.lengthInBytes,
                        ),
                      );
                    } finally {
                      raster.dispose();
                    }
                  });
                }
                await tester.enterText(cashierInput, '');
                await waitFor(() => !visible(row));
                await tester.enterText(cashierInput, query);
                await waitFor(() => visible(row));
                final warm = Stopwatch()..start();
                await waitFor(() => visible(image), milliseconds: 1500);
                result['warmThumbnailUs'] = warm.elapsedMicroseconds;
              } catch (_) {
                result['thumbnailTimeout'] = true;
              }
            }
            timings.clear();
            final deepWatch = Stopwatch()..start();
            await tester.tap(deep);
            await tester.pump();
            await waitFor(() => visible(deepQuery) && visible(row));
            result['deepUs'] = deepWatch.elapsedMicroseconds;
            if (_matched) addLeaseStats(result, 'deep', timings);
            await tester.pageBack();
            await tester.pumpAndSettle();
            if (!_matched && sample == 0 && mode == 'D') {
              memoryPressure?.call(app);
            }
          }

          await tester.enterText(cashierInput, _barcode);
          timings.clear();
          final scanWatch = Stopwatch()..start();
          await tester.testTextInput.receiveAction(TextInputAction.search);
          await waitFor(() => cartRow.evaluate().isNotEmpty);
          result['scanUs'] = scanWatch.elapsedMicroseconds;
          result['scanLeaseWaitUs'] = timings.fold<int>(
            0,
            (sum, item) =>
                sum +
                item.processWait.inMicroseconds +
                item.gateWait.inMicroseconds,
          );
          if (_matched) addLeaseStats(result, 'scan', timings);
          final draft = await app.cart.open();
          timings.clear();
          final commitWatch = Stopwatch()..start();
          final sale = await app.checkout.submit(
            draft.id,
            draft.revision,
            CheckoutInput(
              cash: true,
              tender: draft.total,
              tenderRaw: '${draft.total.amountMinor}',
            ),
          );
          result['commitUs'] = commitWatch.elapsedMicroseconds;
          result['commitLeaseHeldUs'] = timings.fold<int>(
            0,
            (sum, item) => sum + item.held.inMicroseconds,
          );
          if (_matched) addLeaseStats(result, 'commit', timings);
          expect(sale.total.amountMinor, draft.total.amountMinor);
          if (_steady) {
            // The service commit was measured above. Keep the same mounted
            // cashier and give its provider the next draft before scanning again.
            final cart = tester.element(cashierInput).read<CartProvider>();
            expect(await cart.next(), isTrue);
            expect(cart.snapshot!.lines, isEmpty);
          } else {
            final next = await app.cart.next(draft.id);
            expect(next.lines, isEmpty);
            await tester.pumpWidget(const SizedBox.shrink());
          }
          await tester.pump();
          if (sample >= 0) {
            rows.update(mode, (count) => count + 1, ifAbsent: () => 1);
            recorded++;
            debugPrint('M510_SAMPLE ${jsonEncode(result)}');
          }
        }

        // Each condition starts with identical business facts and its own
        // checkout history. Only C starts with an empty photo index.
        if (_matched) {
          if (seedPhotos != null) {
            debugPrint('M5132_BENCH_STAGE attach ${ids.length}');
            await seedPhotos(source, ids);
          }
          final mode = setMode == null ? 'A' : (activeOnly ? 'D' : 'B');
          cases[mode] = source;
          expect(seedPhotos != null, activeOnly || retainedOffOnly);
          await setMode?.call(source, mode);
        } else if (activeOnly && seedPhotos != null) {
          debugPrint('M5132_BENCH_STAGE attach ${ids.length}');
          await seedPhotos(source, ids);
          cases['D'] = source;
        } else if (seedPhotos != null) {
          cases['C'] = await fork('C');
          debugPrint('M5132_BENCH_STAGE attach ${ids.length}');
          await seedPhotos(source, ids);
          for (final label in ['B', 'D', 'D-delayed', 'E']) {
            cases[label] = await fork(label, photos: true);
          }
        } else {
          cases[setMode == null ? 'A' : 'B'] = source;
        }
        final modes = [
          for (final label in ['A', 'B', 'C', 'D', 'D-delayed', 'E'])
            if (cases.containsKey(label)) label,
        ];
        if (_steady) {
          debugPrint('M5132_BENCH_STAGE settle');
          await Future<void>.delayed(const Duration(seconds: 30));
        }
        debugPrint('M5132_BENCH_STAGE measure');
        final countersBefore = await _processCounters();
        final initial = await _availableDataBytes(root);
        if (_matched) frames.clear();
        for (var sample = -1; sample < _samples; sample++) {
          for (var index = 0; index < modes.length; index++) {
            final mode = modes[(index + sample + 1) % modes.length];
            try {
              await round(mode, sample);
            } on Object {
              debugPrint(
                'M5132_BENCH_FAILURE ${jsonEncode({'condition': mode, 'sample': sample, 'completeSamples': recorded})}',
              );
              rethrow;
            }
          }
        }
        final frameCount = frames.length;
        final framesOver32ms = frames
            .where((frame) => frame.totalSpan.inMilliseconds > 32)
            .length;
        final countersAfter = await _processCounters();
        if (_matched && modes.single == 'D') {
          // Separate photo measurements from timed search and transactions.
          // Fixture samples use untouched products outside the measured set.
          // The decoded-cache run follows first access to each of these rows.
          await resetScreen(source);
          for (var i = 0; i < _photoSamples; i++) {
            final product = EntityId(ids[_searchSamples + 1 + i]);
            final row = productRow(product);
            final photo = productImage(product);
            final query = 'Lumen ${_matchedName(i).substring(6)} Photo Sample';
            final sample = <String, Object>{'sample': i};
            for (final state in ['cold', 'warm']) {
              await tester.enterText(cashierInput, '');
              await waitFor(() => !visible(row));
              await tester.enterText(cashierInput, query);
              await waitFor(() => visible(row));
              final watch = Stopwatch()..start();
              try {
                await waitFor(() => visible(photo), milliseconds: 5000);
                expect(tester.widget<RawImage>(photo).image, isNotNull);
                sample['${state}Us'] = watch.elapsedMicroseconds;
              } on TestFailure {
                sample['${state}Timeout'] = true;
              }
            }
            debugPrint('M5132_THUMBNAIL_SAMPLE ${jsonEncode(sample)}');
          }
        }
        debugPrint(
          'M5132_BENCH_RESULT ${jsonEncode({
            'samples': recorded,
            'catalogSize': ids.length,
            'samplesByCondition': rows,
            if (_matched) ...{'methodology': _steady ? 3 : 2, 'liveContexts': 1, 'retainedOff': retainedOffOnly, 'searchSamplesPerCondition': _searchSamples, 'thumbnailSamples': modes.single == 'D' ? _photoSamples : 0},
            'frameCount': frameCount,
            'framesOver32ms': framesOver32ms,
            'rssBytes': ProcessInfo.currentRss,
            'peakRssBytes': ProcessInfo.maxRss,
            'countersBefore': countersBefore,
            'countersAfter': countersAfter,
            'freeBytesBeforeSamples': initial,
            'freeBytesAfterSamples': await _availableDataBytes(root),
          })}',
        );
      } finally {
        tester.binding.removeTimingsCallback(receive);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        for (final app in {source, ...cases.values}) {
          dispose?.call(app);
          await app.database.close();
        }
        await root.delete(recursive: true);
        await platform.removeSecret('m5132-bench');
        if (seedPhotos != null) {
          await platform.removeSecret('product-photos-v1');
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 40)),
  );
}

Future<List<String>> _seed(DatabaseCoordinator db, EntityId first) async {
  final ids = [first.value];
  final template = await db.read(
    (sql) async => (await sql.query(
      'products',
      where: 'id=?',
      whereArgs: [first.value],
    )).single,
  );
  for (var start = 1; start < _catalogSize; start += 200) {
    await db.transaction((sql) async {
      final batch = sql.batch();
      for (var i = start; i < _catalogSize && i < start + 200; i++) {
        final suffix = i.toString().padLeft(12, '0');
        final id = '51320000-0000-4000-8000-$suffix';
        ids.add(id);
        final foreground = _matched && i <= _searchSamples;
        final coldPhoto =
            _matched && i > _searchSamples && i <= 2 * _searchSamples;
        final sample = i - 1;
        final name = foreground
            ? _matchedName(sample)
            : coldPhoto
            ? 'Lumen ${_matchedName(sample - _searchSamples).substring(6)} Photo Sample'
            : 'Orbit ${['Citrus', 'Lime', 'Ginger', 'Berry'][i % 4]} Display $suffix';
        batch.insert('products', {
          ...template,
          'id': id,
          'sku': 'PHOTO-$i',
          'barcode': '532${i.toString().padLeft(8, '0')}',
          'name': name,
          'normalized_name': normalizeName(name),
          'compact_name': normalizeName(name).replaceAll(' ', ''),
          'stock_quantity': foreground || coldPhoto ? 999 : 0,
          if (foreground || coldPhoto) ...{
            'cost_complete': 0,
            'reference_cost_micros': null,
          },
          'stock_tracking_enabled': foreground || coldPhoto
              ? 0
              : template['stock_tracking_enabled'],
          'inventory_value_micros': 0,
        });
        if (foreground) {
          batch.insert('product_aliases', {
            'product_id': id,
            'normalized_alias': normalizeName(_matchedAlias(sample)),
          });
        }
      }
      await batch.apply(noResult: true);
    });
  }
  return ids;
}

void addLeaseStats(
  Map<String, Object?> sample,
  String operation,
  List<DatabaseLeaseTiming> timings,
) {
  // These are sums of observed lease timings, distinct from wall time.
  sample['${operation}Leases'] = [
    timings.length,
    timings.fold(0, (sum, row) => sum + row.processWait.inMicroseconds),
    timings.fold(0, (sum, row) => sum + row.gateWait.inMicroseconds),
    timings.fold(0, (sum, row) => sum + row.held.inMicroseconds),
  ];
}

/// Read only this fixture's OS accounting. Some Android builds omit PSS/I/O.
Future<Map<String, int>> _processCounters() async {
  final values = <String, int>{};
  try {
    final stat = await File('/proc/self/stat').readAsString();
    final fields = stat.substring(stat.lastIndexOf(')') + 2).split(' ');
    values['cpuUserTicks'] = int.parse(fields[11]);
    values['cpuSystemTicks'] = int.parse(fields[12]);
  } on Exception {
    // An unavailable counter is omitted from evidence.
  }
  for (final (path, fields) in [
    ('/proc/self/io', {'read_bytes': 'readBytes', 'write_bytes': 'writeBytes'}),
    ('/proc/self/smaps_rollup', {'Pss': 'pssKiB'}),
  ]) {
    try {
      final contents = await File(path).readAsString();
      for (final field in fields.entries) {
        final match = RegExp(
          '^${field.key}: +([0-9]+)',
          multiLine: true,
        ).firstMatch(contents);
        if (match != null) values[field.value] = int.parse(match.group(1)!);
      }
    } on Exception {
      // The profile can expose only RSS on some Android releases.
    }
  }
  return values;
}

Future<int?> _availableDataBytes(Directory root) async {
  final result = await Process.run('/system/bin/df', ['-k', root.path]);
  if (result.exitCode != 0) return null;
  final values = (result.stdout as String)
      .trim()
      .split('\n')
      .last
      .split(RegExp(r'\s+'));
  return int.tryParse(values[3]) == null ? null : 1024 * int.parse(values[3]);
}
