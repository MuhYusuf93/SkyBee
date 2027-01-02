import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_app/features/inventory/domain/expiry_handling.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/stock_input.dart';
import 'package:kasir_app/features/inventory/domain/warehouse_filter.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';

CostAmount expiryCost(int value) => CostAmount.fromRupiah(Rupiah(value));

Future<EntityId> expiryProduct(
  AppServices app,
  String name,
  int quantity,
  int? cost,
  String? day, {
  bool tracked = true,
  bool confirmedFree = false,
}) => app.inventory.create(
  ProductInput(
    name: name,
    sku: name.replaceAll(' ', '-'),
    sellingPrice: Rupiah(50000),
    expiryEnabled: true,
  ),
  initialQuantity: tracked ? quantity : null,
  unitCost: tracked && cost != null ? expiryCost(cost) : null,
  referenceCost: !tracked && cost != null ? expiryCost(cost) : null,
  expiry: day == null ? null : CalendarDate(day),
  stockTracking: tracked,
  confirmedFree: confirmedFree,
);

Matcher expiryError(String code) =>
    isA<AppError>().having((error) => error.message, 'message', code);

Future<void> setExpiryTracking(AppServices app, bool enabled) async {
  final profile = await app.settings.storeProfile();
  await app.settings.applyStoreProfile(
    await app.settings.previewStoreProfile(
      changes: profile.values.copyWith(expiry: enabled),
    ),
    preserveUnrelatedCost: true,
  );
}

Future<Map<String, Object?>> verifyExpiryRemoval(
  AppServices app,
  void Function(DateTime) setTime,
) async {
  final inv = app.inventory;
  final db = app.database;
  final sku = await expiryProduct(app, 'Susu UHT', 5, 8000, '2027-01-03');
  await inv.receive(sku, 15, expiryCost(8000), operationKey: 'undated');
  final mixed = await expiryProduct(app, 'Roti Campur', 2, 1000, '2027-01-03');
  await inv.receive(
    mixed,
    3,
    expiryCost(3000),
    expiry: CalendarDate('2027-01-03'),
    operationKey: 'mixed dated',
  );
  await inv.receive(
    mixed,
    5,
    expiryCost(5000),
    expiry: CalendarDate('2027-01-07'),
    operationKey: 'mixed upcoming',
  );
  final reference = await expiryProduct(
    app,
    'Referensi Saja',
    0,
    800,
    '2027-01-03',
    tracked: false,
  );
  final draftSku = await expiryProduct(app, 'Produk Draft', 0, null, null);
  var draft = await inv.createReceiptDraft();
  draft = await inv.addReceiptDraftProduct(draft.id, draft.revision, draftSku);
  draft = await inv.updateReceiptDraftLine(
    draft.id,
    draft.revision,
    draft.lines.single.id,
    input: StockInput(1),
    cost: expiryCost(8000),
    expiry: CalendarDate('2027-01-08'),
  );

  final beforeDay = await inv.expiryLots(ExpiryWorklist.expired);
  expect(beforeDay.page.items, isEmpty);
  setTime(DateTime.utc(2027, 1, 2, 17));
  expect((await inv.detail(sku)).saleable, 15);
  final watch = Stopwatch()..start();
  final first = await inv.expiryLots(ExpiryWorklist.expired, limit: 2);
  final listMicros = watch.elapsedMicroseconds;
  expect(first.totals!.batches, 3);
  expect(first.totals!.products, 2);
  expect(
    first.totals!.knownMicros,
    BigInt.from(expiryCost(40000 + 18000).micros),
  );
  final second = await inv.expiryLots(
    ExpiryWorklist.expired,
    after: first.page.nextCursor,
  );
  final rows = [...first.page.items, ...second.page.items];
  expect(rows.map((row) => row.id).toSet(), hasLength(4));
  expect(
    rows.singleWhere((row) => row.productId == reference).selectable,
    isFalse,
  );
  expect(
    (await inv.expiryLots(ExpiryWorklist.upcoming)).page.items.single.productId,
    mixed,
  );
  expect(
    (await inv.expiryLots(
      ExpiryWorklist.expired,
      query: 'susu-uht',
    )).page.items.single.productId,
    sku,
  );

  final selected = rows.where((lot) => lot.selectable).toList();
  final inputs = [
    for (final lot in selected)
      (batch: lot.id!, quantity: lot.productId == sku ? 5 : 1),
  ];
  final review = await inv.reviewExpiryRemoval(
    inputs.map((input) => input.batch).toList(),
    inputs: inputs,
  );
  expect(
    review.lines.map((line) => line.valueMicros).toList(),
    unorderedEquals([
      expiryCost(40000).micros,
      expiryCost(3600).micros,
      expiryCost(3600).micros,
    ]),
  );

  Future<EntityId> confirm({
    String reason = 'Barang telah dipisahkan',
    bool physical = true,
    String key = 'expiry confirmation',
    ExpiryRemovalReview? shown,
  }) => inv.removeExpiredLots(
    inputs,
    proof: (shown ?? review).proof,
    operationKey: key,
    reason: reason,
    physicalConfirmed: physical,
  );
  await expectLater(
    confirm(physical: false),
    throwsA(expiryError('m574PhysicalConfirmation')),
  );
  await expectLater(
    confirm(reason: ' '),
    throwsA(expiryError('m574RemovalReason')),
  );
  await expectLater(
    inv.reviewExpiryRemoval([inputs.first.batch, inputs.first.batch]),
    throwsA(expiryError('m574InvalidSelection')),
  );

  final failingBatch = review.lines.last.lot.id!;
  await db.transaction(
    (sql) => sql.execute('''
    CREATE TRIGGER m574_fixture_failure BEFORE UPDATE OF remaining_quantity ON stock_batches
    WHEN OLD.id='${failingBatch.value}'
    BEGIN SELECT RAISE(ABORT,'simulated posting failure'); END'''),
  );
  var failed = false;
  try {
    await confirm();
  } catch (_) {
    failed = true;
  } finally {
    await db.transaction(
      (sql) => sql.execute('DROP TRIGGER m574_fixture_failure'),
    );
  }
  expect(failed, isTrue);
  expect((await inv.detail(sku)).quantity, 20);
  expect((await inv.detail(mixed)).quantity, 10);
  expect((await inv.expiryHistory()).items, isEmpty);

  // A competitor can change the carrying rate without reducing this batch.
  await inv.receive(
    mixed,
    1,
    expiryCost(8000),
    operationKey: 'concurrent receipt',
  );
  await expectLater(
    confirm(),
    throwsA(expiryError('stockChangedRetryWithCurrentData')),
  );
  final current = await inv.reviewExpiryRemoval(
    inputs.map((i) => i.batch).toList(),
    inputs: inputs,
  );
  final expectedMixed = current.lines
      .where((line) => line.lot.productId == mixed)
      .fold(0, (total, line) => total + line.valueMicros!);
  final valueBefore = (await inv.detail(mixed)).valueMicros!;
  watch.reset();
  final operation = await confirm(shown: current);
  final commitMicros = watch.elapsedMicroseconds;
  expect(await confirm(shown: current), operation);
  await expectLater(
    confirm(shown: current, reason: 'changed'),
    throwsA(expiryError('operationIdentifierAlreadyUsedForDifferentData')),
  );
  final result = await inv.detail(sku);
  expect((result.quantity, result.expired, result.saleable), (15, 0, 15));
  expect(result.valueMicros, expiryCost(120000).micros);
  expect((await inv.detail(mixed)).valueMicros, valueBefore - expectedMixed);
  final history = (await inv.expiryHistory()).items.single;
  expect(history.id, operation);
  expect(history.batches, 3);
  expect(
    (await inv.expiryHistoryDetail(history.id, collective: true)).lines,
    hasLength(3),
  );
  final ledger = await db.read((sql) async {
    final rows = await sql.rawQuery(
      '''
      SELECT h.id,h.value_delta_micros,h.quantity_delta,c.cause,
        (SELECT count(*) FROM finance_entries e WHERE e.source_id=h.id
          AND e.kind='stock') AS entries
      FROM inventory_operations o JOIN stock_history h ON h.inventory_operation_id=o.id
      JOIN finance_stock_causes c ON c.operation_id=o.id
      WHERE o.expiry_removal_id=?''',
      [operation.value],
    );
    await FinanceValidation.validate(sql);
    expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    expect(
      (await sql.rawQuery('PRAGMA quick_check')).single.values.single,
      'ok',
    );
    return rows;
  });
  expect(ledger, hasLength(3));
  expect(
    ledger.every(
      (row) => row['cause'] == 'expired' && (row['quantity_delta'] as int) < 0,
    ),
    isTrue,
  );

  await setExpiryTracking(app, false);
  await expectLater(
    inv.expiryLots(ExpiryWorklist.expired),
    throwsA(expiryError('m574TrackingDisabled')),
  );
  expect((await inv.detail(mixed)).expired, 3);
  expect((await inv.detail(reference)).referenceExpired, isTrue);
  await expectLater(
    inv.warehousePage(
      WarehouseFilter(stock: WarehouseStockFilter.expired),
      null,
    ),
    throwsA(expiryError('m574TrackingDisabled')),
  );
  await expectLater(
    inv.confirmReceiptDraft(draft.id, draft.revision),
    throwsA(expiryError('m574DatedDraft')),
  );
  draft = await inv.updateReceiptDraftLine(
    draft.id,
    draft.revision,
    draft.lines.single.id,
    input: StockInput(2),
    cost: expiryCost(8000),
  );
  expect(draft.lines.single.expiry?.iso, '2027-01-08');
  await expectLater(
    inv.receive(
      sku,
      1,
      expiryCost(8000),
      operationKey: 'hidden date',
      expiry: CalendarDate('2027-01-07'),
    ),
    throwsA(expiryError('m574TrackingDisabled')),
  );
  final leftover = (await inv.batches(mixed)).items.firstWhere(
    (batch) => batch.expiry?.iso == '2027-01-03' && batch.remaining > 0,
  );
  await inv.waste(
    leftover.id,
    1,
    operationKey: 'individual expiry',
    reason: 'Dipisahkan',
  );
  await setExpiryTracking(app, true);
  expect((await inv.expiryHistory()).items.length, 2);
  expect((await inv.detail(mixed)).expired, 2);
  expect(
    (await inv.receiptDraft(draft.id)).lines.single.expiry?.iso,
    '2027-01-08',
  );
  expect(
    StoreProfileValues.defaults(StoreProfileTemplate.simple).expiry,
    isFalse,
  );
  expect(
    StoreProfileValues.defaults(StoreProfileTemplate.growing).expiry,
    isFalse,
  );
  expect(
    StoreProfileValues.defaults(StoreProfileTemplate.advanced).expiry,
    isTrue,
  );
  expect(
    StoreProfileValues.defaults(StoreProfileTemplate.custom).expiry,
    isTrue,
  );
  return {
    'schema': db.schemaVersion,
    'ledgerRows': ledger.length,
    'summaryMicros': listMicros,
    'commitMicros': commitMicros,
    'atomicRollback': true,
    'idempotentReplay': true,
    'legacyDatesPreserved': true,
  };
}
