import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/payments/domain/payment_rules.dart';
import 'package:kasir_app/web/workspace_backup.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

const _selection = 'm513-payments-web-fixture';
const _phrase = 'synthetic payments restore phrase';
const _shop = 'SYNTHETIC PAYMENTS WEB';

/// Exercise browser SQLite and encrypted workspace restore at a fixture origin.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_M513_WEB_FIXTURE')) {
    throw StateError('Isolated Web fixture required');
  }
  final factory = createDatabaseFactoryFfiWeb(
    options: SqfliteFfiWebOptions(indexedDbName: _selection),
  );
  final db = DatabaseCoordinator(
    factory: factory,
    databasePath: WorkspaceBackup.activeDatabase(_selection),
  );
  final app = AppServices(db);
  runApp(const MaterialApp(home: Scaffold(body: Text('M5.13 Web fixture'))));
  try {
    await WorkspaceBackup.verifyActiveDatabase(factory, _selection);
    if (WorkspaceBackup.hasSelection(_selection)) {
      await app.management.unlock('0001');
      final facts = await db.read((sql) async {
        await DatabaseValidation.integrity(sql);
        final event = (await sql.query('payment_events')).single;
        final sale = (await sql.query('sale_transactions')).single;
        return (
          fee: event['fee_minor'] as int,
          id: EntityId(sale['id'] as String),
        );
      });
      final receipt = await app.checkout.receipt(facts.id);
      _check(facts.fee == 1806, 'fee');
      _check(
        receipt.total.amountMinor == 602000 && receipt.adminAmount == 2000,
        'customer total',
      );
      _check(
        receipt.paymentNames.single.name == 'Fixture Browser QRIS',
        'original label',
      );
      _check(
        (await app.paymentSettings.readAdmin()).rule?.enabled == false,
        'disabled administration configuration survived',
      );
      final method = (await app.paymentSettings.readMethods()).methods
          .singleWhere((method) => method.id == receipt.paymentNames.single.id);
      _check(
        !method.active && method.name == 'Archived Browser QRIS',
        'archived method survived',
      );
      _publish({
        'restored': true,
        'schema': db.schemaVersion,
        'fee': facts.fee,
        'payable': receipt.total.amountMinor,
        'administration': receipt.adminAmount,
        'archivedMethod': true,
      });
      return;
    }
    await app.management.configure(_shop, '0001', '0001');
    await app.management.unlock('0001');
    final item = await app.inventory.create(
      ProductInput(name: 'Synthetic web service', sellingPrice: Rupiah(600000)),
      initialQuantity: 10,
      unitCost: CostAmount.fromRupiah(Rupiah(480000)),
    );
    final flags = await app.paymentSettings.readMethods();
    await app.paymentSettings.saveCapabilities(
      custom: true,
      fees: true,
      revision: flags.revision,
    );
    await app.paymentSettings.saveMethod(
      PaymentInstrument(
        id: '',
        kind: PaymentKind.qris,
        name: 'Fixture Browser QRIS',
        rule: ProcessingRule.qrisTemplate(micro: true),
      ),
      generation: db.generation,
    );
    await app.paymentSettings.saveAdmin(
      AdminRule(
        revision: 0,
        enabled: true,
        label: 'Synthetic service charge',
        currency: CurrencyPolicy.forCode('IDR'),
        fixed: 2000,
      ),
      generation: db.generation,
    );
    final method = (await app.checkout.paymentMethods()).singleWhere(
      (method) => method.name == 'Fixture Browser QRIS',
    );
    var cart = await app.cart.open();
    cart = await app.cart.add(cart.id, item);
    final amount = cart.total;
    final tender =
        NonCashTender(
          NonCashMethod.qris,
          amount,
          instrumentId: method.id,
          instrumentRevision: method.revision,
        ).confirm(
          cart.id,
          cart.revision,
          amount.amountMinor,
          amount.amountMinor,
          0,
        );
    await app.checkout.submit(
      cart.id,
      cart.revision,
      CheckoutInput(
        cash: true,
        tender: Rupiah(0),
        tenderRaw: '0',
        nonCash: tender,
        adminReview: cart.adminCharge!.review,
      ),
    );
    await app.paymentSettings.saveMethod(
      PaymentInstrument(
        id: method.id,
        kind: method.kind,
        name: 'Archived Browser QRIS',
        revision: method.revision,
        active: false,
        rule: ProcessingRule([const ProcessingBand(rate: 7000)]),
      ),
      generation: db.generation,
    );
    await app.paymentSettings.saveAdmin(
      AdminRule(
        revision: 1,
        enabled: false,
        label: 'Synthetic service charge',
        currency: CurrencyPolicy.forCode('IDR'),
        fixed: 2000,
      ),
      generation: db.generation,
    );
    final backup = WorkspaceBackup(
      factory,
      app.management,
      selectionKey: _selection,
    );
    final archive = await backup.create(_phrase);
    await app.management.reauthenticate('0001', 'restore');
    await backup.restore(
      archive.bytes,
      _phrase,
      confirm: (store) async => store == _shop,
    );
  } catch (error, stack) {
    _publish({'restored': false, 'failure': error.toString()});
    debugPrint('M513_WEB_FAILED $error\n$stack');
    rethrow;
  } finally {
    await db.close();
  }
}

void _publish(Map<String, Object?> facts) {
  final result = jsonEncode(facts);
  web.document.documentElement?.setAttribute('data-m513-result', result);
  debugPrint('M513_WEB_RESULT $result');
}

void _check(bool valid, String field) {
  if (!valid) throw StateError('Invalid fixture $field');
}
