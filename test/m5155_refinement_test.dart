@Timeout(Duration(minutes: 5))
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/investor_schema.dart';
import 'package:kasir_app/features/backup/application/backup_validation.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/investor_models.dart';
import 'package:kasir_app/features/finance/application/investor_validation.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m5151_manual_fixture.dart';
import 'support/m515_finance_fixture.dart';
import 'support/m5153_business_report_fixture.dart';
import 'support/m5155_investor_fixture.dart';
import 'support/m5155_refinement_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late DatabaseCoordinator db;
  late AppServices app;
  late DateTime now;
  late String first, second, third;
  late String bank, drawer;

  setUp(() async {
    now = DateTime.utc(2026, 12, 23, 12);
    db = DatabaseCoordinator(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    app = AppServices(
      db,
      clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
    );
    final store = await seedBusinessReports(app, (time) => now = time);
    bank = store.bank;
    drawer = store.drawer;
    now = DateTime.utc(2026, 12, 25, 4);
    await app.finance.saveInvestorPolicy(
      await app.finance.investorWrite(),
      true,
      await manualProof(app),
    );
    Future<String> register(String name) async {
      final command = await app.finance.investorWrite();
      await app.finance.saveInvestorProfile(
        command,
        await manualProof(app),
        name: name,
        roles: {InvestorRole.capitalPartner},
        joined: investorDay(24),
      );
      return command.id;
    }

    first = await register('Synthetic A');
    second = await register('Synthetic B');
    third = await register('Synthetic C');
  });
  tearDown(() => db.close());

  InvestorDecision decision({
    String? agreement,
    Map<String, int> manual = const {},
  }) => InvestorDecision(
    period: investorPeriod(25, 26),
    day: investorDay(28),
    basis: InvestorBasis.external,
    method: agreement == null
        ? InvestorAllocationMethod.manual
        : InvestorAllocationMethod.profit,
    approved: financeMoney(3000000),
    retained: financeMoney(0),
    source: 'Synthetic approved period',
    evidence: 'Synthetic external approval',
    agreement: agreement,
    manual: manual,
  );

  test('earlier documented profit share survives later archival', () async {
    final finance = app.finance;
    final agreement = await finance.investorWrite();
    await finance.confirmInvestorAgreement(
      agreement,
      await manualProof(app),
      kind: InvestorAgreementKind.profit,
      day: investorDay(25),
      points: {first: 2500, second: 7500},
      evidence: 'Synthetic signed terms',
    );
    now = DateTime.utc(2026, 12, 28, 4);
    await finance.saveInvestorProfile(
      await finance.investorWrite(),
      await manualProof(app),
      participant: first,
      profileRevision: 1,
      name: 'Synthetic A',
      roles: {InvestorRole.capitalPartner},
      joined: investorDay(24),
      archived: true,
    );
    final preview = await finance.previewInvestorDecision(
      decision(agreement: agreement.id),
    );
    expect(preview.allocations, {first: 750000, second: 2250000});
  });

  test('same-total manual amount and identity changes are invalid', () async {
    now = DateTime.utc(2026, 12, 28, 4);
    final finance = app.finance;
    final review = await finance.previewInvestorDecision(
      decision(manual: {first: 2000000, second: 1000000}),
    );
    await finance.determineInvestorDistribution(review, await manualProof(app));
    await db.read(InvestorValidation.validate);
    const trigger = 'finance_investor_allocations_no_update';
    final definition = investorSchema.singleWhere(
      (sql) => sql.startsWith('CREATE TRIGGER $trigger '),
    );
    final rollback = Object();
    for (final (change, args) in <(String, List<Object>)>[
      ('amount=3000000-amount WHERE decision=?', [review.write.id]),
      (
        'participant=? WHERE decision=? AND participant=?',
        [third, review.write.id, first],
      ),
    ]) {
      await expectLater(
        db.transaction<void>((sql) async {
          await sql.execute('DROP TRIGGER $trigger');
          await sql.execute(
            'UPDATE finance_investor_allocations SET $change',
            args,
          );
          await sql.execute(definition);
          expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
          await expectLater(
            InvestorValidation.validate(sql),
            throwsFormatException,
          );
          throw rollback;
        }),
        throwsA(same(rollback)),
      );
    }
  });

  test(
    'historical settlement, archive staging validation, drawer and roles',
    () async {
      final fixture = await exerciseInvestorRefinement(
        app,
        (time) => now = time,
        bank,
      );
      await verifyInvestorNonOwner(app, fixture);
      await verifyInvestorDrawer(app, drawer, fixture.second);
      await db.read(BackupValidation.validateWeb);
      final rollback = Object();
      await expectLater(
        db.transaction<void>((sql) async {
          await swapRefinementAmounts(sql, fixture.manual);
          await expectLater(
            BackupValidation.validateWeb(sql),
            throwsA(
              isA<FormatException>().having(
                (error) => error.message,
                'reason',
                'backupFinanceInvalid',
              ),
            ),
          );
          throw rollback;
        }),
        throwsA(same(rollback)),
      );
      await db.read(BackupValidation.validateWeb);
    },
  );
}
