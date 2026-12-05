import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/repositories/sqlite_reports_repository.dart';
import 'package:kasir_app/features/lan/application/lan_transport.dart';
import 'package:kasir_app/features/lan/application/lan_warehouse.dart';
import 'package:path/path.dart' as paths;
import 'package:sqflite/sqflite.dart';

/// Audits an existing synthetic manual campaign through the native SQLCipher
/// adapter. It refuses a missing file so a wrong target cannot seed a blank DB.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const name = DatabaseCoordinator.androidDatabaseName;
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !RegExp(r'^m5_acceptance_[0-9]{10,20}\.db$').hasMatch(name)) {
    throw StateError('Named isolated manual fixture required');
  }
  test(
    'physical LAN campaign reconciles SQLCipher facts and operation results',
    () async {
      final file = File(paths.join(await getDatabasesPath(), name));
      expect(
        await file.exists(),
        isTrue,
        reason: 'Existing campaign DB required',
      );
      final coordinator = await DatabaseCoordinator.android();
      try {
        final summary = await coordinator.read((db) async {
          await DatabaseValidation.integrity(db);
          expect(
            (await SqliteReportsRepository.reconcileDatabase(db)).consistent,
            isTrue,
          );
          final products = await db.query('products', limit: 2);
          expect(products, hasLength(1));
          final product = products.single;
          expect(product['name'], 'M55 Synthetic Rice');
          final stock = product['stock_quantity'] as int;
          expect(
            stock,
            const int.fromEnvironment(
              'KASIR_M55_EXPECTED_STOCK',
              defaultValue: 8,
            ),
          );
          expect(product['inventory_value_micros'], stock * 1000000000);

          final operations = await db.query(
            'lan_receipt_operations',
            limit: 101,
          );
          expect(operations.length, lessThanOrEqualTo(100));
          final posted = operations
              .where((row) => row['receipt_id'] != null)
              .toList();
          final rejected = operations
              .where((row) => row['rejection'] != null)
              .toList();
          expect(
            rejected.length,
            const int.fromEnvironment('KASIR_M55_EXPECTED_REJECTIONS'),
          );
          expect(
            rejected.every(
              (row) => row['rejection'] == 'productChangedReloadFirst',
            ),
            isTrue,
          );
          expect(
            posted.length,
            const int.fromEnvironment(
              'KASIR_M55_EXPECTED_RECEIPTS',
              defaultValue: 2,
            ),
          );
          expect(
            posted.map((row) => row['receipt_id']).toSet(),
            hasLength(posted.length),
          );
          expect(
            operations.where(
              (row) => row['receipt_id'] == null && row['rejection'] == null,
            ),
            isEmpty,
          );
          final postedIds = posted.map((row) => row['receipt_id']).toSet();
          final drafts = await db.query('receipt_drafts', limit: 101);
          expect(drafts, hasLength(posted.length));
          expect(
            drafts.every(
              (row) =>
                  row['status'] == 'posted' &&
                  postedIds.contains(row['receipt_id']),
            ),
            isTrue,
          );
          final sales = (await db.rawQuery(
            'SELECT COUNT(*) AS n FROM sale_transactions',
          )).single['n'];
          final payments = (await db.rawQuery(
            'SELECT COUNT(*) AS n FROM payments',
          )).single['n'];
          expect(sales, const int.fromEnvironment('KASIR_M55_EXPECTED_SALES'));
          expect(payments, sales);
          final items = await db.query('sale_transaction_items', limit: 101);
          expect(items.length, sales);
          for (final item in items) {
            expect(item['quantity'], 1);
            expect(item['unit_price_rupiah'], 20000);
            expect(item['total_rupiah'], 20000);
            expect(item['cost_micros'], 1000000000);
          }
          final allocations = await db.query('payment_allocations', limit: 101);
          expect(allocations.length, sales);
          for (final allocation in allocations) {
            expect(allocation['amount_rupiah'], 20000);
          }
          final balance = (await db.rawQuery(
            'SELECT SUM(quantity_delta) AS quantity, SUM(value_delta_micros) AS value FROM stock_history WHERE product_id=?',
            [product['id']],
          )).single;
          expect(balance['quantity'], stock);
          expect(balance['value'], product['inventory_value_micros']);
          for (final operation in posted) {
            final audit = await db.query(
              'audit_log',
              columns: ['action', 'actor_role'],
              where: 'entity_id=?',
              whereArgs: [operation['receipt_id']],
              limit: 10,
            );
            expect(
              audit.map((row) => row['action']),
              containsAll(['stock_received', 'receipt_document_posted']),
            );
            expect(audit.map((row) => row['actor_role']).toSet(), {
              'warehouse',
            });
          }
          return <String, Object?>{
            'stock': stock,
            'valueMicros': product['inventory_value_micros'],
            'lanReceipts': posted.length,
            'rejections': operations.length - posted.length,
            'sales': sales,
            'payments': payments,
            'integrity': 'ok',
            'ledger': 'balanced',
          };
        });
        if (const bool.fromEnvironment('KASIR_M55_AUDIT_WAREHOUSE')) {
          final warehouse = LanWarehouse(lanStorage());
          await warehouse.load();
          expect(warehouse.paired, isTrue);
          expect(warehouse.operation, isNull);
          expect(warehouse.lines, isEmpty);
          expect(warehouse.receipt, isNotNull);
        }
        debugPrint('M55 synthetic campaign audit ${jsonEncode(summary)}');
      } finally {
        await coordinator.close();
      }
    },
  );
}
