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
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/cashier/application/checkout_service.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/presentation/cart_provider.dart';
import 'package:kasir_app/features/cashier/presentation/checkout_provider.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:sqflite/sqflite.dart';

import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated checkout recovery fixture required');
  }

  test(
    'Android process death before and after checkout commit',
    () async {
      final directory = await getDatabasesPath();
      final path = '$directory/m5_regression_5162_76.db';
      final run = File('$directory/m5162-recovery-76.json');
      final factory = EncryptedFixtureFactory();
      final database = DatabaseCoordinator(
        factory: factory,
        databasePath: path,
      );
      final app = AppServices(database);
      final elapsed = Stopwatch()..start();
      var finished = false;
      final cash = CheckoutInput(
        cash: true,
        tender: Rupiah(125000),
        tenderRaw: '125000',
      );

      Future<void> awaitRestart(
        Map<String, Object?> facts,
        String marker,
      ) async {
        await run.writeAsString(jsonEncode(facts), flush: true);
        debugPrint(marker);
        // ADB stops only the isolated fixture process at this marker.
        await Completer<void>().future;
      }

      try {
        if (!await run.exists()) {
          await app.management.configure(
            'Synthetic process recovery',
            '0001',
            '0001',
          );
          await app.management.unlock('0001');
          final product = await app.inventory.create(
            ProductInput(name: 'Synthetic item', sellingPrice: Rupiah(125000)),
            initialQuantity: 3,
            unitCost: CostAmount.fromRupiah(Rupiah(50000)),
          );
          final draft = await app.cart.add((await app.cart.open()).id, product);
          await app.cart.saveInput(draft.id, draft.revision, cash);
          final checkout = CheckoutService(
            database,
            app.checkout.store,
            testStage: (stage) async {
              if (stage == 'audit') {
                await awaitRestart({
                  'phase': 'rollback',
                  'draft': draft.id.value,
                  'revision': draft.revision,
                }, 'M5162_INTERRUPT_BEFORE_COMMIT');
              }
            },
          );
          await checkout.submit(draft.id, draft.revision, cash);
          fail('Precommit process interruption was not reached');
        }

        final facts =
            jsonDecode(await run.readAsString()) as Map<String, dynamic>;
        final draftId = EntityId(facts['draft'] as String);
        final revision = facts['revision'] as int;
        if (facts['phase'] == 'rollback') {
          expect(
            await app.checkout.checkoutResult(draftId, database.generation),
            isNull,
          );
          final draft = await app.cart.open();
          expect(draft.id, draftId);
          expect(draft.revision, revision);
          expect(draft.total.amountMinor, 125000);
          expect(draft.input.tenderRaw, '125000');
          await database.read((db) async {
            expect(await db.query('sale_transactions'), isEmpty);
            expect(await db.query('sale_transaction_items'), isEmpty);
            expect(
              await db.query('stock_history', where: "kind='sale'"),
              isEmpty,
            );
            expect((await db.query('products')).single['stock_quantity'], 3);
          });
          var failedReads = 0;
          final checkout = CheckoutService(
            database,
            app.checkout.store,
            testStage: (stage) async {
              if (stage == 'committed') {
                throw const AppError('m3OperationFailed');
              }
              if (stage == 'checkingResult' && failedReads++ < 2) {
                throw StateError('Synthetic original-result failure');
              }
            },
          );
          final cart = CartProvider(app.cart);
          expect(await cart.open(), isTrue);
          final form = CheckoutProvider(cart, app.cart, checkout);
          final originalInput = form.input;
          expect(await form.submit(), isNull);
          expect(await form.submit(), isNull);
          expect(form.outcomeUncertain, isTrue);
          expect(form.tender?.amountMinor, 125000);
          final result = await app.checkout.checkoutResult(
            draftId,
            database.generation,
          );
          expect(result, isNotNull);
          // Record only synthetic IDs and the input mode needed for replay.
          expect(originalInput.tenderRaw, '125000');
          form.dispose();
          cart.dispose();
          await awaitRestart({
            ...facts,
            'phase': 'committed',
            'sale': result!.id.value,
            'repairMs': elapsed.elapsedMilliseconds,
          }, 'M5162_INTERRUPT_AFTER_COMMIT');
        }

        expect(facts['phase'], 'committed');
        final result = await app.checkout.checkoutResult(
          draftId,
          database.generation,
        );
        expect(result!.id.value, facts['sale']);
        expect(result.total.amountMinor, 125000);
        expect(result.paid.amountMinor, 125000);
        expect((await app.cart.open()).completedId, result.id);
        final recoveredCart = CartProvider(app.cart);
        expect(await recoveredCart.open(), isTrue);
        final recoveredForm = CheckoutProvider(
          recoveredCart,
          app.cart,
          app.checkout,
        );
        expect((await recoveredForm.submit())?.id, result.id);
        recoveredForm.dispose();
        recoveredCart.dispose();
        await database.read((db) async {
          expect(await db.getVersion(), Schema.version);
          final sale = (await db.query('sale_transactions')).single;
          expect(sale['id'], result.id.value);
          expect(sale['checkout_key'], draftId.value);
          final item = (await db.query('sale_transaction_items')).single;
          expect(item['cost_micros'], 50000000000);
          expect((await db.query('products')).single['stock_quantity'], 2);
          expect(
            await db.query('stock_history', where: "kind='sale'"),
            hasLength(1),
          );
          await DatabaseValidation.integrity(db);
        });
        await app.management.unlock('0001');
        expect((await app.reports.reconcile()).consistent, true);
        finished = true;
        debugPrint(
          'M5162_RECOVERY_RESULT ${jsonEncode({'schema': Schema.version, 'beforeCommitRolledBack': true, 'afterCommitRecovered': true, 'sameDraftAndSaleOnRetry': true, 'repeatedReadFailure': true, 'recordedCashMinor': result.cashTender?.received.amountMinor, 'sales': 1, 'repairMs': facts['repairMs'], 'recoverMs': elapsed.elapsedMilliseconds})}',
        );
      } finally {
        await database.close();
        if (finished) {
          await factory.deleteDatabase(path);
          await run.delete();
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
