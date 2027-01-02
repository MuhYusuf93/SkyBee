import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/theme.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/domain/expiry_handling.dart';
import 'package:kasir_app/features/inventory/presentation/inventory_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m574_expiry_scenarios.dart';
import '../test/support/database_contract_suite.dart'
    show fixtureId, productRow;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('M574 requires an isolated fixture');
  }

  testWidgets(
    'M574 SQLCipher, stock review, settings visibility and rendering',
    (tester) async {
      final root = await Directory(
        await getDatabasesPath(),
      ).createTemp('m574_');
      final nonce = DateTime.now().microsecondsSinceEpoch;
      var at = DateTime.utc(2027, 1, 1, 6);
      AppServices open(int index, int version) {
        final platform = KasirPlatform(
          fixtureNamespace: 'test-m51-${nonce + index}',
        );
        final path = '${root.path}/expiry-$index.db';
        return AppServices(
          DatabaseCoordinator(
            databasePath: path,
            factory: databaseFactory,
            schemaVersion: version,
            gate: AndroidDatabaseGate(platform),
            encryption: EncryptedDatabase(
              path,
              keyName: 'm574-fixture',
              platform: platform,
            ),
          ),
          backupPlatform: platform,
          clock: StoreClock(now: () => at),
        );
      }

      Future<void> close(AppServices app) async {
        app.productPhotos?.dispose();
        app.photoLoader?.dispose();
        await app.database.close();
      }

      final seed = open(1, Schema.warehouseManagedVersion);
      late final String seededId;
      try {
        await seed.management.configure('Toko Uji', '8417', '8417');
        await seed.management.unlock('8417');
        seededId = (await expiryProduct(
          seed,
          'Batch V95',
          3,
          8000,
          '2027-01-03',
        )).value;
        await seed.alerts.configure(days: 14);
      } finally {
        await close(seed);
      }

      final migrated = open(1, Schema.version);
      final app = open(2, Schema.version);
      final session = ManagementSessionProvider(app.management);
      final boundary = GlobalKey();
      final evidence = Directory('${root.parent.parent.path}/cache');
      Future<void> waitFor(Finder finder) async {
        final timer = Stopwatch()..start();
        while (finder.evaluate().isEmpty &&
            timer.elapsed < const Duration(seconds: 15)) {
          await Future<void>.delayed(const Duration(milliseconds: 24));
          await tester.pump();
        }
        expect(finder, findsAtLeastNWidgets(1));
      }

      Future<void> capture(String label) async {
        await tester.pumpAndSettle();
        final render =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final frame = await render.toImage();
        try {
          final data = (await frame.toByteData(
            format: ui.ImageByteFormat.png,
          ))!;
          await File('${evidence.path}/m574-$label.png').writeAsBytes(
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
            flush: true,
          );
        } finally {
          frame.dispose();
        }
      }

      try {
        await migrated.management.unlock('8417');
        expect((await migrated.alerts.settings())['expiry_warning_days'], 14);
        expect((await migrated.expiryFacts(seededId))['remaining_quantity'], 3);
        await app.management.configure('Toko Uji', '8417', '8417');
        expect(await session.unlock('8417'), isTrue);
        final facts = await verifyExpiryRemoval(app, (instant) => at = instant);
        final backupCode = List.filled(32, 'ab').join();
        await app.backupPlatform.saveSecret(
          BackupMode.safe.keyName,
          backupCode,
        );
        final backup = await app.backups.create();
        final inspection = await migrated.backups.inspect(
          backup.file,
          backupCode,
        );
        try {
          await migrated.management.reauthenticate('8417', 'restore');
          await migrated.backups.restore(
            inspection,
            confirmReplaceAndDrafts: true,
          );
        } finally {
          await inspection.dispose();
        }
        await migrated.management.unlock('8417');
        expect((await migrated.inventory.expiryHistory()).items.length, 2);
        expect(
          (await migrated.inventory.expiryLots(ExpiryWorklist.expired))
              .page
              .items
              .where((lot) => lot.physical != null)
              .fold(0, (sum, lot) => sum + lot.physical!),
          2,
        );

        // Restoring an independent installation can outlast the source
        // management session on lower-powered devices. Enter it afresh.
        expect(await session.unlock('8417'), isTrue);
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider.value(value: app),
              ChangeNotifierProvider.value(value: session),
            ],
            child: RepaintBoundary(
              key: boundary,
              child: MaterialApp(
                locale: const Locale('id'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                theme: kasirTheme(),
                home: const InventoryScreen(),
              ),
            ),
          ),
        );
        final menu = find.byKey(const ValueKey('inventory-more'));
        final expiry = find.byKey(const ValueKey('inventory-expiry-handling'));
        await waitFor(menu.hitTestable());
        expect(await app.inventory.expiryTrackingVisible(), isTrue);
        // The popup snapshots its entries at open. Allow the asynchronous
        // policy read to finish, without assuming a product row fits in the
        // first viewport on a TV with a horizontal filter header.
        final timer = Stopwatch()..start();
        while (true) {
          await tester.pumpAndSettle();
          await tester.tap(menu);
          await tester.pumpAndSettle();
          if (expiry.evaluate().isNotEmpty) break;
          if (timer.elapsed > const Duration(seconds: 15)) {
            await capture('menu-timeout');
            fail('Warehouse popup never displayed the enabled expiry route');
          }
          await tester.pageBack();
          await tester.pumpAndSettle();
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
        await tester.tap(expiry);
        await waitFor(
          find.text('Pilih semua batch yang tersedia di halaman ini'),
        );
        expect(tester.takeException(), isNull);
        await capture('list');
        final selectAll = find.text(
          'Pilih semua batch yang tersedia di halaman ini',
        );
        await tester.ensureVisible(selectAll);
        await tester.tap(selectAll);
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('Keluarkan stok ('));
        await waitFor(find.text('Konfirmasi pengeluaran'));
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Konfirmasi pengeluaran'),
              )
              .onPressed,
          isNull,
        );
        await capture('review');
        final physical = find.text(
          'Barang tersebut telah dikeluarkan dari persediaan fisik.',
        );
        final reviewBody = find
            .descendant(
              of: find.byType(Scaffold).last,
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(physical, 160, scrollable: reviewBody);
        await Scrollable.ensureVisible(tester.element(physical), alignment: .5);
        await tester.pumpAndSettle();
        expect(physical.hitTestable(), findsOneWidget);
        await tester.tap(physical.hitTestable());
        await tester.pumpAndSettle();
        final confirm = find.widgetWithText(
          FilledButton,
          'Konfirmasi pengeluaran',
        );
        expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
        await capture('confirmation');
        await tester.tap(confirm.hitTestable());
        await waitFor(find.text('Pengeluaran stok tercatat.'));
        expect((await app.inventory.expiryHistory()).items.length, 3);
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pumpAndSettle();
        await setExpiryTracking(app, false);
        await tester.pumpAndSettle();
        await tester.tap(menu);
        await tester.pumpAndSettle();
        expect(expiry, findsNothing);
        await tester.pumpWidget(const SizedBox.shrink());
        await setExpiryTracking(app, true);
        final workload = await _expiryWorkload(app);
        final report = {...facts, ...workload, 'restore': true, 'ui': true};
        binding.reportData = report;
        debugPrint('M574_EXPIRY_RESULT ${jsonEncode(report)}');
      } finally {
        session.dispose();
        await close(app);
        await close(migrated);
        await root.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}

/// Measure the bounded native list and 30-row write on a representative
/// catalog, independently of the small fixture used for UI and safe restore.
Future<Map<String, Object?>> _expiryWorkload(AppServices app) async {
  const count = 1000;
  await app.database.transaction((sql) async {
    for (var start = 0; start < count; start += 100) {
      final batch = sql.batch();
      for (var i = start; i < start + 100; i++) {
        final product = productRow(i + 70000, 'Uji Beban $i');
        batch.insert('products', {
          ...product,
          'stock_quantity': 3,
          'expiry_enabled': 1,
          'inventory_value_micros': expiryCost(9000).micros,
        });
        for (var n = 0; n < 3; n++) {
          batch.insert('stock_batches', {
            'id': fixtureId(80000 + i * 3 + n),
            'product_id': product['id'],
            'received_quantity': 1,
            'remaining_quantity': 1,
            'received_at': n,
            'expiry_date': n < 2 ? '2027-01-03' : null,
          });
        }
      }
      await batch.apply(noResult: true);
    }
  });
  ExpiryLotsPage? result;
  final times = <int>[];
  for (var n = 0; n < 6; n++) {
    final timer = Stopwatch()..start();
    final data = await app.inventory.expiryLots(
      ExpiryWorklist.expired,
      query: 'Uji Beban',
    );
    times.add(timer.elapsedMicroseconds);
    expect(data.totals!.batches, 2000);
    expect(data.totals!.products, 1000);
    expect(data.page.items, hasLength(30));
    result = data;
  }
  final review = await app.inventory.reviewExpiryRemoval(
    result!.page.items.map((lot) => lot.id!).toList(),
  );
  final timer = Stopwatch()..start();
  await app.inventory.removeExpiredLots(
    [
      for (final line in review.lines)
        (batch: line.lot.id!, quantity: line.quantity),
    ],
    proof: review.proof,
    operationKey: 'workload',
    reason: 'Uji batch',
    physicalConfirmed: true,
  );
  final commit = timer.elapsedMicroseconds;
  final after = await app.inventory.expiryLots(
    ExpiryWorklist.expired,
    query: 'Uji Beban',
  );
  expect(after.totals!.batches, 1970);
  return {
    'scaleSkus': count,
    'scaleBatches': count * 3,
    'scaleListMicros': times,
    'scaleCommit30Micros': commit,
  };
}

extension on AppServices {
  Future<Map<String, Object?>> expiryFacts(String product) => database.read(
    (sql) async => (await sql.query(
      'stock_batches',
      where: 'product_id=?',
      whereArgs: [product],
    )).single,
  );
}
