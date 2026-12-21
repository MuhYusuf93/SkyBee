import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_app/features/members/domain/member_models.dart';
import 'package:kasir_app/features/suppliers/application/supplier_service.dart';
import 'package:kasir_app/features/suppliers/domain/supplier_credit.dart';
import 'package:kasir_app/features/suppliers/domain/supplier_invoice.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m515_correction_fixture.dart';
import 'support/m515_finance_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late Directory root;
  late DatabaseCoordinator db;
  final clock = StoreClock(
    now: () => DateTime.utc(2026, 12, 21, 5),
    elapsedMilliseconds: () => 0,
  );
  DatabaseCoordinator open(int version) => DatabaseCoordinator(
    factory: databaseFactoryFfi,
    databasePath: '${root.path}/correction.db',
    schemaVersion: version,
  );
  AppServices service() => AppServices(db, clock: clock);

  setUp(() async {
    root = await Directory.systemTemp.createTemp('m515_correction_');
  });
  tearDown(() async {
    await db.close();
    await root.delete(recursive: true);
  });

  test(
    'V73 historical cash reclassification preserves journal, source tables and historical mapping',
    () async {
      db = open(73);
      final donor = service();
      final seed = await seedV73(donor);
      await db.read(FinanceValidation.validate);
      final original =
          (await db.read(DatabaseValidation.fingerprint))['tables'] as Map;
      await db.close();
      db = open(74);
      final upgraded =
          (await db.read(DatabaseValidation.fingerprint))['tables'] as Map;
      expect({for (final key in original.keys) key: upgraded[key]}, original);
      var app = service();
      await app.management.unlock(correctionPin);
      final summary = await app.finance.summary();
      expect(summary.balance[seed.first], financeMicros(600000));
      expect(summary.balance[seed.second], BigInt.zero);
      expect(summary.unassignedMovement, financeMicros(100000));
      expect(summary.balance['goods'], financeMicros(-300000));
      final correction = (await app.finance.journal()).entries.singleWhere(
        (r) => r['kind'] == 'cashCorrection',
      );
      expect(correction['related_id'], 'sale:${seed.legacySale.value}');
      expect(
        (await app.finance.detail(
          correction['id'] as String,
          db.generation,
        )).lines,
        hasLength(2),
      );
      await expectLater(
        db.transaction((sql) async {
          const trigger = 'finance_cash_corrections_no_update';
          final saved =
              (await sql.query(
                    'sqlite_master',
                    columns: ['sql'],
                    where: 'name=?',
                    whereArgs: [trigger],
                  )).single['sql']
                  as String;
          await sql.execute('DROP TRIGGER $trigger');
          await sql.rawUpdate(
            'UPDATE finance_cash_corrections SET minor=minor+1',
          );
          await sql.execute(saved);
          await FinanceValidation.validate(sql);
        }),
        throwsFormatException,
      );
      await db.read(FinanceValidation.validate);
      await db.close();
      db = open(74);
      app = service();
      await app.management.unlock(correctionPin);
      expect(
        (await app.finance.summary()).balance[seed.first],
        financeMicros(600000),
      );
      expect(
        await db.read((sql) => sql.query('finance_cash_corrections')),
        hasLength(1),
      );

      await app.management.reauthenticate(correctionPin, financePurpose);
      await app.finance.confirmAccountOpening(
        generation: db.generation,
        id: seed.idle,
        revision: 1,
        opening: (operation: correctionId(), minor: 50),
        proof: app.management.claimFresh(financePurpose),
      );
      await app.management.reauthenticate(correctionPin, financePurpose);
      await expectLater(
        app.finance.confirmAccountOpening(
          generation: db.generation,
          id: seed.moved,
          revision: 1,
          opening: (operation: correctionId(), minor: 0),
          proof: app.management.claimFresh(financePurpose),
        ),
        throwsA(isA<AppError>()),
      );
      expect(
        (await app.finance.summary()).balance[seed.idle],
        financeMicros(50),
      );
      await exerciseV74Cash(app, seed.product, seed.second);
      await db.read(FinanceValidation.validate);
    },
  );

  test(
    'V74 individual opening is atomic, authorized, scoped and idempotent',
    () async {
      db = open(74);
      final app = service();
      await app.management.configure(
        'PUBLIC BANK',
        correctionPin,
        correctionPin,
      );
      await app.management.unlock(correctionPin);
      final first = await correctionAccount(app, 'Bank A', 'bank');
      final cutoff = await correctionActivate(app, {first: 200});
      Future<void> add(
        String name,
        AccountOpening opening, {
        bool prove = true,
        String kind = 'bank',
      }) async {
        if (prove) {
          await app.management.reauthenticate(correctionPin, financePurpose);
        }
        await app.finance.saveAccount(
          generation: db.generation,
          name: name,
          kind: kind,
          opening: opening,
          proof: prove ? app.management.claimFresh(financePurpose) : null,
        );
      }

      final bankB = (operation: correctionId(), minor: 2000000);
      await expectLater(
        add('Bank B', bankB, prove: false),
        throwsA(isA<AppError>()),
      );
      final before = await db.read(DatabaseValidation.fingerprint);
      await db.transaction(
        (sql) => sql.execute(
          '''CREATE TRIGGER fixture_reject_opening BEFORE INSERT ON finance_entries
      WHEN NEW.kind='opening' BEGIN SELECT RAISE(ABORT,'fixture interrupted'); END''',
        ),
      );
      await expectLater(add('Bank B', bankB), throwsA(anything));
      await db.transaction(
        (sql) => sql.execute('DROP TRIGGER fixture_reject_opening'),
      );
      // Reauthentication may update credentials or its operational audit. Scope
      // comparison to the account and its transactional posting tables.
      final after = await db.read(DatabaseValidation.fingerprint);
      for (final key in [
        'finance_accounts',
        'finance_entries',
        'finance_lines',
        'finance_account_openings',
      ]) {
        expect((after['tables'] as Map)[key], (before['tables'] as Map)[key]);
      }
      await add('Bank B', bankB);
      await add('Bank B', bankB);
      final empty = (operation: correctionId(), minor: 0);
      await add('Pending zero', empty, kind: 'pending');
      final unknown = (operation: correctionId(), minor: null);
      await add('Unknown reserve', unknown, kind: 'reserve');
      final summary = await app.finance.summary();
      expect(summary.opening!['cutoff_at'], cutoff);
      expect(summary.balance[bankB.operation], financeMicros(2000000));
      expect(summary.balance[empty.operation], BigInt.zero);
      expect(summary.balance[unknown.operation], isNull);
      expect(summary.balance['goods'], isNull);
      expect(
        summary.accounts.singleWhere(
          (r) => r['id'] == empty.operation,
        )['opening_known'],
        1,
      );
      expect(
        summary.accounts.singleWhere(
          (r) => r['id'] == unknown.operation,
        )['opening_known'],
        0,
      );
      Future<void> archive(String id) async {
        await app.management.reauthenticate(correctionPin, financePurpose);
        await app.finance.archive(
          generation: db.generation,
          id: id,
          revision: 1,
          proof: app.management.claimFresh(financePurpose),
        );
      }

      await expectLater(archive(bankB.operation), throwsA(isA<AppError>()));
      await expectLater(archive(unknown.operation), throwsA(isA<AppError>()));
      await archive(empty.operation);
      await db.read(FinanceValidation.validate);
    },
  );

  test(
    'V74 same instant cutover, zero event, and bidirectional corruption checks',
    () async {
      db = open(74);
      final app = service();
      await app.management.configure(
        'PUBLIC SOURCE',
        correctionPin,
        correctionPin,
      );
      await app.management.unlock(correctionPin);
      final product = await correctionProduct(app);
      final prior = await correctionSale(app, product);
      final drawer = await correctionAccount(app, 'Cash', 'drawer');
      await correctionMap(app, drawer);
      final cutoff = await correctionActivate(app, {drawer: 500000});
      final sale = await correctionSale(app, product);
      final id = 'sale:${sale.id.value}';
      expect(
        (await app.finance.detail(id, db.generation)).entry['source_at'],
        cutoff,
      );
      expect(
        (await app.finance.summary()).balance[drawer],
        financeMicros(600000),
      );
      expect(
        (await app.finance.journal()).entries.any(
          (e) => e['source_id'] == prior.id.value,
        ),
        false,
      );
      final member = (await app.members.create(
        const MemberInput(name: 'Public sample', phone: '081230000017'),
        requestId: const IdGenerator().next(),
      )).id;
      await correctionSale(app, product, member: member, debt: true);
      final received = await app.receivables.record(
        await app.receivables.preview(member, financeMoney(20000)),
        cash: drawerCash,
      );
      await app.corrections.cancelPayment(
        received,
        operationKey: correctionId(),
        reason: 'Public undo',
        moneyHandled: true,
        cash: drawerCash,
      );
      await app.receivables.record(
        await app.receivables.preview(member, financeMoney(20000)),
        cash: externalCash,
      );
      final summary = await app.finance.summary();
      expect(summary.balance[drawer], financeMicros(600000));
      expect(summary.unassignedMovement, financeMicros(20000));

      final supplier = await app.inventory.saveMaster(
        MasterKind.supplier,
        'Public supplier',
      );
      final stock = await app.inventory.receive(
        product,
        1,
        CostAmount.fromMoney(financeMoney(0)),
        supplierId: supplier,
        confirmedFree: true,
        operationKey: correctionId(),
      );
      final invoice = await app.suppliers.createInvoice(
        stock,
        SupplierInvoiceInput(invoiceDate: CalendarDate('2026-12-21')),
        operationKey: correctionId(),
      );
      final zero = 'supplierInvoice:${invoice.id.value}';
      expect((await app.finance.detail(zero, db.generation)).lines, isEmpty);
      final priced = await app.inventory.receive(
        product,
        1,
        CostAmount.fromMoney(financeMoney(40000)),
        supplierId: supplier,
        operationKey: correctionId(),
      );
      final bill = await app.suppliers.createInvoice(
        priced,
        SupplierInvoiceInput(invoiceDate: CalendarDate('2026-12-21')),
        operationKey: correctionId(),
      );
      final payment = await app.suppliers.payInvoice(
        bill.id,
        bill.revision,
        SupplierPaymentInput(
          amount: financeMoney(40000),
          date: CalendarDate('2026-12-21'),
          source: SupplierPaymentSource.drawer,
        ),
        operationKey: correctionId(),
      );
      expect(
        (await app.finance.summary()).balance[drawer],
        financeMicros(560000),
      );
      await app.suppliers.reversePayment(
        payment,
        1,
        reason: 'Public returned payment',
        operationKey: correctionId(),
      );
      expect(
        (await app.finance.summary()).balance[drawer],
        financeMicros(600000),
      );
      await app.suppliers.payInvoice(
        bill.id,
        2,
        SupplierPaymentInput(
          amount: financeMoney(40000),
          date: CalendarDate('2026-12-21'),
          source: SupplierPaymentSource.bank,
        ),
        operationKey: correctionId(),
      );
      var supplierReturn = await app.inventory.createSupplierReturnDraft(
        priced,
      );
      final receiptItem = (await app.inventory.supplierReturnSources(
        priced,
      )).items.single;
      supplierReturn = await app.inventory.addSupplierReturnLine(
        supplierReturn.id,
        supplierReturn.revision,
        EntityId(receiptItem['receipt_item_id'] as String),
        quantity: 1,
      );
      final creditedReturn = await app.inventory.confirmSupplierReturn(
        supplierReturn.id,
        supplierReturn.revision,
        reason: 'Public return',
        operationKey: correctionId(),
      );
      final supplierQuote = await app.suppliers.creditApprovalQuote(
        creditedReturn.id,
      );
      final credit = await app.suppliers.approveReturnCredit(
        creditedReturn.id,
        SupplierCreditApprovalInput(
          amount: financeMoney(40000),
          date: CalendarDate('2026-12-21'),
          reason: 'Public approval',
          invoice: supplierQuote.invoice?.id,
          invoiceRevision: supplierQuote.invoice?.revision,
        ),
        operationKey: correctionId(),
      );
      final supplierRefund = await app.suppliers.refundCredit(
        credit.id,
        credit.revision,
        SupplierCreditRefundInput(
          amount: financeMoney(20000),
          date: CalendarDate('2026-12-21'),
          destination: SupplierPaymentSource.drawer,
        ),
        operationKey: correctionId(),
      );
      expect(
        (await app.finance.summary()).balance[drawer],
        financeMicros(620000),
      );
      final currentCredit = await app.suppliers.credit(credit.id);
      await app.suppliers.reverseCreditRefund(
        supplierRefund,
        currentCredit.revision,
        reason: 'Public refund reversal',
        operationKey: correctionId(),
      );
      expect(
        (await app.finance.summary()).balance[drawer],
        financeMicros(600000),
      );
      expect(await db.read((sql) => sql.query('cash_drawer_events')), isEmpty);
      await db.read(FinanceValidation.validate);

      Future<void> corrupt(
        List<String> triggers,
        Future<void> Function(Transaction) write,
      ) => expectLater(
        db.transaction((sql) async {
          final saved = <String>[];
          for (final trigger in triggers) {
            saved.add(
              (await sql.query(
                    'sqlite_master',
                    columns: ['sql'],
                    where: 'name=?',
                    whereArgs: [trigger],
                  )).single['sql']
                  as String,
            );
            await sql.execute('DROP TRIGGER $trigger');
          }
          await write(sql);
          for (final statement in saved) {
            await sql.execute(statement);
          }
          await FinanceValidation.validate(sql);
        }),
        throwsFormatException,
      );

      await corrupt(
        ['audit_log_no_update'],
        (sql) => sql.rawUpdate(
          "UPDATE audit_log SET action='fixture_removed' WHERE action='checkout_completed' AND entity_id=?",
          [sale.id.value],
        ),
      );
      for (final (statement, trigger) in [
        ('UPDATE finance_lines SET minor=minor-1', 'finance_lines_no_update'),
        (
          "UPDATE finance_lines SET account_key='admin'",
          'finance_lines_no_update',
        ),
        ('DELETE FROM finance_lines', 'finance_lines_no_delete'),
      ]) {
        await corrupt(
          [trigger],
          (sql) =>
              sql.execute("$statement WHERE entry_id=? AND leg='goods'", [id]),
        );
      }
      await corrupt(
        [
          'finance_source_postings_no_delete',
          'finance_lines_no_delete',
          'finance_entries_no_delete',
          'audit_log_no_delete',
        ],
        (sql) async {
          await sql.delete(
            'finance_source_postings',
            where: 'entry_id=?',
            whereArgs: [id],
          );
          await sql.delete(
            'finance_lines',
            where: 'entry_id=?',
            whereArgs: [id],
          );
          await sql.delete('finance_entries', where: 'id=?', whereArgs: [id]);
          await sql.delete(
            'audit_log',
            where: "action='checkout_completed' AND entity_id=?",
            whereArgs: [sale.id.value],
          );
        },
      );
      await corrupt(
        ['finance_source_postings_no_delete', 'finance_entries_no_delete'],
        (sql) async {
          await sql.delete(
            'finance_source_postings',
            where: 'entry_id=?',
            whereArgs: [zero],
          );
          await sql.delete('finance_entries', where: 'id=?', whereArgs: [zero]);
        },
      );
      await corrupt(
        ['finance_entries_no_update'],
        (sql) => sql.rawUpdate(
          "UPDATE finance_entries SET related_id='invalid' WHERE id=?",
          ['opening:$drawer'],
        ),
      );
      await expectLater(
        db.transaction(
          (sql) => sql.rawInsert(
            '''
      INSERT INTO finance_entries(id,kind,source_id,related_id,source_at,time_zone,currency_code,
        currency_scale,mapping_epoch,coverage) SELECT id,kind,source_id,related_id,source_at,time_zone,
        currency_code,currency_scale,mapping_epoch,coverage FROM finance_entries WHERE id=?''',
            [id],
          ),
        ),
        throwsA(isA<DatabaseException>()),
      );
      await db.read(FinanceValidation.validate);
    },
  );
}
