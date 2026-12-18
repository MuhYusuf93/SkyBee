import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/payments/domain/payment_rules.dart';
import 'package:kasir_platform/kasir_platform.dart';

typedef PaymentPerfTiming = void Function(Duration waiting, Duration held);

/// One populated database is measured on V69, upgraded in place, and
/// measured with V70 features disabled and then with split/Admin/MDR active.
Future<Map<String, Object?>> m513PaymentPerf(
  Directory parent,
  DatabaseCoordinator Function(String path, int schema, PaymentPerfTiming probe)
  open,
  KasirPlatform platform,
) async {
  const catalogSize = 10002, historySize = 120, samples = 16;
  const barcode = '000513001';
  var waiting = 0, lease = 0;
  final clock = StoreClock(now: () => DateTime.utc(2026, 12, 18, 8));
  final root = await parent.createTemp('m513_payment_perf_');
  final path = '${root.path}/payment_perf.db';
  void timing(Duration wait, Duration held) {
    waiting += wait.inMicroseconds;
    lease += held.inMicroseconds;
  }

  var database = open(path, 69, timing);
  AppServices services() =>
      AppServices(database, clock: clock, backupPlatform: platform);
  var app = services();
  final zero = Rupiah(0), price = Rupiah(10000);
  try {
    await app.management.configure('SYNTHETIC PAYMENTS PERF', '0001', '0001');
    await app.management.unlock('0001');
    final sku = await app.inventory.create(
      ProductInput(
        name: 'Synthetic benchmark service',
        barcode: barcode,
        sellingPrice: price,
      ),
      initialQuantity: 1000,
      unitCost: CostAmount.fromRupiah(Rupiah(8500)),
    );
    await database.transaction((sql) async {
      final row = (await sql.query(
        'products',
        where: 'id=?',
        whereArgs: [sku.value],
      )).single;
      for (var offset = 1; offset < catalogSize; offset += 200) {
        final batch = sql.batch();
        for (var i = offset; i < offset + 200 && i < catalogSize; i++) {
          final name = 'Synthetic benchmark background $i';
          batch.insert('products', {
            ...row,
            'id': const IdGenerator().next().value,
            'sku': 'PAY-$i',
            'name': name,
            'normalized_name': normalizeName(name),
            'barcode': null,
            'stock_quantity': 0,
            'inventory_value_micros': 0,
          });
        }
        await batch.apply(noResult: true);
      }
    });
    var draft = await app.cart.open();
    const tenderRaw = '10000';
    for (var index = 0; index < historySize; index++) {
      draft = await app.cart.add(draft.id, sku);
      await app.checkout.submit(
        draft.id,
        draft.revision,
        CheckoutInput(cash: true, tender: price, tenderRaw: tenderRaw),
      );
      draft = await app.cart.next(draft.id);
    }
    debugPrint('M513_PERF_STAGE catalog and history ready');

    Future<List<int>> measure(Future<void> Function() action) async {
      waiting = lease = 0;
      final watch = Stopwatch()..start();
      await action();
      return [watch.elapsedMicroseconds, waiting, lease];
    }

    Future<Map<String, Object?>> sample(List<PaymentInstrument> methods) async {
      final active = methods.isNotEmpty;
      final scanTimes = <List<int>>[],
          quoteTimes = <List<int>>[],
          submitTimes = <List<int>>[];
      for (var index = 0; index <= samples; index++) {
        scanTimes.add(
          await measure(() async {
            final found = await app.search.scan(barcode);
            draft = await app.cart.add(
              draft.id,
              found.id,
              selectedUnit: found.scannedUnit,
            );
          }),
        );
        quoteTimes.add(
          await measure(() async {
            draft = await app.cart.read(draft.id);
            expect(draft.total.amountMinor, active ? 12000 : 10000);
          }),
        );
        final parts = [
          for (final (i, method) in methods.indexed)
            NonCashTender(
              NonCashMethod.forKind(method.kind),
              Rupiah(i == 0 ? 5000 : 3000),
              instrumentId: method.id,
              instrumentRevision: method.revision,
            ).confirm(draft.id, draft.revision, 12000, 12000, 0),
        ];
        final input = CheckoutInput(
          cash: true,
          tender: active ? Rupiah(4000) : price,
          tenderRaw: active ? '4000' : tenderRaw,
          adminReview: draft.adminCharge?.review,
          nonCash: parts.firstOrNull,
          additionalPayments: parts.skip(1).toList(),
        );
        submitTimes.add(
          await measure(() async {
            final receipt = await app.checkout.submit(
              draft.id,
              draft.revision,
              input,
            );
            expect(receipt.outstanding, 0);
            expect(receipt.total.amountMinor, active ? 12000 : 10000);
            expect(receipt.cashTender?.change.amountMinor, zero.amountMinor);
          }),
        );
        draft = await app.cart.next(draft.id);
      }
      List<List<int>> stats(List<List<int>> values) {
        int at(int column, int index) =>
            (values.skip(1).map((row) => row[column]).toList()..sort())[index];
        return [
          values.first,
          [for (var column = 0; column < 3; column++) at(column, 7)],
          [for (var column = 0; column < 3; column++) at(column, 15)],
        ];
      }

      return {
        'scan': stats(scanTimes),
        'quote': stats(quoteTimes),
        'submit': stats(submitTimes),
      };
    }

    final baseline = await sample(const []);
    debugPrint('M513_PERF_STAGE V69 baseline complete');
    await database.close();
    database = open(path, 70, timing);
    app = services();
    draft = await app.cart.open();
    final off = await sample(const []);
    debugPrint('M513_PERF_STAGE V70 disabled complete');
    await app.management.unlock('0001');
    final settings = await app.paymentSettings.readMethods();
    final transfer = settings.methods.singleWhere(
      (item) => item.id == 'transfer',
    );
    await app.paymentSettings.saveMethod(
      PaymentInstrument(
        id: transfer.id,
        kind: transfer.kind,
        name: transfer.name,
        revision: transfer.revision,
        rule: ProcessingRule([const ProcessingBand(rate: 2500, fixed: 10)]),
      ),
      generation: database.generation,
    );
    await app.paymentSettings.saveAdmin(
      AdminRule(
        revision: 0,
        enabled: true,
        label: 'Synthetic service charge',
        currency: CurrencyPolicy.forCode('IDR'),
        fixed: 2000,
      ),
      generation: database.generation,
    );
    final on = await sample(await app.checkout.paymentMethods());
    return {
      'catalog': catalogSize,
      'history': historySize,
      'samples': samples,
      'order': ['total', 'wait', 'lease'],
      'baseline69': baseline,
      'off70': off,
      'splitAdmin70': on,
    };
  } finally {
    await database.close();
    await root.delete(recursive: true);
  }
}
