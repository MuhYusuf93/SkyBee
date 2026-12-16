import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_mapping.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/pricing/domain/pricing_models.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated retained fixture required');
  }
  test(
    'M510 ARM32 overlap distribution on one retained synthetic catalog',
    () async {
      const directOnly = bool.fromEnvironment('KASIR_M510_DIRECT_SUBMIT');
      const cartOnly = bool.fromEnvironment('KASIR_M510_CART_ONLY');
      const conditions = [
        if (!directOnly && !cartOnly) (false, false),
        if (!directOnly) (true, false),
        if (!cartOnly) (false, true),
      ];
      final expectedSales = 1 + conditions.length * 20;
      final expectedProducts = 10001 + conditions.length * 100;
      final path = await Directory(
        await getDatabasesPath(),
      ).createTemp('m510_overlap_');
      final location = '${path.path}/fixture.db';
      final platform = KasirPlatform(
        fixtureNamespace: 'test-m51-${DateTime.now().microsecondsSinceEpoch}',
      );
      const leaseLabel = #m510LeaseLabel;
      final timings = <String, List<({int waitUs, int heldUs})>>{};
      Future<T> measure<T>(String label, Future<T> Function() work) =>
          runZoned(work, zoneValues: {leaseLabel: label});
      final samples = <Map<String, int>>[];
      final coordinator = DatabaseCoordinator(
        factory: databaseFactory,
        databasePath: location,
        encryption: EncryptedDatabase(
          location,
          keyName: 'm510-overlap',
          platform: platform,
        ),
        gate: const AndroidDatabaseGate(),
        onLeaseTiming: (wait, held) {
          if (Zone.current[leaseLabel] case final String label) {
            (timings[label] ??= []).add((
              waitUs: wait.inMicroseconds,
              heldUs: held.inMicroseconds,
            ));
          }
        },
      );
      final app = AppServices(coordinator, backupPlatform: platform);
      try {
        await app.management.configure(
          'SYNTHETIC PRICING OVERLAP',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
        await app.settings.applyStoreProfile(
          await app.settings.previewStoreProfile(
            template: StoreProfileTemplate.growing,
          ),
        );
        final id = await app.inventory.create(
          ProductInput(
            name: 'Synthetic overlap target',
            sku: 'M510-OVERLAP',
            sellingPrice: Rupiah(10000),
          ),
          stockTracking: false,
          referenceCost: CostAmount.fromRupiah(Rupiah(3000)),
        );
        await app.pricing.savePromotion(
          AdaptivePromotion(
            const IdGenerator().next().value,
            1,
            'Overlap promotion',
            AdaptivePromoKind.percent,
            value: 2000,
            skus: {id.value},
          ),
          active: true,
        );
        final seed = await coordinator.read(
          (sql) async => (await sql.query(
            'products',
            where: 'id=?',
            whereArgs: [id.value],
          )).single,
        );
        for (var offset = 0; offset < 10000; offset += 2000) {
          await coordinator.transaction((sql) async {
            final columns = seed.keys.toList();
            final overrides = {
              'id': "'51000000-0000-4000-8000-' || printf('%012d', n)",
              'sku': "'OTHER-' || printf('%06d', n)",
              'name': "'Synthetic unrelated ' || n",
              'normalized_name': "'synthetic unrelated ' || n",
              'compact_name': "'syntheticunrelated' || n",
            };
            final sqlColumns = columns.map((name) => '"$name"').join(',');
            final expressions = columns
                .map((name) => overrides[name] ?? '?')
                .join(',');
            await sql.rawInsert(
              '''WITH RECURSIVE seq(n) AS (
              VALUES(?) UNION ALL SELECT n+1 FROM seq WHERE n<?
            ) INSERT INTO products($sqlColumns) SELECT $expressions FROM seq''',
              [
                offset + 1,
                offset + 2000,
                for (final name in columns)
                  if (!overrides.containsKey(name)) seed[name],
              ],
            );
          });
        }

        // One persistent catalog and one decoded 10,000-row input. Each sample
        // starts inside a real importer transaction immediately after a write.
        final csv = StringBuffer('Name,SKU,Selling price\n');
        for (var index = 0; index < 10000; index++) {
          csv.writeln('Synthetic other $index,M510-OTHER-$index,1000');
        }
        final sheet = CatalogMapping.decode(
          Uint8List.fromList(utf8.encode(csv.toString())),
        ).sheets.single;
        final header = sheet.rows.first;
        final mapping = CatalogMapping.suggest(
          CatalogData.products,
          header,
          sheet.rows.skip(1),
        );
        Future<CatalogImportPlan> preview(int offset) =>
            app.inventory.previewCatalog(
              data: CatalogData.products,
              sheet: sheet,
              header: header,
              mapping: mapping,
              delimited: true,
              options: const CatalogImportOptions(),
              offset: offset,
            );
        var draft = await app.cart.open();
        Future<void> submit() async {
          final sale = await app.checkout.submit(
            draft.id,
            draft.revision,
            const CheckoutInput(),
          );
          expect(sale.total.amountMinor, 8000);
        }

        expect((await app.search.scan('M510-OVERLAP')).id, id);
        draft = await app.cart.add(draft.id, id);
        await submit();
        draft = await app.cart.next(draft.id);
        for (final (caseIndex, (addToCart, directSubmit))
            in conditions.indexed) {
          final offset = caseIndex * 100;
          var posted = 0;
          for (var index = 0; index < 20; index++) {
            timings.clear();
            if (!addToCart) {
              draft = await app.cart.add(draft.id, id);
              expect(draft.total.amountMinor, 8000);
            }
            final plan = await preview(offset);
            expect(plan.total, 10000);
            expect(plan.alreadyPosted, posted);
            final facts = {
              'sample': index,
              'toCart': addToCart ? 1 : 0,
              'direct': directSubmit ? 1 : 0,
            };
            Future<void>? operation;
            var complete = false;
            var importSettled = false;
            Future<void> overlap() async {
              final clock = Stopwatch()..start();
              if (directSubmit) {
                facts['secondWhileImport'] = 1;
                await measure('submit', submit);
                facts['submitUs'] = clock.elapsedMicroseconds;
                return;
              }
              final item = await measure(
                'lookup',
                () => app.search.scan('M510-OVERLAP'),
              );
              final lookupUs = clock.elapsedMicroseconds;
              expect(item.id, id);
              facts['lookupUs'] = lookupUs;
              facts['secondWhileImport'] = importSettled ? 0 : 1;
              final second = addToCart ? 'add' : 'submit';
              await measure(second, () async {
                if (addToCart) {
                  draft = await app.cart.add(draft.id, item.id);
                  expect(draft.total.amountMinor, 8000);
                } else {
                  await submit();
                }
              });
              final total = clock.elapsedMicroseconds;
              facts['${second}Us'] = total - lookupUs;
              facts['totalUs'] = total;
              complete = true;
            }

            final postedBefore = posted;
            var interrupted = false;
            try {
              await measure(
                'import',
                () => app.inventory.postCatalog(
                  plan,
                  stillOpen: () => !addToCart || !complete,
                  committed: (count) => posted += count,
                  progress: (_) => operation ??= overlap(),
                ),
              );
            } on AppError catch (error) {
              expect(error.message, 'm59ReviewAgain');
              interrupted = true;
            } finally {
              importSettled = true;
            }
            await operation!;
            expect(interrupted, isTrue);
            expect(posted - postedBefore, inInclusiveRange(2, 4));
            for (final entry in timings.entries) {
              facts['${entry.key}WaitUs'] = entry.value.fold(
                0,
                (total, value) => total + value.waitUs,
              );
              final held = entry.value.map((value) => value.heldUs);
              facts['${entry.key}MaxLeaseUs'] = held.reduce(
                (a, b) => a > b ? a : b,
              );
            }
            expect(
              facts[directSubmit ? 'submitWaitUs' : 'lookupWaitUs'],
              greaterThan(0),
            );
            samples.add(facts);
            debugPrint('M510_SAMPLE ${jsonEncode(facts)}');
            if (addToCart) await submit();
            draft = await app.cart.next(draft.id);
          }
          final resumed = await preview(offset);
          expect(resumed.alreadyPosted, posted);
          expect(resumed.count(CatalogDisposition.add), 100 - posted);
          await app.inventory.postCatalog(resumed);
        }
        expect((await app.reports.reconcile()).consistent, isTrue);
        await coordinator.read((sql) async {
          await DatabaseValidation.integrity(sql);
          final sales = Sqflite.firstIntValue(
            await sql.rawQuery('SELECT count(*) FROM sale_transactions'),
          );
          final products = Sqflite.firstIntValue(
            await sql.rawQuery('SELECT count(*) FROM products'),
          );
          expect(sales, expectedSales);
          expect(products, expectedProducts);
        });
        debugPrint(
          'M510_PRICING_RESULT ${jsonEncode({'profile': kProfileMode, 'inputRows': 10000, 'samples': samples.length, 'sales': expectedSales, 'products': expectedProducts, 'saleMinor': 8000, 'integrity': true})}',
        );
      } finally {
        await coordinator.close();
        await path.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 15)),
  );
}
