import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/loyalty/application/loyalty_tiers.dart';
import 'package:kasir_app/features/loyalty/domain/loyalty_models.dart';
import 'package:kasir_app/features/reports/application/report_file_writer.dart';
import 'package:kasir_app/features/cashier/application/cashier_store.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:xml/xml.dart';

String _id(int value) =>
    '51630000-0000-4000-8000-${value.toString().padLeft(12, '0')}';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  const enabled = bool.fromEnvironment('KASIR_M5163_BENCHMARK');

  m5163LargeDataSuite(
    () async => DatabaseCoordinator(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    ),
    skip: !enabled,
  );
}

void m5163LargeDataSuite(
  Future<DatabaseCoordinator> Function() database, {
  int spreadsheetRows = 10000,
  int spreadsheetSamples = 5,
  bool skip = false,
}) {
  test(
    'large spreadsheet payload is complete and typed',
    () async {
      final rows = spreadsheetRows, measured = spreadsheetSamples;
      final payloadTimes = <int>[], completeTimes = <int>[];
      final root = await Directory.systemTemp.createTemp('skybee_m5163_xlsx_');
      addTearDown(() => root.delete(recursive: true));
      String? checksum;
      final beforeRss = ProcessInfo.currentRss;
      const fields = [
        'section',
        'event_id',
        'name',
        'barcode',
        'amount_minor',
        'amount_decimal',
        'quantity',
        'cost_status',
      ];
      final table = [
        for (final field in fields) (key: field, label: field, width: null),
      ];
      for (var sample = -2; sample < measured; sample++) {
        final dir = await root.createTemp('run_');
        final writer = ReportFileWriter(dir, true);
        final watch = Stopwatch()..start();
        await writer.start('Synthetic sales', table: table);
        for (var i = 0; i < rows; i++) {
          writer.add({
            'section': 'sales',
            'event_id': _id(i),
            'name': 'Synthetic item &$i',
            'barcode': '000${i.toString().padLeft(6, '0')}',
            'amount_minor': 8999999999999991,
            'amount_decimal': '89999999999999.91',
            'quantity': 7,
            'cost_status': i.isEven ? 'known' : 'unknown',
          });
          if (i % 100 == 99) await writer.flush();
        }
        final payload = watch.elapsedMicroseconds;
        final artifact = await writer.finish();
        if (sample >= 0) {
          payloadTimes.add(payload);
          completeTimes.add(watch.elapsedMicroseconds);
        }
        final archive = ZipDecoder().decodeBytes(await artifact.readAsBytes());
        final xml = archive.findFile('xl/worksheets/sheet1.xml')!.content;
        final digest = sha256.convert(xml).toString();
        if (checksum == null) {
          checksum = digest;
          final data = XmlDocument.parse(utf8.decode(xml));
          final entries = data.findAllElements('row');
          expect(entries.length, rows + 1);
          expect(
            entries.last.innerText,
            contains('Synthetic item &${rows - 1}'),
          );
          expect(entries.last.innerText, contains('8999999999999991'));
          expect(entries.first.innerText, contains('amount_minor'));
        }
        expect(digest, checksum);
        await dir.delete(recursive: true);
      }
      debugPrint(
        'M5163_XLSX ${jsonEncode({'rows': rows, 'warmups': 2, 'payloadUs': payloadTimes, 'totalUs': completeTimes, 'xmlSha256': checksum, 'rssBefore': beforeRss, 'maxRssProcess': ProcessInfo.maxRss})}',
      );
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 5)),
  );

  test(
    'long-history loyalty sums settled positive sales independently',
    () async {
      const sales = 1200, measured = 20;
      final db = await database();
      addTearDown(db.close);
      final app = AppServices(db);
      await app.management.configure('Synthetic tier workload', '0001', '0001');
      await app.management.unlock('0001');
      final product = await app.inventory.create(
        ProductInput(
          name: 'Synthetic loyalty product',
          sellingPrice: Money(12000, 'IDR', 0),
        ),
      );
      final start = DateTime.utc(2025, 1, 1, 3);
      final customer = _id(1);
      final eligibleDays = <int>{};
      var eligible = 0;
      await db.transaction((sql) async {
        await sql.insert('customers', {
          'id': customer,
          'name': 'Synthetic shopper',
          'normalized_name': 'synthetic shopper',
          'created_at': start.millisecondsSinceEpoch,
        });
        final batch = sql.batch();
        for (var i = 0; i < sales; i++) {
          final id = _id(10000 + i), draft = _id(20000 + i);
          final day = i ~/ 8;
          final at = start.add(Duration(days: day)).millisecondsSinceEpoch;
          batch.insert('cart_drafts', {
            'id': draft,
            'created_at': at,
            'updated_at': at,
            'customer_id': customer,
            'payment_mode': 'debt',
          });
          batch.insert('sale_transactions', {
            'id': id,
            'checkout_key': draft,
            'draft_id': draft,
            'created_at': at,
            'customer_id': customer,
            'total_rupiah': 12000,
            'cost_micros': 0,
          });
          batch.insert('sale_transaction_items', {
            'id': _id(30000 + i),
            'sale_transaction_id': id,
            'product_id': product.value,
            'product_name_snapshot': 'Synthetic loyalty product',
            'sku_snapshot': 'SYNTHETIC',
            'quantity': 1,
            'unit_price_rupiah': 12000,
            'total_rupiah': 12000,
            'cost_micros': 0,
          });
          if (i % 37 == 0) continue;
          eligible++;
          eligibleDays.add(day);
          final payment = _id(40000 + i);
          batch.insert('payments', {
            'id': payment,
            'operation_key': 'synthetic-history-$i',
            'kind': 'receipt',
            'customer_id': customer,
            'amount_rupiah': 12000,
            'created_at': at,
          });
          batch.insert('payment_allocations', {
            'id': _id(50000 + i),
            'payment_id': payment,
            'sale_transaction_id': id,
            'amount_rupiah': 12000,
          });
        }
        await batch.apply(noResult: true);
      });

      final at = start.add(const Duration(days: 200)).millisecondsSinceEpoch;
      final samples = <int>[];
      final plan = await db.read((sql) async {
        expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
        return (await sql.rawQuery(
          '''
        EXPLAIN QUERY PLAN SELECT s.id, s.created_at FROM (${CashierStore.debtSqlFor(69)}) s
        WHERE s.customer_id=? AND s.created_at BETWEEN 0 AND ? AND s.outstanding=0
        ORDER BY s.created_at,s.id LIMIT 200''',
          [customer, at],
        )).map((row) => row['detail']).toList();
      });
      for (var sample = -2; sample < measured; sample++) {
        final watch = Stopwatch()..start();
        final activity = await db.read(
          (sql) => LoyaltyTiers.activity(
            sql,
            const TierRules(enabled: true, history: true),
            customer,
            at,
            'Asia/Jakarta',
          ),
        );
        if (sample >= 0) samples.add(watch.elapsedMicroseconds);
        expect(activity, (
          spent: eligible * 12000,
          sales: eligible,
          days: eligibleDays.length,
        ));
      }
      debugPrint(
        'M5163_LOYALTY ${jsonEncode({'history': sales, 'eligible': eligible, 'distinctDays': eligibleDays.length, 'warmups': 2, 'samplesUs': samples, 'queryPlan': plan})}',
      );
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
