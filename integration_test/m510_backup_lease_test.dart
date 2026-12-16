import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/presentation/cashier_screen.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_mapping.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/pricing/domain/pricing_models.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/features/settings/presentation/locale_provider.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

enum CheckoutTiming { none, during, after }

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated retained fixture required');
  }
  const largeProfile = bool.fromEnvironment('KASIR_M510_PROFILE_SOURCE');
  if (const bool.fromEnvironment('KASIR_M510_APPROVED_BACKUP') ||
      largeProfile) {
    testWidgets(
      'M510 approved snapshot keeps the cashier UI responsive',
      (tester) async {
        final root = await Directory(
          await getDatabasesPath(),
        ).createTemp('m510_approved_snapshot_');
        try {
          final result = await _compareSnapshot(
            root,
            schema: 66,
            products: largeProfile ? 10001 : 101,
            repriced: true,
            focused: true,
            tester: tester,
          );
          final during = result.remove('during');
          final after = result.remove('after');
          debugPrint('M510_BACKUP_CASE workspace ${jsonEncode(result)}');
          debugPrint('M510_BACKUP_CASE during ${jsonEncode(during)}');
          debugPrint('M510_BACKUP_CASE after ${jsonEncode(after)}');
          debugPrint(
            'M510_PRICING_RESULT ${jsonEncode({'profile': kProfileMode, 'caseCount': 3})}',
          );
        } finally {
          await root.delete(recursive: true);
        }
      },
      timeout: const Timeout(Duration(minutes: 6)),
    );
    return;
  }
  test(
    'M510 compares matched snapshots and checkout across source lease release',
    () async {
      final root = await Directory(
        await getDatabasesPath(),
      ).createTemp('m510_snapshot_comparison_');
      try {
        final matches = <String, Object?>{};
        const focused = bool.fromEnvironment('KASIR_M510_BACKUP_FOCUS');
        for (final (label, schema, products, repriced) in [
          if (!focused) ('schema65Empty', 65, 2, false),
          if (!focused) ('schema66Empty', 66, 2, false),
          ('schema66Pricing', 66, 2, true),
          ('schema66Large', 66, 10001, true),
        ]) {
          matches[label] = await _compareSnapshot(
            await Directory('${root.path}/$label').create(),
            schema: schema,
            products: products,
            repriced: repriced,
            focused: focused,
          );
          debugPrint('M510_BACKUP_CASE $label ${jsonEncode(matches[label])}');
        }
        debugPrint(
          'M510_PRICING_RESULT ${jsonEncode({'profile': kProfileMode, 'caseCount': matches.length})}',
        );
      } finally {
        await root.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );
}

Future<int> _saleCount(Database db) async => Sqflite.firstIntValue(
  await db.rawQuery('SELECT count(*) FROM sale_transactions'),
)!;

Future<Map<String, Object?>> _compareSnapshot(
  Directory directory, {
  required int schema,
  required int products,
  required bool repriced,
  required bool focused,
  WidgetTester? tester,
}) async {
  final location = '${directory.path}/workspace.db';
  final platform = KasirPlatform(
    fixtureNamespace: 'test-m51-${DateTime.now().microsecondsSinceEpoch}',
  );
  const leaseLabel = #m510BackupLease;
  final leases = <String, List<({int wait, int held})>>{};
  var captureSource = false;
  Completer<void>? sourceReleased;
  final coordinator = DatabaseCoordinator(
    factory: databaseFactory,
    databasePath: location,
    schemaVersion: schema,
    encryption: EncryptedDatabase(
      location,
      keyName: 'm510-backup',
      platform: platform,
    ),
    gate: const AndroidDatabaseGate(),
    onLeaseTiming: (wait, held) {
      if (Zone.current[leaseLabel] case final String label) {
        final isSource = label == 'backup' && captureSource;
        (leases[isSource ? 'source' : label] ??= []).add((
          wait: wait.inMicroseconds,
          held: held.inMicroseconds,
        ));
        if (isSource) {
          captureSource = false;
          sourceReleased!.complete();
        }
      }
    },
  );
  final app = AppServices(coordinator, backupPlatform: platform);
  final code = BackupService.newRecoveryCode();
  const envelope = BackupEnvelope.safeV2;
  try {
    await app.management.configure('SYNTHETIC SNAPSHOT', '0001', '0001');
    await app.management.unlock('0001');
    final target = await app.inventory.create(
      ProductInput(
        name: 'Synthetic target',
        sku: 'TARGET',
        sellingPrice: Rupiah(10000),
      ),
      stockTracking: false,
      referenceCost: CostAmount.fromRupiah(Rupiah(3000)),
    );
    // Match catalog rows and column values across the schema controls. SQL
    // only seeds unrelated products. All price and checkout writes use services.
    if (products != 101) {
      await coordinator.transaction((sql) async {
        final seed = (await sql.query('products')).single;
        final values = Map.of(seed)
          ..remove('id')
          ..remove('sku')
          ..remove('name')
          ..remove('normalized_name')
          ..remove('compact_name');
        await sql.rawInsert(
          '''WITH RECURSIVE seq(n) AS (
        VALUES(1) UNION ALL SELECT n+1 FROM seq WHERE n<?
        ) INSERT INTO products(id,sku,name,normalized_name,compact_name,
        ${values.keys.join(',')})
        SELECT '52000000-0000-4000-8000-' || printf('%012d', n),
        'UNRELATED-' || n,'Unrelated ' || n,'unrelated ' || n,'unrelated' || n,
        ${List.filled(values.length, '?').join(',')} FROM seq''',
          [products - 1, ...values.values],
        );
      });
    }
    if (repriced) {
      await app.settings.applyStoreProfile(
        await app.settings.previewStoreProfile(
          template: StoreProfileTemplate.growing,
        ),
      );
      await app.pricing.savePromotion(
        AdaptivePromotion(
          const IdGenerator().next().value,
          1,
          'Snapshot promo',
          AdaptivePromoKind.percent,
          value: 2000,
          skus: {target.value},
        ),
        active: true,
      );
    }

    if (products == 101) {
      // Reproduce a posted page from a 10,000-row input on the real importer.
      final csv = StringBuffer('Name,SKU,Selling price\n');
      for (var index = 0; index < 10000; index++) {
        csv.writeln('Synthetic other $index,M510-OTHER-$index,1000');
      }
      final sheet = CatalogMapping.decode(
        Uint8List.fromList(utf8.encode('$csv')),
      ).sheets.single;
      final header = sheet.rows.first;
      final plan = await app.inventory.previewCatalog(
        data: CatalogData.products,
        sheet: sheet,
        header: header,
        mapping: CatalogMapping.suggest(
          CatalogData.products,
          header,
          sheet.rows.skip(1),
        ),
        options: const CatalogImportOptions(),
        delimited: true,
      );
      expect(plan.total, 10000);
      expect(await app.inventory.postCatalog(plan), products - 1);
      var warm = await app.cart.open();
      warm = await app.cart.add(warm.id, target);
      final sale = await app.checkout.submit(
        warm.id,
        warm.revision,
        const CheckoutInput(),
      );
      expect(sale.total.amountMinor, 8000);
      await app.cart.next(warm.id);
    }

    Future<Map<String, Object>> snapshot(CheckoutTiming timing) async {
      leases.clear();
      final expectedSales = await coordinator.read(_saleCount);
      final ready = Completer<void>();
      sourceReleased = Completer<void>();
      var finished = false;
      var beganSource = false;
      var verificationEndUs = 0;
      final sourceStages = <String, int>{};
      CartSnapshot? draft;
      if (timing != CheckoutTiming.none) {
        draft = await app.cart.open();
        draft = await app.cart.add(draft.id, target);
        expect(draft.total.amountMinor, 8000);
      }
      final ui = tester;
      final checkUi = ui != null && timing == CheckoutTiming.during;
      final more = find.byKey(const ValueKey('cashier-more'));
      final close = find.byKey(const ValueKey('cashier-more-close'));
      if (checkUi) {
        final observer = RouteObserver<ModalRoute<dynamic>>();
        final prefs = await app.settings.preferences();
        await ui.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AppServices>.value(value: app),
              Provider<RouteObserver<ModalRoute<dynamic>>>.value(
                value: observer,
              ),
              ChangeNotifierProvider(
                create: (_) => ManagementSessionProvider(app.management),
              ),
              ChangeNotifierProvider(
                create: (_) => LocaleProvider(app.settings, prefs),
              ),
            ],
            child: MaterialApp(
              navigatorObservers: [observer],
              locale: const Locale('id'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const CashierScreen(),
            ),
          ),
        );
        final row = find.byKey(ValueKey('cart-row-${target.value}'));
        final until = Stopwatch()..start();
        while (row.evaluate().isEmpty &&
            until.elapsed < const Duration(seconds: 10)) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await ui.pump();
        }
        expect(row, findsOneWidget);
        expect(more.hitTestable(), findsOneWidget);
      }
      final clock = Stopwatch()..start();
      Future<int>? checkout;
      final submitting = draft;
      if (submitting != null) {
        final trigger = timing == CheckoutTiming.during
            ? ready
            : sourceReleased!;
        checkout = trigger.future.then((_) async {
          expect(sourceReleased!.isCompleted, timing == CheckoutTiming.after);
          final start = clock.elapsedMicroseconds;
          final sale = await runZoned(
            () => app.checkout.submit(
              submitting.id,
              submitting.revision,
              const CheckoutInput(),
            ),
            zoneValues: {leaseLabel: 'checkout'},
          );
          expect(sale.total.amountMinor, 8000);
          expect(finished, isFalse);
          return clock.elapsedMicroseconds - start;
        });
      }
      final uiProbe = checkUi
          ? ready.future.then((_) async {
              var count = 0, slowest = 0, lastStart = 0, largestGap = 0;
              final coverage = Stopwatch()..start();
              final released = sourceReleased!;
              while (!released.isCompleted) {
                final start = coverage.elapsedMicroseconds;
                final gap = start - lastStart;
                if (gap > largestGap) largestGap = gap;
                lastStart = start;
                final watch = Stopwatch()..start();
                await ui.tap(more);
                while (close.evaluate().isEmpty &&
                    watch.elapsed < const Duration(seconds: 2)) {
                  await ui.pump();
                  await Future<void>.delayed(const Duration(milliseconds: 8));
                }
                final responseUs = watch.elapsedMicroseconds;
                expect(close, findsOneWidget);
                if (responseUs > slowest) slowest = responseUs;
                count++;
                await ui.pump(const Duration(milliseconds: 300));
                await ui.tap(close);
                final closing = Stopwatch()..start();
                while (more.hitTestable().evaluate().isEmpty &&
                    closing.elapsed < const Duration(seconds: 2)) {
                  await ui.pump();
                  await Future<void>.delayed(const Duration(milliseconds: 8));
                }
                expect(more.hitTestable(), findsOneWidget);
                await Future.any([
                  released.future,
                  Future<void>.delayed(const Duration(milliseconds: 350)),
                ]);
              }
              final tail = coverage.elapsedMicroseconds - lastStart;
              if (tail > largestGap) largestGap = tail;
              expect(count, greaterThan(0));
              return {
                'menuResponses': count,
                'menuMaxUs': slowest,
                'lastTapUs': lastStart,
                'maxProbeGapUs': largestGap,
              };
            })
          : null;
      final service = BackupService(
        coordinator,
        app.management,
        platform: platform,
        testStage: (stage) async {
          if (stage.startsWith('snapshotSource')) {
            sourceStages[stage] = clock.elapsedMicroseconds;
          }
          if (stage == 'snapshotExported') {
            expect(sourceReleased!.isCompleted, isTrue);
            verificationEndUs = clock.elapsedMicroseconds;
          }
        },
      );
      var sourceEntryUs = 0;
      final archive = await runZoned(
        () => service.create(
          code: code,
          verifyOutsideSourceLease: true,
          checkAuthorization: () async {
            if (beganSource) return;
            beganSource = true;
            sourceEntryUs = clock.elapsedMicroseconds;
            captureSource = true;
            ready.complete();
          },
        ),
        zoneValues: {leaseLabel: 'backup'},
      );
      finished = true;
      final backupUs = clock.elapsedMicroseconds;
      final checkoutUs = await checkout;
      final uiResponses = await uiProbe;
      if (checkUi) {
        await ui.pumpWidget(const SizedBox.shrink());
        await ui.pump();
        expect(ui.takeException(), isNull);
      }
      expect(archive.manifest.schema, schema);
      final files = archive.manifest.values['files'] as Map;
      final bytes = (files['database.db'] as Map)['bytes'] as int;
      expect(await BackupEnvelope.peek(archive.file), envelope);
      final unpacked = Directory('${directory.path}/unpacked');
      await BackupService.authenticateEnvelope(
        platform,
        archive.file,
        unpacked,
        envelope,
        code,
        bytes + 65536,
      );
      final key = await BackupService.portableDatabaseKey(
        code,
        archive.manifest.id,
        envelope: envelope,
      );
      final copy = await EncryptedDatabase.openFile(
        '${unpacked.path}/database.db',
        key,
        readOnly: true,
      );
      try {
        await DatabaseValidation.integrity(copy);
        await EncryptedDatabase.envelopeIntegrity(copy);
        expect(await _saleCount(copy), expectedSales);
      } finally {
        await copy.close();
        await unpacked.delete(recursive: true);
      }
      final source = leases['source']!.single;
      final post = leases['checkout'];
      await coordinator.read((sql) async {
        await DatabaseValidation.integrity(sql);
        expect(
          await _saleCount(sql),
          expectedSales + (checkoutUs == null ? 0 : 1),
        );
      });
      if (checkoutUs != null) {
        expect((await app.reports.reconcile()).consistent, isTrue);
        await app.cart.next(submitting!.id);
      }
      return {
        'sourceUs': source.held,
        'sourceWaitUs': source.wait,
        'verifyOutsideUs': verificationEndUs - sourceEntryUs - source.held,
        'backupUs': backupUs,
        'snapshotBytes': bytes,
        'checkoutUs': ?checkoutUs,
        'ui': ?uiResponses,
        if (sourceStages.isNotEmpty) ...{
          'authorizeAndIntegrityUs':
              sourceStages['snapshotSourceValidated']! - sourceEntryUs,
          'settingsAndSpaceUs':
              sourceStages['snapshotSourceExportStart']! -
              sourceStages['snapshotSourceValidated']!,
          'exportUs':
              sourceStages['snapshotSourceFingerprintStart']! -
              sourceStages['snapshotSourceExportStart']!,
          'sourceFingerprintUs':
              sourceStages['snapshotSourceFingerprintDone']! -
              sourceStages['snapshotSourceFingerprintStart']!,
          'remainingLeaseUs':
              source.held -
              (sourceStages['snapshotSourceFingerprintDone']! - sourceEntryUs),
        },
        if (post != null)
          'checkoutWaitUs': post.fold<int>(0, (sum, lease) => sum + lease.wait),
        if (post != null)
          'checkoutHeldUs': post.fold<int>(0, (sum, lease) => sum + lease.held),
      };
    }

    final result = <String, Object?>{
      'products': products,
      'rules': repriced ? 1 : 0,
      'sourceFileBytes': await File(location).length(),
      'tables': await coordinator.read(
        (sql) async => Sqflite.firstIntValue(
          await sql.rawQuery(
            "SELECT count(*) FROM sqlite_master WHERE type='table'",
          ),
        ),
      ),
    };
    if (tester == null && (!focused || products == 2)) {
      result['control'] = await snapshot(CheckoutTiming.none);
    }

    // Independent stages against the same source schema and catalog. They
    // expose SQLCipher and fingerprint costs without changing production code.
    final probe = '${directory.path}/probe.db';
    final probeKey = await BackupService.portableDatabaseKey(
      code,
      'comparison',
      envelope: envelope,
    );
    if (tester == null && (!focused || products == 2)) {
      result['stages'] = await coordinator.exclusive((sql) async {
        Future<int> measure(Future<void> Function() operation) async {
          final clock = Stopwatch()..start();
          await operation();
          return clock.elapsedMicroseconds;
        }

        final integrity = await measure(() async {
          await EncryptedDatabase.requireCipher(sql);
          await DatabaseValidation.integrity(sql);
        });
        final export = await measure(
          () => EncryptedDatabase.export(sql, probe, probeKey),
        );
        late Map<String, Object?> expected;
        final fingerprint = await measure(() async {
          expected = await DatabaseValidation.fingerprint(
            sql,
            batchMetadata: true,
          );
        });
        if (focused) {
          expect(
            expected,
            await DatabaseValidation.fingerprint(sql),
            reason: 'The fast path preserves the complete digest',
          );
        }
        final copy = await EncryptedDatabase.openFile(
          probe,
          probeKey,
          readOnly: true,
        );
        try {
          await EncryptedDatabase.envelopeIntegrity(copy);
          expect(
            jsonEncode(
              await DatabaseValidation.fingerprint(copy, batchMetadata: true),
            ),
            jsonEncode(expected),
          );
        } finally {
          await copy.close();
        }
        return {
          'integrityUs': integrity,
          'exportUs': export,
          'fingerprintUs': fingerprint,
        };
      });
    }
    if (products > 2) {
      result['during'] = await snapshot(CheckoutTiming.during);
      result['after'] = await snapshot(CheckoutTiming.after);
    }
    return result;
  } finally {
    if (tester != null) {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
    await coordinator.close();
  }
}
