import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_export.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_mapping.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/settings/domain/store_feature_policy.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Optional parser-only measurements. DB preview/commit use a separate SQL
/// fixture and are not represented by these timings.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const enabled = bool.fromEnvironment('KASIR_M59_BENCHMARK');
  for (final count in [1000, 10000, 50000]) {
    test('M59 decode $count synthetic CSV rows', () {
      final csv = StringBuffer('Name,SKU,Selling price,Notes\n');
      for (var i = 0; i < count; i++) {
        csv.writeln('Synthetic item $i,SKU$i,12500,"Offline fixture"');
      }
      final bytes = Uint8List.fromList(utf8.encode(csv.toString()));
      final before = ProcessInfo.currentRss;
      final watch = Stopwatch()..start();
      final sheet = CatalogMapping.decode(bytes).sheets.single;
      watch.stop();
      expect(sheet.rows.length, count + 1);
      expect(sheet.rows.last.at(1)?.value, 'SKU${count - 1}');
      // The maximum is process-wide, including the test runner and earlier work.
      // ignore: avoid_print
      print(
        jsonEncode({
          'rows': count,
          'platform': Platform.operatingSystem,
          'format': 'csv',
          'bytes': bytes.length,
          'milliseconds': watch.elapsedMicroseconds / 1000,
          'rssBefore': before,
          'rssAfter': ProcessInfo.currentRss,
          'maxRssProcess': ProcessInfo.maxRss,
        }),
      );
    }, skip: !enabled);
  }
  test(
    'M59 write and read both downloadable template formats in ID and EN',
    () async {
      final directory = await Directory(
        'build/m59/templates',
      ).create(recursive: true);
      for (final language in ['id', 'en']) {
        for (final format in CatalogFileFormat.values) {
          final bytes = CatalogFileEncoder.encode([
            (
              name: language == 'id' ? 'Barang' : 'Products',
              rows: [
                [
                  CatalogMapping.marker,
                  ...CatalogData.products.fields.map(
                    (field) => field.label(language),
                  ),
                ],
              ],
            ),
          ], format);
          final workbook = CatalogMapping.decode(bytes);
          expect(
            CatalogMapping.official(
              CatalogData.products,
              workbook.sheets.single.rows.single,
            ),
            isTrue,
          );
          await File(
            '${directory.path}/SkyBee-Template-Katalog-${language.toUpperCase()}.${format.name}',
          ).writeAsBytes(bytes, flush: true);
        }
      }
    },
    skip: !enabled,
  );
  test(
    'M59 measure preview, posting and lease for a confirmed page',
    () async {
      sqfliteFfiInit();
      final directory = await Directory.systemTemp.createTemp(
        'skybee_m59_lease_',
      );
      final holds = <Duration>[];
      final database = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${directory.path}/catalog.db',
        onLeaseTiming: (_, held) => holds.add(held),
      );
      final app = AppServices(database);
      try {
        await app.management.configure('SYNTHETIC BENCHMARK', '0001', '0001');
        await app.management.unlock('0001');
        await app.settings.saveFeaturePolicy(
          const StoreFeaturePolicy(
            enforced: true,
            stockMode: StockMode.off,
            cost: false,
          ),
        );
        for (final sourceRows in [1000, 10000, 50000]) {
          final spool = StringBuffer('Name,SKU,Selling price\n');
          for (var i = 0; i < sourceRows; i++) {
            spool.writeln(
              'Synthetic item $sourceRows/$i,M59-$sourceRows-$i,1000',
            );
          }
          final sheet = CatalogMapping.decode(
            Uint8List.fromList(utf8.encode(spool.toString())),
          ).sheets.single;
          final header = sheet.rows.first;
          holds.clear();
          final watch = Stopwatch()..start();
          final plan = await app.inventory.previewCatalog(
            data: CatalogData.products,
            sheet: sheet,
            header: header,
            delimited: true,
            mapping: CatalogMapping.suggest(
              CatalogData.products,
              header,
              sheet.rows.skip(1),
            ),
            options: const CatalogImportOptions(),
          );
          final preview = watch.elapsedMicroseconds / 1000;
          final previewLease =
              holds
                  .map((time) => time.inMicroseconds)
                  .reduce((a, b) => a > b ? a : b) /
              1000;
          holds.clear();
          watch.reset();
          final posted = await app.inventory.postCatalog(plan);
          watch.stop();
          final commitLease =
              holds
                  .map((time) => time.inMicroseconds)
                  .reduce((a, b) => a > b ? a : b) /
              1000;
          expect(plan.total, sourceRows);
          expect(posted, 100);
          // ignore: avoid_print
          print(
            jsonEncode({
              'sourceRows': sourceRows,
              'postedRows': posted,
              'previewMs': preview,
              'maxPreviewLeaseMs': previewLease,
              'commitMs': watch.elapsedMicroseconds / 1000,
              'commitLeaseMs': commitLease,
              'maxRssProcess': ProcessInfo.maxRss,
            }),
          );
        }
      } finally {
        await database.close();
        await directory.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
    skip: !enabled,
  );
}
