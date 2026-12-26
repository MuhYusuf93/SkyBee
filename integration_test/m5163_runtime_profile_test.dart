import 'dart:convert';
import 'dart:io';
import 'dart:ui' show FramePhase, FrameTiming;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/kasir_app.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/presentation/cart_provider.dart';
import 'package:kasir_app/features/cashier/presentation/cashier_screen.dart';
import 'package:kasir_app/features/cashier/presentation/product_search_provider.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

const _searchKey = ValueKey('cashier-product-search');
const _stockName = 'Synthetic profile coffee';

Future<void> _until(
  WidgetTester tester,
  bool Function() done,
  String phase,
) async {
  final elapsed = Stopwatch()..start();
  while (!done() && elapsed.elapsed < const Duration(seconds: 25)) {
    await tester.pump(const Duration(milliseconds: 16));
    await Future<void>.delayed(const Duration(milliseconds: 18));
  }
  expect(done(), isTrue, reason: phase);
}

void _record(String label, Map<String, Object?> data) {
  // Keep each raw line below logcat/Flutter wrapping limits.
  // ignore: avoid_print
  print('$label ${jsonEncode(data)}');
}

/// Runs the normal composition against a named SQLCipher database. The first
/// process seeds only. Three separate subsequent PIDs open the existing DB.
void main() {
  final tick = Stopwatch()..start();
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  final name = DatabaseCoordinator.androidDatabaseName;
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !RegExp(r'^m5_acceptance_51633[0-9]{5}\.db$').hasMatch(name)) {
    throw StateError('Named Android runtime profiling fixture required');
  }
  testWidgets('normal cashier process launch and rendered search workload', (
    tester,
  ) async {
    final home = await getDatabasesPath();
    final state = File('$home/$name.runtime-samples');
    if (!state.existsSync()) {
      final database = await DatabaseCoordinator.android();
      try {
        final app = AppServices(database);
        await app.management.configure(
          'Synthetic runtime fixture',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
        await app.settings.setLanguage('en');
        await app.inventory.create(
          ProductInput(name: _stockName, sellingPrice: Rupiah(12000)),
          initialQuantity: 80,
          unitCost: CostAmount.fromRupiah(Rupiah(4000)),
        );
      } finally {
        await database.close();
      }
      state.writeAsStringSync('0', flush: true);
      _record('M5163_RUNTIME_SEEDED', {'profile': kProfileMode});
      await Future<void>.delayed(const Duration(minutes: 2));
      fail('Runner did not restart after preparation');
    }
    final sample = int.parse(state.readAsStringSync()) + 1;
    expect(sample, inInclusiveRange(1, 3));
    final frames = <FrameTiming>[];
    final watch = Stopwatch()..start();
    final refresh = tester.view.display.refreshRate;
    binding.addTimingsCallback(frames.addAll);
    int? firstFrame;
    binding.addPostFrameCallback((_) => firstFrame = tick.elapsedMicroseconds);
    try {
      await tester.pumpWidget(const KasirApp());
      final route = find.byType(CashierScreen);
      await _until(tester, () => route.evaluate().isNotEmpty, 'Show cashier');
      final visible = tick.elapsedMicroseconds;
      final input = find.descendant(
        of: find.byKey(_searchKey),
        matching: find.byType(TextField),
      );
      await _until(
        tester,
        () => input.hitTestable().evaluate().isNotEmpty,
        'Show search field',
      );
      final cart = tester.element(input).read<CartProvider>();
      final search = tester.element(input).read<ProductSearchProvider>();
      await _until(
        tester,
        () => cart.snapshot != null && !cart.busy,
        'Load a usable draft',
      );
      _record('M5163_RUNTIME_COLD', {
        'n': sample,
        'firstFrameworkFrameUs': firstFrame,
        'cashierVisibleUs': visible,
        'cashierReadyUs': tick.elapsedMicroseconds,
        'refreshHz': refresh,
      });
      state.writeAsStringSync('$sample', flush: true);
      if (sample < 3) {
        _record('M5163_RUNTIME_REPEAT', {'n': sample});
        await Future<void>.delayed(const Duration(minutes: 2));
        fail('Runner did not restart after a cold sample');
      }
      final lifecycle = AppLifecycleListener(
        onStateChange: (state) {
          if (state == AppLifecycleState.paused) {
            _record('M5163_RUNTIME_RESUME', {
              'pausedAtUs': tick.elapsedMicroseconds,
            });
          }
        },
      );
      var resumed = false;
      final resumeObserver = AppLifecycleListener(
        onResume: () => resumed = true,
      );
      int? warmFrame;
      try {
        expect(
          await const MethodChannel(
            'kasir_app/fixture_lifecycle',
          ).invokeMethod<bool>('background'),
          true,
        );
        // The runner foregrounds the same native activity after the paused marker.
        await _until(tester, () => resumed, 'Resume the same Android activity');
        final resumedAt = tick.elapsedMicroseconds;
        binding.addPostFrameCallback(
          (_) => warmFrame = tick.elapsedMicroseconds,
        );
        await tester.pump();
        _record('M5163_RUNTIME_WARM', {
          'resumeToFrameUs': warmFrame! - resumedAt,
          'resumeToReadyUs': tick.elapsedMicroseconds - resumedAt,
          'draftRetained': identical(
            cart,
            tester.element(input).read<CartProvider>(),
          ),
        });
      } finally {
        lifecycle.dispose();
        resumeObserver.dispose();
      }
      final idleRss = ProcessInfo.currentRss;
      frames.clear();
      // The integration binding leaves text input attached to Android by
      // default. Register its test client before exercising the TextField.
      tester.testTextInput.register();
      for (var cycle = 0; cycle < 5; cycle++) {
        await tester.ensureVisible(input);
        await tester.tap(input);
        await tester.enterText(input, 'profile coffee');
        expect(
          tester.widget<TextField>(input).controller!.text,
          'profile coffee',
        );
        expect(search.query, 'profile coffee');
        await _until(
          tester,
          () => search.results.any(
            (product) => product.displayName == _stockName,
          ),
          'Search fixture SKU',
        );
        final sku = search.results
            .singleWhere((product) => product.displayName == _stockName)
            .id;
        final product = find
            .byWidgetPredicate(
              (widget) => widget is ListTile && widget.key == ValueKey(sku),
            )
            .hitTestable();
        await _until(
          tester,
          () => product.evaluate().isNotEmpty,
          'Render hit-testable fixture SKU',
        );
        await tester.tap(product.first);
        await _until(
          tester,
          () =>
              !cart.busy &&
              cart.snapshot!.lines.singleOrNull?.quantity == cycle + 1,
          'Add one unit from Quick search',
        );
        await tester.enterText(input, '');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump();
        _record('M5163_RUNTIME_RSS', {
          'cycle': cycle + 1,
          'rssBytes': ProcessInfo.currentRss,
          'peakRssBytes': ProcessInfo.maxRss,
        });
      }
      await Future<void>.delayed(const Duration(seconds: 2));
      await tester.pump();
      final budget = 1000000 / refresh;
      expect(frames, isNotEmpty);
      final measuredFrames = List<FrameTiming>.of(frames);
      for (final frame in measuredFrames) {
        _record('M5163_RUNTIME_FRAME', {
          'buildUs': frame.buildDuration.inMicroseconds,
          'rasterUs': frame.rasterDuration.inMicroseconds,
          'totalUs': frame.totalSpan.inMicroseconds,
          'beginUs': frame.timestampInMicroseconds(FramePhase.vsyncStart),
        });
      }
      _record('M5163_RUNTIME_RESULT', {
        'profile': kProfileMode,
        'frames': measuredFrames.length,
        'buildOverBudget': measuredFrames
            .where((f) => f.buildDuration.inMicroseconds > budget)
            .length,
        'rasterOverBudget': measuredFrames
            .where((f) => f.rasterDuration.inMicroseconds > budget)
            .length,
        'refreshHz': refresh,
        'rssStartBytes': idleRss,
        'rssAfterBytes': ProcessInfo.currentRss,
        'rssPeakBytes': ProcessInfo.maxRss,
        'workloadUs': watch.elapsedMicroseconds,
      });
    } finally {
      binding.removeTimingsCallback(frames.addAll);
    }
  });
}
