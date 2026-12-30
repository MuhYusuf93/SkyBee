import 'dart:convert';

import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/cashier/presentation/cart_provider.dart';
import 'package:kasir_app/features/cashier/presentation/checkout_provider.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/payroll/application/payroll_export.dart';
import 'package:kasir_app/features/payroll/application/payroll_service.dart';
import 'package:kasir_app/features/payroll/domain/payroll.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';

void requirePayrollFixture(bool value, String stage) {
  if (!value) throw StateError('Synthetic payroll fixture failed: $stage');
}

Future<void> correctFixtureAdvance(AppServices app, String slipId) async {
  final current = await app.payroll.detail(slipId);
  await app.management.reauthenticate('0001', 'payroll');
  final proof = app.management.claimFresh('payroll');
  try {
    final revised = await app.payroll.correctAllocation(
      slipId,
      current.revision,
      const IdGenerator().next().value,
      advanceId: current.input.advances.single.id,
      amount: 100000,
      reason: 'Synthetic installment correction',
      proof: proof,
    );
    requirePayrollFixture(
      revised.totals.gross == current.totals.gross &&
          revised.totals.net == current.totals.net + 150000 &&
          revised.paid == current.paid,
      'allocation correction oracle',
    );
  } finally {
    app.management.releaseClaim(proof);
  }
}

/// Changes the synthetic snapshot and totals together while leaving the input
/// intact. The archive has correct hashes and passes SQLite constraints.
Future<void> omitFixtureComponent(AppServices app, String slip) =>
    app.database.transaction((db) async {
      final trigger =
          (await db.query(
                'sqlite_master',
                columns: ['sql'],
                where: 'name=? AND type=?',
                whereArgs: ['payroll_slips_immutable_update', 'trigger'],
              )).single['sql']
              as String;
      await db.execute('DROP TRIGGER payroll_slips_immutable_update');
      final rows = await db.query(
        'payroll_slips',
        where: 'id=?',
        whereArgs: [slip],
      );
      for (final row in rows) {
        final snapshot = payrollJson(row['snapshot']);
        final lines = (snapshot['lines'] as List)
            .cast<Map<String, Object?>>()
            .where(
              (line) => !(line['source'] as String).startsWith('component:'),
            )
            .toList();
        final totals = PayrollTotals(lines.map(PayrollLine.fromJson));
        final values = {
          'gross': totals.gross,
          'deductions': totals.deductions,
          'net': totals.net,
        };
        await db.update(
          'payroll_slips',
          {
            ...values,
            'snapshot': jsonEncode({
              ...snapshot,
              ...values,
              'lines': lines,
              'components': [],
            }),
          },
          where: 'id=? AND revision=?',
          whereArgs: [slip, row['revision']],
        );
      }
      await db.execute(trigger);
    });

/// Checks the shared cashier entry points in the same isolated V89 store.
Future<Map<String, int>> checkPayrollCashier(AppServices app) async {
  const barcode = '517200123456';
  final product = await app.inventory.create(
    ProductInput(
      name: 'Synthetic payroll checkout item',
      sellingPrice: Money(12500, 'IDR', 0),
      barcode: barcode,
    ),
    initialQuantity: 3,
    unitCost: CostAmount.fromMoney(Money(5000, 'IDR', 0)),
  );
  final watch = Stopwatch()..start();
  final scanned = await app.search.scan(barcode);
  requirePayrollFixture(scanned.id == product, 'cashier scan');
  final scanUs = watch.elapsedMicroseconds;
  watch.reset();
  final matches = await app.search.suggest('checkou');
  requirePayrollFixture(
    matches.any((item) => item.id == product),
    'cashier search',
  );
  final searchUs = watch.elapsedMicroseconds;
  final cart = CartProvider(app.cart);
  CheckoutProvider? checkout;
  try {
    await cart.open();
    await cart.add(scanned.id, unit: scanned.scannedUnit);
    checkout = CheckoutProvider(cart, app.cart, app.checkout);
    await checkout.exact();
    watch.reset();
    final receipt = await checkout.submit();
    final checkoutUs = watch.elapsedMicroseconds;
    requirePayrollFixture(
      receipt?.paid.amountMinor == 12500,
      'cashier payment',
    );
    await app.database.read((db) async {
      requirePayrollFixture(
        (await db.query('sale_transactions')).length == 1,
        'one sale',
      );
      requirePayrollFixture(
        (await db.query('products')).single['stock_quantity'] == 2,
        'stock after sale',
      );
    });
    return {'scanUs': scanUs, 'searchUs': searchUs, 'checkoutUs': checkoutUs};
  } finally {
    checkout?.dispose();
    cart.dispose();
  }
}

Future<
  ({
    String period,
    String slip,
    String draft,
    String unpaid,
    String reversed,
    String employee,
  })
>
seedPayrollFixture(AppServices app, {bool archiveEmployee = true}) async {
  const ids = IdGenerator();
  final payroll = app.payroll;
  await app.settings.applyStoreProfile(
    await app.settings.previewStoreProfile(
      template: StoreProfileTemplate.custom,
    ),
  );
  final worker = await app.employees.create(
    ids.next(),
    const EmployeeInput(
      name: 'Synthetic Payroll Zoë',
      job: 'Dispatch',
      startsOn: '2026-12-01',
    ),
  );
  const rate = PayrollRate(
    PayrollRateBasis.daily,
    1000000,
    PayrollProration.review,
  );
  final first = CalendarDate('2026-12-01');
  await payroll.saveRate(
    worker.id,
    worker.period,
    first,
    rate,
    'Synthetic agreement',
    expectedRevision: 0,
  );
  final advance = await payroll.recordAdvance(
    ids.next().value,
    worker.id,
    first,
    1000000,
    kind: PayrollAdvanceKind.salaryAdvance,
    method: PayrollMethod.transfer,
    reason: 'Synthetic separate advance',
    installment: 250000,
  );
  final meal = await payroll.saveComponent(
    const PayrollComponent(
      'Synthetic meal',
      PayrollLineKind.income,
      PayrollBasis.fixed,
      100000,
      recurring: true,
    ),
    'Synthetic allowance',
  );
  final records = <(String, String)>[];
  await app.management.reauthenticate('0001', 'payroll');
  final proof = app.management.claimFresh('payroll');
  try {
    for (var i = 0; i < 4; i++) {
      final day = CalendarDate('2026-12-0${i + 1}');
      final period = await payroll.createPeriod(
        ids.next().value,
        PayrollPeriod(
          first: day,
          last: day,
          frequency: PayrollFrequency.daily,
          source: PayrollSource.manual,
        ),
      );
      final slip = await payroll.saveDraft(
        ids.next().value,
        period,
        worker.id,
        worker.period,
        PayrollInput(
          unitsConfirmed: app.database.schemaVersion >= 90,
          days: [
            (
              day: day,
              units: const PayrollUnits(dayThousandths: 1000),
              reason: 'Synthetic full work day',
            ),
          ],
          components: [
            (id: meal, amount: null, reason: 'Synthetic payroll allowance'),
          ],
          advances: [if (i == 0 || i == 2) (id: advance, amount: 250000)],
        ),
        operation: ids.next().value,
        expectedRevision: 0,
      );
      records.add((period, slip.id));
      if (i == 3) continue;
      final finalized = await payroll.finalize(
        slip.id,
        slip.revision,
        ids.next().value,
        proof,
      );
      if (i == 0) {
        requirePayrollFixture(
          finalized.totals.net == 850000,
          'net after advance',
        );
        final paid = await payroll.pay(
          slip.id,
          finalized.revision,
          ids.next().value,
          CalendarDate('2026-12-05'),
          400000,
          method: PayrollMethod.transfer,
        );
        requirePayrollFixture(paid.outstanding == 450000, 'partially paid');
        final last = await payroll.pay(
          slip.id,
          finalized.revision,
          ids.next().value,
          CalendarDate('2026-12-06'),
          450000,
          method: PayrollMethod.cash,
        );
        requirePayrollFixture(
          last.paymentState == PayrollPaymentState.paid,
          'paid in full',
        );
        await payroll.adjust(
          slip.id,
          finalized.revision,
          ids.next().value,
          kind: PayrollLineKind.income,
          amount: 50000,
          label: 'Synthetic allowance correction',
          reason: 'Synthetic correction after payment',
          proof: proof,
        );
      }
      if (i == 2) {
        await payroll.reverse(
          slip.id,
          finalized.revision,
          ids.next().value,
          'Synthetic erroneous obligation',
          proof,
        );
      }
    }
  } finally {
    app.management.releaseClaim(proof);
  }
  if (archiveEmployee) {
    await app.employees.lifecycle(
      worker.id,
      worker.revision,
      status: EmploymentStatus.inactive,
      archive: true,
      reason: 'Synthetic archived employee',
    );
  }
  return (
    period: records.first.$1,
    slip: records.first.$2,
    draft: records.last.$2,
    unpaid: records[1].$2,
    reversed: records[2].$2,
    employee: worker.id,
  );
}

Future<void> assertPayrollFixture(
  AppServices app,
  String slip,
  String draft,
  String unpaid,
  String reversed, {
  bool correction = false,
}) async {
  final payroll = app.payroll;
  final adjusted = await payroll.detail(slip);
  requirePayrollFixture(
    adjusted.state == PayrollState.adjusted &&
        adjusted.totals.net == (correction ? 1050000 : 900000) &&
        adjusted.paid == 850000 &&
        adjusted.outstanding == (correction ? 200000 : 50000),
    'restored adjusted payment',
  );
  requirePayrollFixture(
    (await payroll.detail(slip, revision: 2)).totals.net == 850000,
    'restored original revision',
  );
  requirePayrollFixture(
    (await payroll.detail(draft)).state == PayrollState.draft,
    'restored draft',
  );
  requirePayrollFixture(
    (await payroll.detail(unpaid)).paymentState == PayrollPaymentState.unpaid,
    'restored unpaid obligation',
  );
  requirePayrollFixture(
    (await payroll.detail(reversed)).state == PayrollState.reversed,
    'restored reversal',
  );
  requirePayrollFixture(
    (await payroll.advances()).single['allocated'] ==
        (correction ? 100000 : 250000),
    'restored balance',
  );
  final workbook = payrollWorkbook([adjusted], language: 'id');
  requirePayrollFixture(workbook.length > 1500, 'XLSX');
}

Future<void> corruptPayrollFixture(AppServices app, String slip) =>
    app.database.transaction((db) async {
      const name = 'payroll_slips_immutable_update';
      final trigger =
          (await db.rawQuery('SELECT sql FROM sqlite_master WHERE name=?', [
                name,
              ])).single['sql']
              as String;
      await db.execute('DROP TRIGGER $name');
      final row = (await db.query(
        'payroll_slips',
        where: 'id=? AND revision=2',
        whereArgs: [slip],
      )).single;
      final value = payrollJson(row['snapshot']);
      (value['lines'] as List).first['numerator'] = 900;
      await db.update(
        'payroll_slips',
        {'snapshot': jsonEncode(value)},
        where: 'id=? AND revision=2',
        whereArgs: [slip],
      );
      await db.execute(trigger);
      requirePayrollFixture(
        (await db.rawQuery('PRAGMA quick_check')).single.values.single == 'ok',
        'structural check',
      );
      requirePayrollFixture(
        (await db.rawQuery('PRAGMA foreign_key_check')).isEmpty,
        'foreign keys',
      );
    });

/// Make one structurally valid but inconsistent synthetic archive, then put the
/// donor back in its original state so the next test isolates another check.
Future<T> withInvalidPayrollAmount<T>(
  AppServices app, {
  required bool payment,
  required Future<T> Function() archive,
}) async {
  final table = payment ? 'payroll_events' : 'payroll_advances';
  final triggerName = '${table}_immutable_update';
  final key = payment ? 'kind=?' : null;
  final args = payment ? ['payment'] : null;
  final origin = await app.database.read(
    (db) async => (await db.query(
      table,
      where: key,
      whereArgs: args,
      orderBy: 'rowid',
      limit: 1,
    )).single,
  );
  Future<void> write(int amount, int? installment) => app.database.transaction((
    db,
  ) async {
    final trigger =
        (await db.rawQuery('SELECT sql FROM sqlite_master WHERE name=?', [
              triggerName,
            ])).single['sql']
            as String;
    await db.execute('DROP TRIGGER $triggerName');
    await db.update(
      table,
      {'amount': amount, if (!payment) 'installment': installment},
      where: 'id=?',
      whereArgs: [origin['id']],
    );
    await db.execute(trigger);
    requirePayrollFixture(
      (await db.rawQuery('PRAGMA quick_check')).single.values.single == 'ok',
      'structural check',
    );
    requirePayrollFixture(
      (await db.rawQuery('PRAGMA foreign_key_check')).isEmpty,
      'foreign keys',
    );
  });
  await write(payment ? payrollLimit : 1, payment ? null : 0);
  try {
    return await archive();
  } finally {
    await write(origin['amount'] as int, origin['installment'] as int?);
  }
}

/// Shared exact-value fixture for the allocation correction service and UI.
Future<({PayrollSlip slip, String advance})> seedExactPaidPayroll(
  AppServices app,
) async {
  final payroll = app.payroll;
  if (!await payroll.enabled()) {
    await app.settings.applyStoreProfile(
      await app.settings.previewStoreProfile(
        template: StoreProfileTemplate.custom,
      ),
    );
  }
  String id() => const IdGenerator().next().value;
  const day = '2026-12-05';
  final worker = await app.employees.create(
    EntityId(id()),
    const EmployeeInput(name: 'Synthetic payee', startsOn: '2026-12-01'),
  );
  await payroll.saveRate(
    worker.id,
    worker.period,
    CalendarDate(day),
    const PayrollRate(PayrollRateBasis.daily, 3650000, PayrollProration.review),
    'Synthetic day rate',
    expectedRevision: 0,
  );
  final period = await payroll.createPeriod(
    id(),
    PayrollPeriod(
      first: CalendarDate(day),
      last: CalendarDate(day),
      frequency: PayrollFrequency.daily,
      source: PayrollSource.manual,
    ),
  );
  final advance = await payroll.recordAdvance(
    id(),
    worker.id,
    CalendarDate(day),
    1000000,
    kind: PayrollAdvanceKind.advance,
    method: PayrollMethod.cash,
    reason: 'Synthetic advance',
  );
  final deduction = await payroll.saveComponent(
    const PayrollComponent(
      'Deduction',
      PayrollLineKind.deduction,
      PayrollBasis.fixed,
      100000,
      recurring: false,
    ),
    'Synthetic deduction',
    effectiveDay: CalendarDate(day),
  );
  final draft = await payroll.saveDraft(
    id(),
    period,
    worker.id,
    worker.period,
    PayrollInput(
      unitsConfirmed: true,
      days: [
        (
          day: CalendarDate(day),
          units: const PayrollUnits(dayThousandths: 1000),
          reason: 'Worked',
        ),
      ],
      components: [
        (id: deduction, amount: null, reason: 'Synthetic deduction reference'),
      ],
      advances: [(id: advance, amount: 250000)],
    ),
    operation: id(),
    expectedRevision: 0,
  );
  await app.management.reauthenticate('0001', 'payroll');
  final proof = app.management.claimFresh('payroll');
  final slip = await payroll.finalize(draft.id, draft.revision, id(), proof);
  requirePayrollFixture(
    slip.totals.net == 3300000 &&
        slip.paymentState == PayrollPaymentState.unpaid,
    'exact unpaid obligation',
  );
  final paid = await payroll.pay(
    slip.id,
    slip.revision,
    id(),
    CalendarDate(day),
    3300000,
    method: PayrollMethod.transfer,
  );
  requirePayrollFixture(
    paid.paymentState == PayrollPaymentState.paid,
    'exact paid obligation',
  );
  app.management.releaseClaim(proof);
  return (slip: paid, advance: advance);
}
