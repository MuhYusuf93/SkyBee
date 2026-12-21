import 'dart:io';
import 'package:kasir_app/features/tax/application/tax_store.dart';
import 'package:kasir_app/features/cashier/application/deep_cashier_search.dart';
import 'package:kasir_app/features/catalog/domain/deep_search.dart';
import 'package:kasir_app/features/cashier/domain/product_search_page.dart';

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
/// The tax run uses V71 and V72 and can report each completed mode.
Future<Map<String, Object?>> m513PaymentPerf(
  Directory parent,
  DatabaseCoordinator Function(String path, int schema, PaymentPerfTiming probe)
  open,
  KasirPlatform platform, {
  bool taxBenchmark = false,
  bool taxSearchBenchmark = true,
  Future<void> Function(AppServices)? activateFinance,
  int financeBenchmarkSchema = 73,
  void Function(String mode, Map<String, Object?> timings)? onTaxSample,
}) async {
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

  final baselineSchema = activateFinance != null
      ? financeBenchmarkSchema - 1
      : taxBenchmark
      ? 71
      : 69;
  final candidateSchema = activateFinance != null
      ? financeBenchmarkSchema
      : taxBenchmark
      ? 72
      : 70;
  var database = open(path, baselineSchema, timing);
  AppServices services() =>
      AppServices(database, clock: clock, backupPlatform: platform);
  var app = services();
  final zero = Rupiah(0), price = Rupiah(10000);
  try {
    await app.management.configure('SYNTHETIC PAYMENTS PERF', '0001', '0001');
    await app.management.unlock('0001');
    final sku = await app.inventory.create(
      ProductInput(
        name: taxBenchmark
            ? 'Taxwitness service'
            : 'Synthetic benchmark service',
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
      final quick = <List<int>>[], deep = <List<int>>[];
      final scanTimes = <List<int>>[],
          quoteTimes = <List<int>>[],
          submitTimes = <List<int>>[];
      for (var index = 0; index <= samples; index++) {
        if (taxBenchmark && taxSearchBenchmark) {
          quick.add(
            await measure(() async {
              final result = await app.search.page(
                'taxwitness service',
                order: ProductSearchOrder.adaptive,
              );
              expect(result.items.any((p) => p.id == sku), isTrue);
            }),
          );
          deep.add(
            await measure(() async {
              final result = await app.search.deepPage(
                DeepSearchRequest(query: 'taxwitness service'),
              );
              expect(result.items.any((p) => p.id == sku), isTrue);
            }),
          );
        }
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
          taxReview: draft.tax?.review,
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
        if (taxBenchmark && taxSearchBenchmark) ...{
          'quick': stats(quick),
          'deep': stats(deep),
        },
        'scan': stats(scanTimes),
        'quote': stats(quoteTimes),
        'submit': stats(submitTimes),
      };
    }

    final baseline = await sample(const []);
    if (taxBenchmark) {
      onTaxSample?.call(
        activateFinance == null ? 'baseline71' : 'off$baselineSchema',
        baseline,
      );
    }
    debugPrint('M513_PERF_STAGE V$baselineSchema baseline complete');
    await database.close();
    database = open(path, candidateSchema, timing);
    app = services();
    draft = await app.cart.open();
    final off = await sample(const []);
    if (taxBenchmark) {
      onTaxSample?.call(
        activateFinance == null ? 'off72' : 'off$candidateSchema',
        off,
      );
    }
    debugPrint('M513_PERF_STAGE V$candidateSchema disabled complete');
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
    if (taxBenchmark) {
      final taxes = TaxSettings(app.paymentSettings);
      final draft = await taxes.load();
      draft
        ..enabled = true
        ..pkp = PkpStatus.pkp
        ..fallback = 'ppn'
        ..admin = 'outside';
      draft.rules.add(
        const TaxRule(
          'ppn',
          'PPN',
          TaxKind.ppn,
          1200,
          from: 1738368000000,
          numerator: 11,
          denominator: 12,
        ),
      );
      final review = await taxes.preview(draft, {});
      await taxes.confirm(draft, {}, review.proof);
    }
    final on = await sample(await app.checkout.paymentMethods());
    if (taxBenchmark) {
      onTaxSample?.call(
        activateFinance == null
            ? 'splitTax72'
            : 'splitTax${candidateSchema}Unconfigured',
        on,
      );
    }
    if (activateFinance != null) {
      await activateFinance(app);
      final active = await sample(await app.checkout.paymentMethods());
      onTaxSample?.call('splitTax${candidateSchema}Configured', active);
      final tax = TaxSettings(app.paymentSettings);
      final config = await tax.load()
        ..enabled = false;
      await tax.confirm(config, {}, (await tax.preview(config, {})).proof);
      onTaxSample?.call(
        'splitTaxOff${candidateSchema}Configured',
        await sample(await app.checkout.paymentMethods()),
      );
    }
    return {
      'catalog': catalogSize,
      'history': historySize,
      'samples': samples,
      'order': ['total', 'wait', 'lease'],
      if (taxBenchmark) ...{
        'baseline71': baseline,
        'off72': off,
        'splitTax72': on,
      } else ...{
        'baseline69': baseline,
        'off70': off,
        'splitAdmin70': on,
      },
    };
  } finally {
    await database.close();
    await root.delete(recursive: true);
  }
}
