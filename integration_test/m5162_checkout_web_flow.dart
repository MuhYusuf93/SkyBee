import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/features/cashier/application/checkout_service.dart';
import 'package:kasir_app/features/cashier/presentation/cart_provider.dart';
import 'package:kasir_app/features/cashier/presentation/checkout_provider.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('SKYBEE_M5162_WEB_FIXTURE')) {
    throw StateError('Isolated Web fixture required');
  }
  const namespace = 'm5162-synthetic-refinement';
  final database = DatabaseCoordinator(
    factory: createDatabaseFactoryFfiWeb(
      options: SqfliteFfiWebOptions(indexedDbName: namespace),
    ),
    databasePath: 'checkout-recovery.db',
  );
  final app = AppServices(database);
  final cart = CartProvider(app.cart);
  CheckoutProvider? form;
  var stage = 'open';
  final stopwatch = Stopwatch()..start();
  final storage = web.window.sessionStorage;
  void report(Map<String, Object?> data) => web.document.documentElement
      ?.setAttribute('data-m5162-result', jsonEncode(data));

  try {
    final original = storage.getItem('$namespace-draft');
    if (original == null) {
      stage = 'recover lost response';
      await app.management.configure('Synthetic Web cart', '0001', '0001');
      await app.management.unlock('0001');
      final item = await app.inventory.create(
        ProductInput(name: 'Synthetic Web item', sellingPrice: Rupiah(125000)),
        initialQuantity: 3,
        unitCost: CostAmount.fromRupiah(Rupiah(50000)),
      );
      await cart.open();
      await cart.add(item);
      final draft = cart.snapshot!;
      var interruptBeforeCommit = true;
      var remainingReadFailures = 0;
      final checkout = CheckoutService(
        database,
        app.checkout.store,
        testStage: (name) async {
          if (interruptBeforeCommit && name == 'audit') {
            throw StateError('Synthetic precommit failure');
          }
          if (name == 'committed') {
            throw const FormatException('Synthetic lost response');
          }
          if (name == 'checkingResult' && remainingReadFailures > 0) {
            remainingReadFailures--;
            throw StateError('Synthetic result read failure');
          }
        },
      );
      form = CheckoutProvider(cart, app.cart, checkout);
      await form.exact();
      if (await form.submit() != null ||
          form.error != 'checkoutNotRecorded' ||
          cart.snapshot!.id != draft.id ||
          form.tender?.amountMinor != 125000) {
        throw StateError('Rollback did not retain the original reviewed cart');
      }
      await database.read((db) async {
        if ((await db.query('sale_transactions')).isNotEmpty ||
            (await db.query('products')).single['stock_quantity'] != 3) {
          throw StateError('Partial result from rolled back sale');
        }
      });
      interruptBeforeCommit = false;
      remainingReadFailures = 2;
      if (await form.submit() != null ||
          await form.submit() != null ||
          !form.outcomeUncertain ||
          form.tender?.amountMinor != 125000) {
        throw StateError('Uncertain result did not retain original intent');
      }
      form.dispose();
      form = CheckoutProvider(cart, app.cart, checkout);
      final result = await form.submit();
      if (result?.paid.amountMinor != 125000 ||
          cart.snapshot?.completedId != result?.id) {
        throw StateError('Committed response was not recovered');
      }
      storage.setItem('$namespace-draft', draft.id.value);
      storage.setItem('$namespace-sale', result!.id.value);
      storage.setItem(
        '$namespace-first-ms',
        '${stopwatch.elapsedMilliseconds}',
      );
      await database.close();
      web.window.location.reload();
      return;
    }

    stage = 'reopen and reconcile';
    await cart.open();
    final result = await app.checkout.checkoutResult(
      EntityId(original),
      database.generation,
    );
    if (result?.id.value != storage.getItem('$namespace-sale') ||
        result!.total.amountMinor != 125000 ||
        cart.snapshot?.completedId != result.id) {
      throw StateError('Reopened workspace did not recover committed result');
    }
    await database.read((db) async {
      await DatabaseValidation.integrity(db);
      final sale = (await db.query('sale_transactions')).single;
      final line = (await db.query('sale_transaction_items')).single;
      if (sale['checkout_key'] != original ||
          line['cost_micros'] != 50000000000 ||
          (await db.query('products')).single['stock_quantity'] != 2) {
        throw StateError('Checkout, inventory and costing facts differ');
      }
    });
    await app.management.unlock('0001');
    if (!(await app.reports.reconcile()).consistent) {
      throw StateError('Financial reconciliation failed after reload');
    }
    report({
      'pass': true,
      'schema': database.schemaVersion,
      'rollback': true,
      'committedResponseRecovered': true,
      'reload': true,
      'repeatedResultReadFailure': true,
      'sales': 1,
      'firstMs': int.parse(storage.getItem('$namespace-first-ms')!),
      'reopenMs': stopwatch.elapsedMilliseconds,
    });
  } catch (error) {
    report({'pass': false, 'stage': stage, 'error': error.toString()});
  } finally {
    form?.dispose();
    cart.dispose();
    await database.close();
  }
}
