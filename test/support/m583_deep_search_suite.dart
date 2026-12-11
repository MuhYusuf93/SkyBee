import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/cashier/application/deep_cashier_search.dart';
import 'package:kasir_app/features/cashier/domain/product_search_page.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/catalog/domain/deep_search.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/product_group.dart';
import 'package:kasir_app/data/repositories/deep_catalog_query.dart';
import 'package:kasir_app/data/repositories/deep_catalog_stages.dart';
import 'database_contract_suite.dart';
import 'package:sqflite/sqflite.dart';

/// The same production queries run against Windows SQLite and native SQLCipher.
void m583DeepSearchSuite(
  DatabaseFactory factory,
  Future<String> Function() path,
) {
  test(
    'M583 staged facets preserve exact prefix, rank, cursor and counts during inventory writes',
    () async {
      final file = await path();
      final db = DatabaseCoordinator(factory: factory, databasePath: file);
      try {
        final app = AppServices(db);
        const names = [
          'Kopi Satu',
          'Kopi Dua',
          'Kopi Tiga',
          'Kopi Empat',
          'Kopi Lima',
          'Kopi Enam',
          'Kopi Tujuh',
          'Kopi Delapan',
        ];
        for (final (index, name) in names.indexed) {
          final group = fixtureId(index + 50);
          await db.transaction((sql) async {
            await sql.insert('product_groups', {
              'id': group,
              'name': 'Grüp ${index + 1}',
            });
            await sql.insert('products', {
              ...productRow(index + 1, name),
              'product_group_id': group,
              'size_unit': 'g',
              'size_milli': 10000 * (index + 1),
            });
          });
        }
        final req = DeepSearchRequest(query: 'koppi');
        final query = DeepCatalogQuery(req, groupAliases: true);
        Future<String> guard(DatabaseExecutor sql) async =>
            '${db.generation}:${await DeepCatalogStages.context(sql)}';
        DeepCatalogStages stages(DeepCatalogQuery q) =>
            DeepCatalogStages(db, q, guard, batchSize: 2);

        Future<CatalogFacetPage> baseline(
          DeepCatalogQuery q,
          CatalogFacet f, {
          String prefix = '',
          CatalogFacetCursor? after,
        }) => db.read(
          (sql) async => q.readFacet(
            sql,
            f,
            scope: await guard(sql),
            prefix: prefix,
            limit: 2,
            after: after,
          ),
        );
        final writes = <Future<void>>[];
        final order = <String>[];
        Future<void>? foreground;
        final result = await stages(query).facets(
          CatalogFacet.values,
          limit: 2,
          onSql: () {
            order.add('facet');
            // A barcode reads the SKU before it can enqueue the cart write.
            // Neither command should wait behind a second background batch.
            foreground ??= () async {
              await db.read((_) async {});
              await db.transaction((_) async {
                order.add('cart');
              });
            }();
            // This write is actually queued behind each stage. Stock-only writes
            // advance the old catalogue epoch and must not restart the traversal.
            writes.add(
              db.transaction((sql) async {
                await sql.rawUpdate(
                  'UPDATE products SET stock_quantity=stock_quantity+1 WHERE id=?',
                  [fixtureId(1)],
                );
                await sql.rawUpdate(
                  'UPDATE products SET stock_quantity=stock_quantity+1 WHERE id=?',
                  [fixtureId(8)],
                );
              }, inventoryChanged: true),
            );
          },
        );
        await Future.wait(writes);
        await foreground;
        expect(order.take(3), ['facet', 'cart', 'facet']);
        expect(writes.length, greaterThan(2));
        List<Object?> signature(CatalogFacetPage page) => [
          page.hasMore,
          page.nextCursor,
          [for (final o in page.options) (o.id, o.label, o.detail, o.skuCount)],
        ];
        for (final f in CatalogFacet.values) {
          expect(signature(result[f]!), signature(await baseline(query, f)));
        }
        final cursor = result[CatalogFacet.group]!.nextCursor!;
        final next = (await stages(query).facets(
          [CatalogFacet.group],
          limit: 2,
          after: cursor,
        ))[CatalogFacet.group]!;
        expect(
          signature(next),
          signature(await baseline(query, CatalogFacet.group, after: cursor)),
        );
        final selected = DeepCatalogQuery(
          DeepSearchRequest(
            query: 'koppi',
            facets: {
              CatalogFacet.group: {fixtureId(50)},
            },
          ),
          groupAliases: true,
        );
        final excluded = (await stages(selected).facets(
          [CatalogFacet.group],
          prefix: 'grü',
          limit: 2,
        ))[CatalogFacet.group]!;
        expect(
          signature(excluded),
          signature(
            await baseline(selected, CatalogFacet.group, prefix: 'grü'),
          ),
        );
        // A strong group alias is outside the name/alias typo shortlist.
        // It must still participate in final ranking before the weak matches.
        final strongId = EntityId(fixtureId(11));
        await db.transaction((sql) async {
          final group = fixtureId(65);
          await sql.insert('product_groups', {
            'id': group,
            'name': 'Minuman Dingin',
          });
          await sql.insert('product_group_aliases', {
            'normalized_alias': 'koppi',
            'group_id': group,
          });
          await sql.insert('products', {
            ...productRow(11, 'Aqua Botol'),
            'product_group_id': group,
            'stock_tracking_enabled': 0,
            'stock_quantity': 999,
            'reference_cost_micros': 1000000,
          });
        });
        final shortlistSql = query.matches(shortlistOnly: true);
        final shortlist = await db.read(
          (sql) => sql.rawQuery(shortlistSql.sql, shortlistSql.arguments),
        );
        expect(
          shortlist.map((row) => row['id']),
          isNot(contains(strongId.value)),
        );
        final plain = await app.search.deepPage(
          req,
          pageSize: 2,
          useStages: false,
        );
        final staged = await app.search.deepPage(
          req,
          pageSize: 2,
          useStages: true,
        );
        expect(
          staged.items.map((sku) => sku.id),
          plain.items.map((sku) => sku.id),
        );
        expect(staged.items.first.id, strongId);
        expect(staged.nextCursor, plain.nextCursor);
        final boundedRequest = DeepSearchRequest(
          query: 'koppi kopi',
          typoBudget: 3,
        );
        final boundedQuery = DeepCatalogQuery(
          boundedRequest,
          groupAliases: true,
        );
        final fullShortlist = boundedQuery.matches(shortlistOnly: true);
        final orderedIds = await db.read(
          (sql) => sql.rawQuery(fullShortlist.sql, fullShortlist.arguments),
        );
        final rangedIds = <Map<String, Object?>>[];
        await stages(boundedQuery).visitRanges((sql, range) async {
          final remaining = boundedRequest.typoBudget - rangedIds.length;
          if (remaining == 0) return false;
          final segment = boundedQuery.matches(
            range: range,
            shortlistOnly: true,
            shortlistLimit: remaining,
          );
          rangedIds.addAll(await sql.rawQuery(segment.sql, segment.arguments));
          return true;
        });
        expect(orderedIds.length, greaterThan(0));
        expect(rangedIds, orderedIds);
        final replacement = DeepSearchRequest(query: 'kopi satu');
        final expectedReplacement = await app.search.deepPage(
          replacement,
          useStages: false,
        );
        var replacementStages = 0;
        final batchedReplacement = await app.search.deepPage(
          replacement,
          useStages: true,
          onSearchSql: () => replacementStages++,
        );
        expect(replacementStages, greaterThan(0));
        expect(
          batchedReplacement.items.map((sku) => sku.id),
          expectedReplacement.items.map((sku) => sku.id),
        );
        expect(batchedReplacement.nextCursor, expectedReplacement.nextCursor);
      } finally {
        await db.close();
        await factory.deleteDatabase(file);
      }
    },
  );

  test(
    'M583 staged reads reject mutations, authorization loss and replacement before publication',
    () async {
      final file = await path();
      final db = DatabaseCoordinator(factory: factory, databasePath: file);
      try {
        await db.transaction((sql) async {
          for (var index = 1; index < 5; index++) {
            await sql.insert('products', productRow(index, 'Kopi $index'));
          }
        });
        const cancelled = DeepSearchSuperseded();
        final query = DeepCatalogQuery(
          DeepSearchRequest(query: 'kopi'),
          groupAliases: true,
        );
        var current = true;
        var authorization = 0;
        var day = '2026-12-11';
        final mutations = <Future<void> Function()>[
          () => db.transaction(
            (sql) => sql.update(
              'products',
              {'is_deleted': 1},
              where: 'id=?',
              whereArgs: [fixtureId(1)],
            ),
          ),
          () => db.transaction(
            (sql) => sql.update(
              'products',
              {
                'name': 'Revised',
                'normalized_name': 'revised',
                'compact_name': 'revised',
              },
              where: 'id=?',
              whereArgs: [fixtureId(2)],
            ),
          ),
          () => db.transaction(
            (sql) => sql.insert('product_aliases', {
              'product_id': fixtureId(3),
              'normalized_alias': 'kopi prima',
            }),
          ),
          () => db.transaction(
            (sql) => sql.insert('product_groups', {
              'id': fixtureId(42),
              'name': 'Other',
            }),
          ),
          () async {
            day = '2026-12-12';
          },
          () async {
            authorization++;
          },
          () async {
            current = false;
          },
          () => db.maintenance((_) async {}),
        ];
        for (final (index, mutate) in mutations.indexed) {
          current = true;
          Future<void>? queued;
          final stages = DeepCatalogStages(db, query, (sql) async {
            if (!current) throw cancelled;
            final context = await DeepCatalogStages.context(sql);
            return '${db.generation}:${context.membership}:$authorization:$day';
          }, batchSize: 1);
          await expectLater(
            stages.facets(
              [CatalogFacet.group],
              onSql: () {
                queued ??= index == 7
                    ? mutate()
                    : (index < 4
                          ? mutate()
                          : db.read((_) async {}).then((_) => mutate()));
              },
            ),
            throwsA(switch (index) {
              6 => same(cancelled),
              7 => isA<AppError>().having(
                (error) => error.message,
                'message',
                'm53WarehouseChanged',
              ),
              _ => isA<AppError>(),
            }),
          );
          await queued;
        }
      } finally {
        await db.close();
        await factory.deleteDatabase(file);
      }
    },
  );

  test('M583 schema 60 upgrades without rewriting catalogue facts', () async {
    final file = await path();
    final old = DatabaseCoordinator(
      factory: factory,
      databasePath: file,
      schemaVersion: 60,
    );
    final current = DatabaseCoordinator(factory: factory, databasePath: file);
    try {
      final original = await old.transaction((sql) async {
        await sql.insert('products', {
          ...productRow(72, 'Kopi 600 ml'),
          'barcode': '00489191',
          'stock_quantity': 7,
        });
        return (await sql.query('products')).single;
      });
      await old.close();
      await current.read((sql) async {
        expect(await sql.getVersion(), Schema.version);
        expect((await sql.query('products')).single, original);
        expect((await DeepCatalogStages.context(sql)).membership, 0);
        expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
        expect(
          (await sql.rawQuery('PRAGMA quick_check')).single.values.single,
          'ok',
        );
      });
      await current.transaction((sql) async {
        await sql.rawUpdate('UPDATE products SET stock_quantity=8');
        expect((await DeepCatalogStages.context(sql)).membership, 0);
        await sql.rawUpdate('UPDATE products SET selling_price_rupiah=24000');
        expect((await DeepCatalogStages.context(sql)).membership, 1);
      });
    } finally {
      await old.close();
      await current.close();
      await factory.deleteDatabase(file);
    }
  });

  test('M583 failed V61 upgrade rolls back and can be retried', () async {
    final file = await path();
    final original = DatabaseCoordinator(
      factory: factory,
      databasePath: file,
      schemaVersion: 60,
    );
    final upgraded = DatabaseCoordinator(factory: factory, databasePath: file);
    final product = productRow(73, 'Kopi Sintetis');
    try {
      await original.transaction((sql) => sql.insert('products', product));
      await original.close();

      var injected = false;
      await expectLater(
        factory.openDatabase(
          file,
          options: OpenDatabaseOptions(
            version: 61,
            singleInstance: false,
            onUpgrade: (sql, previous, next) async {
              await Schema.migrate(sql, previous, next);
              injected = true;
              throw StateError('Synthetic V61 interruption');
            },
          ),
        ),
        throwsA(anything),
      );
      expect(injected, isTrue);
      final rolledBack = await factory.openDatabase(
        file,
        options: OpenDatabaseOptions(singleInstance: false),
      );
      try {
        expect(await rolledBack.getVersion(), 60);
        expect(await rolledBack.query('products', columns: ['id', 'name']), [
          {'id': product['id'], 'name': product['name']},
        ]);
        expect(
          await rolledBack.rawQuery(
            "SELECT name FROM sqlite_master WHERE name LIKE 'deep_membership_%'",
          ),
          isEmpty,
        );
      } finally {
        await rolledBack.close();
      }

      await upgraded.read((sql) async {
        expect(await sql.getVersion(), 61);
        expect((await DeepCatalogStages.context(sql)).membership, 0);
        expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
        expect(
          (await sql.rawQuery('PRAGMA quick_check')).single.values.single,
          'ok',
        );
      });
      final writer = await factory.openDatabase(
        file,
        options: OpenDatabaseOptions(singleInstance: false),
      );
      try {
        await writer.rawUpdate('UPDATE products SET stock_quantity=2');
        expect((await upgraded.read(DeepCatalogStages.context)).membership, 0);
        await writer.rawUpdate("UPDATE products SET barcode='00102'");
        await writer.rawUpdate('UPDATE products SET is_deleted=1');
        await writer.rawUpdate('UPDATE products SET is_deleted=0');
        expect((await upgraded.read(DeepCatalogStages.context)).membership, 3);
      } finally {
        await writer.close();
      }
    } finally {
      await original.close();
      await upgraded.close();
      await factory.deleteDatabase(file);
    }
  });

  test('M583 fast text matching keeps punctuation and abbreviations', () async {
    final db = DatabaseCoordinator(
      factory: factory,
      databasePath: await path(),
    );
    try {
      const names = [
        'Kopi siap',
        'Kopi utuh',
        'Kopi Awan',
        'Ekonomi kopian',
        '(Ko)-pi',
        'Kuat Orang Paham Ini',
        'Kura Pis Orang Ikan',
        'Lemon/Sabun',
        'Sa-bun Lemon',
        'Sabun lem-on',
        'Sa Lemon',
      ];
      const ids = IdGenerator();
      await db.transaction((sql) async {
        final batch = sql.batch();
        for (final (index, name) in names.indexed) {
          final normalized = normalizeName(name);
          batch.insert('products', {
            'id': ids.next().value,
            'name': name,
            'sku': 'M583-TEST-$index',
            'normalized_name': normalized,
            'compact_name': normalized.replaceAll(' ', ''),
            'selling_price_rupiah': 12000,
            if (name != 'Kopi Awan') ...{
              'stock_tracking_enabled': 0,
              'stock_quantity': 999,
              'reference_cost_micros': 1000000,
            },
            'created_at': 1,
            'updated_at': 1,
          });
        }
        await batch.commit(noResult: true);
      });

      final app = AppServices(db);
      Future<List<String>> search(String text) async {
        final page = await app.search.deepPage(
          DeepSearchRequest(query: text, typoBudget: 0),
        );
        return page.items.map((product) => product.name).toList();
      }

      final coffee = await search('kopi');
      expect(coffee.first, 'Kopi siap');
      expect(coffee, unorderedEquals(names.take(6)));
      expect(coffee.last, 'Kopi Awan');
      final request = DeepSearchRequest(query: 'kopi');
      final first = await app.search.deepPage(request, pageSize: 1);
      final second = await app.search.deepPage(
        request,
        pageSize: 1,
        after: first.nextCursor,
      );
      final third = await app.search.deepPage(
        request,
        pageSize: 1,
        after: second.nextCursor,
      );
      expect(
        [first, second, third].map((page) => page.items.single.name),
        coffee.take(3),
      );
      expect(await search('sabun lemon'), ['Lemon/Sabun']);
      expect(await search('salemon'), ['Sa Lemon']);
    } finally {
      await db.close();
      await factory.deleteDatabase(db.databasePath);
    }
  });

  test(
    'M583 queued obsolete search releases FIFO without reading SKU data',
    () async {
      final db = DatabaseCoordinator(
        factory: factory,
        databasePath: await path(),
      );
      final release = Completer<void>();
      try {
        final app = AppServices(db);
        final entered = Completer<void>();
        final blocking = db.read((_) async {
          entered.complete();
          await release.future;
        });
        await entered.future;
        var obsolete = false;
        var admissionChecks = 0;
        void requireCurrent() {
          admissionChecks++;
          if (obsolete) throw const DeepSearchSuperseded();
        }

        final request = DeepSearchRequest(query: 'fixture');
        final page = expectLater(
          app.search.deepPage(request, requireCurrent: requireCurrent),
          throwsA(isA<DeepSearchSuperseded>()),
        );
        final facet = expectLater(
          app.search.deepFacet(
            request,
            CatalogFacet.group,
            requireCurrent: requireCurrent,
          ),
          throwsA(isA<DeepSearchSuperseded>()),
        );
        final following = db.transaction(
          (sql) => sql.rawQuery('PRAGMA foreign_key_check'),
        );
        expect(admissionChecks, 0);
        obsolete = true;
        release.complete();
        await blocking;
        await page;
        await facet;
        expect(admissionChecks, 2);
        expect(await following, isEmpty);
        expect((await app.cart.open()).lines, isEmpty);
        expect((await app.search.deepPage(request)).items, isEmpty);
      } finally {
        if (!release.isCompleted) release.complete();
        await db.close();
        await factory.deleteDatabase(db.databasePath);
      }
    },
  );

  test(
    'M583 strict Global and ranked Scoped use the same group and size metadata',
    () async {
      final db = DatabaseCoordinator(
        factory: factory,
        databasePath: await path(),
      );
      try {
        final app = AppServices(db);
        await app.management.configure('Public search fixture', '0001', '0001');
        await app.management.unlock('0001');
        await db.transaction(
          (sql) => sql.update('store_feature_policy', {
            'product_groups_enabled': 1,
          }, where: 'id=1'),
        );
        const ids = IdGenerator();
        final group = await app.inventory.createProductGroup(
          draftId: ids.next(),
          name: 'So Klin Softergent',
          attributeLabel: 'Aroma',
          searchAliases: const ['Laundry bundle'],
          products: [
            for (final (name, variant, size, unit) in [
              ('Bubuk 1', 'Lavender', 400000, 'g'),
              ('Bubuk 2', 'Lavender', 800000, 'g'),
              ('Bubuk 3', 'Citrus', 400000, 'g'),
              ('Cair 1', 'Lavender', 700000, 'ml'),
            ])
              GroupedProductInput(
                ProductInput(
                  name: name,
                  sellingPrice: Money(12000, 'IDR', 0),
                  attributes: ProductAttributes(sizeMilli: size, unit: unit),
                ),
                choice: ProductGroupChoice(variant: variant),
                stockTracking: false,
                referenceCost: CostAmount.fromMoney(Money(6000, 'IDR', 0)),
              ),
          ],
        );
        final quick = await app.search.page(
          'so klin lavender 0,4 kg',
          order: ProductSearchOrder.adaptive,
        );
        expect(quick.items.single.name, 'Bubuk 1');
        expect(quick.items.single.groupWithAlternatives, group);
        final global = DeepSearchRequest(query: 'lavender 400g');
        expect((await app.search.deepPage(global)).items.map((p) => p.name), [
          'Bubuk 1',
        ]);
        final scoped = DeepSearchRequest(
          groupId: group,
          rankingHint: 'lavender 400g',
        );
        final first = await app.search.deepPage(scoped, pageSize: 1);
        expect(first.items.single.name, 'Bubuk 1');
        expect(first.nextCursor, isNotNull);
        final rest = await app.search.deepPage(scoped, after: first.nextCursor);
        expect(
          rest.items.map((p) => p.name),
          unorderedEquals(['Bubuk 2', 'Bubuk 3', 'Cair 1']),
        );
        await expectLater(
          app.search.deepPage(global, after: first.nextCursor),
          throwsA(isA<AppError>()),
        );
        final size = await app.search.deepFacet(scoped, CatalogFacet.size);
        expect(
          {for (final item in size.options) item.id: item.skuCount},
          {'weight:400000': 2, 'weight:800000': 1, 'volume:700000': 1},
        );
        final sizePage = await app.search.deepFacet(
          scoped,
          CatalogFacet.size,
          limit: 2,
        );
        expect(sizePage.options, hasLength(2));
        expect(sizePage.nextCursor, isNotNull);
        final sizeRest = await app.search.deepFacet(
          scoped,
          CatalogFacet.size,
          limit: 2,
          after: sizePage.nextCursor,
        );
        expect(sizeRest.options, hasLength(1));
        expect(sizeRest.nextCursor, isNull);
        expect(
          [...sizePage.options, ...sizeRest.options].map((option) => option.id),
          unorderedEquals(['weight:400000', 'weight:800000', 'volume:700000']),
        );
        await expectLater(
          app.search.deepFacet(
            scoped,
            CatalogFacet.size,
            limit: 2,
            prefix: 'weight',
            after: sizePage.nextCursor,
          ),
          throwsA(isA<AppError>()),
        );
        final foundSize = await app.search.deepFacet(
          scoped,
          CatalogFacet.size,
          prefix: '400g',
        );
        expect(foundSize.options.single.id, 'weight:400000');
        expect(foundSize.options.single.label, '400 g');
        expect(foundSize.options.single.detail, 'weight');
        final variants = (await app.search.deepFacet(
          scoped,
          CatalogFacet.variant,
        )).options;
        final lavender = variants
            .singleWhere((item) => item.label == 'Lavender')
            .id;
        final citrus = variants
            .singleWhere((item) => item.label == 'Citrus')
            .id;
        DeepSearchRequest filtered(Set<String> variantIds) => DeepSearchRequest(
          groupId: group,
          facets: {
            CatalogFacet.variant: variantIds,
            CatalogFacet.size: {'weight:400000'},
          },
        );
        final one = filtered({lavender});
        expect((await app.search.deepPage(one)).items.single.name, 'Bubuk 1');
        final other = await app.search.deepFacet(one, CatalogFacet.variant);
        expect(
          other.options.map((item) => item.id),
          unorderedEquals([lavender, citrus]),
        );
        expect(
          (await app.search.deepPage(
            filtered({lavender, citrus}),
          )).items.length,
          2,
        );
        final exactId = await app.inventory.create(
          ProductInput(
            name: 'Kode menyerupai ukuran',
            barcode: 'lavender 400g',
            sellingPrice: Money(12000, 'IDR', 0),
            attributes: ProductAttributes(sizeMilli: 900000, unit: 'ml'),
          ),
          stockTracking: false,
          referenceCost: CostAmount.fromMoney(Money(3000, 'IDR', 0)),
        );
        expect((await app.search.scan('lavender 400g')).id, exactId);
        expect(
          (await app.search.deepPage(global)).items.map((item) => item.id),
          contains(exactId),
        );
        final legacy = await app.inventory.create(
          ProductInput(
            name: 'Legacy Aqua (0,6-l)',
            sellingPrice: Money(12000, 'IDR', 0),
          ),
          stockTracking: false,
          referenceCost: CostAmount.fromMoney(Money(3000, 'IDR', 0)),
        );
        await app.inventory.create(
          ProductInput(
            name: 'Legacy Aqua (600.ml)',
            sellingPrice: Money(12000, 'IDR', 0),
          ),
          stockTracking: false,
          referenceCost: CostAmount.fromMoney(Money(3000, 'IDR', 0)),
        );
        for (final query in [
          'aqua 600 ml',
          'aqua 0,6 l',
          'aqua 0.6 l',
          'aqau 600ml',
        ]) {
          final request = DeepSearchRequest(query: query);
          expect(
            (await app.search.deepPage(request)).items.map((item) => item.id),
            [legacy],
            reason: query,
          );
          expect(
            (await app.search.deepFacet(
              request,
              CatalogFacet.group,
            )).options.map((option) => option.skuCount),
            [1],
            reason: query,
          );
        }
        final currentSizePage = await app.search.deepFacet(
          scoped,
          CatalogFacet.size,
          limit: 2,
        );
        final aliases = await app.search.deepPage(
          DeepSearchRequest(query: 'laundry bundle'),
        );
        expect(aliases.items.length, 4);
        final aliasSizes = await app.search.deepFacet(
          DeepSearchRequest(query: 'laundry bundle'),
          CatalogFacet.size,
        );
        expect(
          aliasSizes.options.map((option) => option.skuCount),
          unorderedEquals([1, 1, 2]),
        );
        await expectLater(
          app.search.scan('laundry bundle'),
          throwsA(isA<AppError>()),
        );
        final currentItems = await app.search.deepPage(scoped, pageSize: 1);
        final current = await app.inventory.productGroup(group);
        await expectLater(
          app.inventory.editProductGroup(
            group,
            expectedRevision: current.revision,
            name: current.name,
            archived: false,
            searchAliases: const ['Bubuk 1'],
          ),
          throwsA(isA<AppError>()),
        );
        expect((await app.inventory.productGroup(group)).searchAliases, [
          'laundry bundle',
        ]);
        await app.inventory.editProductGroup(
          group,
          expectedRevision: current.revision,
          name: 'Fresh title',
          archived: false,
        );
        await expectLater(
          app.search.deepPage(scoped, after: currentItems.nextCursor),
          throwsA(isA<AppError>()),
        );
        await expectLater(
          app.search.deepFacet(
            scoped,
            CatalogFacet.size,
            limit: 2,
            after: currentSizePage.nextCursor,
          ),
          throwsA(isA<AppError>()),
        );
        expect((await app.cart.open()).lines, isEmpty);
      } finally {
        await db.close();
        await factory.deleteDatabase(db.databasePath);
      }
    },
  );
  test(
    'M583 checkout and receiving stay consistent with queued deep search and facets',
    () async {
      final db = DatabaseCoordinator(
        factory: factory,
        databasePath: await path(),
      );
      try {
        final app = AppServices(db);
        await app.management.configure(
          'Public concurrent search fixture',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
        await db.transaction(
          (sql) => sql.update('store_feature_policy', {
            'product_groups_enabled': 1,
          }, where: 'id=1'),
        );
        final group = await app.inventory.createProductGroup(
          draftId: const IdGenerator().next(),
          name: 'Concurrent Powder',
          products: [
            for (final cartons in [400000, 800000])
              GroupedProductInput(
                ProductInput(
                  name: 'Lavender $cartons',
                  sellingPrice: Rupiah(12000),
                  attributes: ProductAttributes(sizeMilli: cartons, unit: 'g'),
                ),
                initialQuantity: 3,
                unitCost: CostAmount.fromRupiah(Rupiah(5000)),
              ),
          ],
        );
        final scoped = DeepSearchRequest(groupId: group, rankingHint: '400g');
        final sku = (await app.search.deepPage(scoped)).items.first;
        var draft = await app.cart.open();
        draft = await app.cart.add(draft.id, sku.id);
        final clock = Stopwatch()..start();
        final completedMs = <String, int>{};
        Future<T> observe<T>(String action, Future<T> pending) async {
          final value = await pending;
          completedMs[action] = clock.elapsedMilliseconds;
          return value;
        }

        final receiptPending = observe(
          'checkout',
          app.checkout.submit(draft.id, draft.revision, const CheckoutInput()),
        );
        final searchPending = observe('scoped', app.search.deepPage(scoped));
        final facetPending = observe(
          'facet',
          app.search.deepFacet(scoped, CatalogFacet.size),
        );
        final receivePending = observe(
          'receiving',
          app.inventory.receive(
            sku.id,
            2,
            CostAmount.fromRupiah(Rupiah(5000)),
            operationKey: 'm583-concurrent-receive',
          ),
        );
        await Future.wait<void>([
          receiptPending.then((_) {}),
          searchPending.then((_) {}),
          facetPending.then((_) {}),
          receivePending.then((_) {}),
        ]);
        final receipt = await receiptPending;
        expect(receipt.total.amountMinor, 12000);
        expect(receipt.total.currencyCode, 'IDR');
        expect(receipt.items, hasLength(1));
        expect(
          (await searchPending).items.map((item) => item.id),
          contains(sku.id),
        );
        expect((await facetPending).options.map((option) => option.skuCount), [
          1,
          1,
        ]);
        final stored = await app.inventory.detail(sku.id);
        expect(stored.quantity, 4);
        expect(stored.valueMicros, CostAmount.fromRupiah(Rupiah(20000)).micros);
        await db.read((sql) async {
          final saleRows = await sql.query('sale_transactions');
          final saleItems = await sql.query('sale_transaction_items');
          expect(saleRows.single['id'], receipt.id.value);
          expect(saleItems.single['product_id'], sku.id.value);
          expect(saleItems.single['product_name_snapshot'], sku.displayName);
          expect(
            saleRows.single['cost_micros'],
            CostAmount.fromRupiah(Rupiah(5000)).micros,
          );
          expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
        });
        // ignore: avoid_print
        print('M583_CONCURRENT completion_from_start_ms=$completedMs');
      } finally {
        await db.close();
        await factory.deleteDatabase(db.databasePath);
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
