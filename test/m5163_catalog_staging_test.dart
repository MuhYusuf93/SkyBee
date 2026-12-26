import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_document.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_mapping.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/settings/domain/store_feature_policy.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  m5163CatalogStagingSuite(
    () async => DatabaseCoordinator(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    ),
  );
}

void m5163CatalogStagingSuite(Future<DatabaseCoordinator> Function() create) {
  test(
    'staged catalog indexes cross-page duplicates and refreshes the SQL plan',
    () async {
      const rows = 10000;
      final database = await create();
      addTearDown(database.close);
      final app = AppServices(database);
      await app.management.configure(
        'Synthetic catalog staging',
        '0001',
        '0001',
      );
      await app.management.unlock('0001');
      await app.settings.saveFeaturePolicy(
        const StoreFeaturePolicy(
          enforced: true,
          stockMode: StockMode.off,
          cost: false,
        ),
      );
      const benchmark = bool.fromEnvironment('KASIR_M5163_BENCHMARK');
      if (benchmark) {
        for (final size in [100, 1000, 5000, 10000, 50000]) {
          final source = StringBuffer('Name,SKU,Selling price\n');
          for (var i = 0; i < size; i++) {
            source.writeln('Synthetic source $i,PERF$i,12500');
          }
          final bytes = Uint8List.fromList(utf8.encode(source.toString()));
          final parse = Stopwatch()..start();
          final sheet = CatalogMapping.decode(bytes).sheets.single;
          final header = sheet.rows.first;
          final parseUs = parse.elapsedMicroseconds;
          final map = CatalogMapping.suggest(
            CatalogData.products,
            header,
            sheet.rows.skip(1),
          );
          final stage = CatalogPreviewSession();
          Future<CatalogImportPlan> page(CatalogPreviewSession? session) =>
              app.inventory.previewCatalog(
                data: CatalogData.products,
                sheet: sheet,
                header: header,
                mapping: map,
                options: const CatalogImportOptions(),
                delimited: true,
                offset: size - 100,
                session: session,
              );
          final repeated = <int>[], staged = <int>[];
          Future<void> record(
            List<int> samples,
            int run,
            CatalogPreviewSession? state,
          ) async {
            final watch = Stopwatch()..start();
            final preview = await page(state);
            if (run >= 0) samples.add(watch.elapsedMicroseconds);
            expect(preview.total, size);
            expect(preview.rows.length, 100);
          }

          for (var i = -2; i < 20; i++) {
            if (i.isEven) await record(repeated, i, null);
            await record(staged, i, stage);
            if (i.isOdd) await record(repeated, i, null);
          }
          // ignore: avoid_print
          print(
            'M5163_CATALOG ${jsonEncode({'rows': size, 'bytes': bytes.length, 'parseUs': parseUs, 'warmups': 2, 'reindexUs': repeated, 'stagedUs': staged, 'processMaxRss': ProcessInfo.maxRss})}',
          );
        }
      }
      final csv = StringBuffer('Name,SKU,Selling price\n');
      for (var i = 0; i < rows; i++) {
        csv.writeln(
          'Synthetic SKU $i,${i == rows - 1 ? 'SKU0' : 'SKU$i'},12500',
        );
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
      final session = CatalogPreviewSession();
      var checks = 0;
      Future<CatalogImportPlan> preview(
        int at, {
        CatalogSheet? input,
        CatalogPreviewSession? stage,
        Map<int, CatalogField>? fields,
      }) => app.inventory.catalogImport.previewCatalog(
        data: CatalogData.products,
        sheet: input ?? sheet,
        header: input?.rows.first ?? header,
        mapping: fields ?? mapping,
        options: const CatalogImportOptions(),
        delimited: true,
        offset: at,
        session: stage,
        stillOpen: () {
          checks++;
          return true;
        },
      );
      final first = await preview(0, stage: session);
      expect(first.total, rows);
      expect(first.rows.first.message, 'm59FileDuplicate');
      final coldChecks = checks;
      checks = 0;
      final last = await preview(rows - 100, stage: session);
      expect(last.rows.last.message, 'm59FileDuplicate');
      expect(last.nextOffset, rows);
      expect(checks, lessThan(coldChecks));
      final previous = await preview(0, stage: session);
      await database.transaction((db) => db.rawQuery('SELECT 1'));
      await expectLater(
        app.inventory.postCatalog(previous),
        throwsA(isA<AppError>()),
      );

      final changed = CatalogSheet('New synthetic source', [
        header,
        CatalogRow(2, const [
          CatalogCell('Different product'),
          CatalogCell('OTHER'),
          CatalogCell('12500'),
        ]),
      ]);
      final one = await preview(0, input: changed, stage: session);
      expect(one.total, 1);
      expect(one.rows.single.disposition, CatalogDisposition.add);
      checks = 0;
      final remapped = await preview(
        0,
        stage: session,
        fields: {0: CatalogField.name, 2: CatalogField.price},
      );
      expect(remapped.rows.first.message, isNot('m59FileDuplicate'));
      expect(checks, greaterThan(20));
    },
    timeout: const Timeout(Duration(minutes: 6)),
  );
}
