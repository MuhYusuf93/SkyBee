import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/tax/domain/tax_assignment_edit.dart';
import 'package:kasir_app/features/tax/domain/tax_schedule.dart';
import 'package:kasir_app/features/management/application/management_service.dart';
import 'package:kasir_app/features/onboarding/domain/onboarding_draft.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/features/tax/application/tax_store.dart'
    show TaxSettings;
import 'package:kasir_app/features/tax/domain/adaptive_tax_engine.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'support/m514_tax_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  const rate = TaxRule(
    'a',
    'PPN',
    TaxKind.ppn,
    1200,
    numerator: 11,
    denominator: 12,
    from: 1738368000000,
  );
  test('category mode inherits rule independently in both directions', () {
    for (final storeInclusive in [true, false]) {
      final profile = TaxProfile(
        pkp: PkpStatus.pkp,
        fallback: 'a',
        inclusive: storeInclusive,
        rules: [rate],
      );
      final tax = AdaptiveTaxEngine.resolve(
        profile,
        {'category:C': (rule: null, inclusive: !storeInclusive)},
        'item',
        'C',
        100000,
        1800000000000,
        'IDR',
      );
      expect(tax.added, storeInclusive ? 11000 : 0);
      expect(tax.included, storeInclusive ? 0 : 9910);
    }
  });
  test('M514 mode and rule inherit independently across every scope', () {
    final profile = TaxProfile(
      pkp: PkpStatus.pkp,
      fallback: 'a',
      rules: [
        rate,
        const TaxRule('outside', 'Outside', TaxKind.outside, 0),
        const TaxRule('exempt', 'Exempt', TaxKind.exempt, 0),
      ],
    );
    final levels = <String, TaxAssignment>{
      'category:C': (rule: 'exempt', inclusive: false),
      'group:item': (rule: 'a', inclusive: null),
      'product:item': (rule: null, inclusive: true),
    };
    TaxPart quote() => AdaptiveTaxEngine.resolve(
      profile,
      levels,
      'item',
      'C',
      111000,
      1800000000000,
      'IDR',
    );
    expect(quote().origin, 'group:item');
    expect(quote().modeOrigin, 'product:item');
    expect(quote().included, 11000);
    levels['product:item'] = const TaxAssignmentEdit(
      replaceRule: true,
      rule: 'outside',
    ).apply(levels['product:item']!);
    expect(quote().rule.kind, TaxKind.outside);
    expect(quote().modeOrigin, 'product:item');
    final clearRule = const TaxAssignmentEdit(replaceRule: true);
    expect(clearRule.apply(levels['product:item']!), (
      rule: null,
      inclusive: true,
    ));
    expect(clearRule.apply(levels['category:C']!), (
      rule: null,
      inclusive: false,
    ));
    levels['product:item'] = clearRule.apply(levels['product:item']!);
    levels['group:item'] = clearRule.apply(levels['group:item']!);
    expect(quote().rule.kind, TaxKind.exempt);
    levels['product:item'] = const TaxAssignmentEdit(
      replaceMode: true,
    ).apply(levels['product:item']!);
    expect(quote().modeOrigin, 'category:C');
    levels['group:item'] = (rule: 'missing', inclusive: null);
    expect(quote, throwsA(invalidTax));
  });

  test('M514 store-local midnight and untouched legacy instants', () {
    final clock = StoreClock();
    for (final (zone, offset) in [
      ('Asia/Jakarta', 7),
      ('Asia/Makassar', 8),
      ('Asia/Jayapura', 9),
      ('Etc/UTC', 0),
    ]) {
      final schedule = TaxSchedule(clock, zone);
      final local = DateTime.utc(2026, 12, 22).millisecondsSinceEpoch;
      final instant = local - offset * Duration.millisecondsPerHour;
      expect(schedule.midnight('2026-12-22'), instant);
      expect(schedule.date(instant - 1), '2026-12-21');
      expect(schedule.date(instant), '2026-12-22');
      expect(schedule.display(instant), endsWith('00:00 · $zone'));
      expect(schedule.midnight('2026-12-22', original: local), local);
      expect(() => schedule.midnight('2026-02-30'), throwsA(anything));
    }
    final midnight = TaxSchedule(clock, 'Asia/Jakarta').midnight('2026-12-22');
    TaxProfile withStart(int start) => TaxProfile(
      rules: [
        TaxRule('rate', 'Custom', TaxKind.custom, 500, until: midnight),
        TaxRule('rate', 'Custom', TaxKind.custom, 700, from: start),
      ],
    );
    expect(
      () => withStart(midnight - 1).validate(midnight, 'IDR'),
      throwsA(invalidTax),
    );
    expect(
      () => withStart(midnight + 1).validate(midnight, 'IDR'),
      throwsA(invalidTax),
    );
  });

  test('M514 rational basis, embedded, added and limits', () {
    final embedded = AdaptiveTaxEngine.calculate(rate, 111000, true);
    expect(embedded.included, 11000);
    expect(embedded.net, 100000);
    expect(embedded.dpp, 91667);
    expect(AdaptiveTaxEngine.calculate(rate, 100000, false).added, 11000);
    expect(
      AdaptiveTaxEngine.calculate(rate, 150000 - 10000 - 5000, false).added,
      14850,
    );
    expect(
      () => AdaptiveTaxEngine.calculate(rate, 9000000000000, false),
      throwsA(invalidTax),
    );
    expect(
      () => AdaptiveTaxEngine.calculate(rate, -1, true),
      throwsA(invalidTax),
    );
    expect(
      () => const TaxRule('a', 'P.P.N.', TaxKind.custom, 1100).validate(),
      throwsA(invalidTax),
    );
  });
  test('M514 precedence, expiry, explicit exemption and PBJT status', () {
    final p = TaxProfile(
      enabled: true,
      pkp: PkpStatus.pkp,
      fallback: 'a',
      admin: 'outside',
    );
    p.rules.addAll([
      rate,
      const TaxRule(
        'b',
        'PBJT',
        TaxKind.pbjt,
        550,
        source: 'Fixture',
        until: 1800000000000,
      ),
      const TaxRule('c', 'Exempt', TaxKind.exempt, 0),
    ]);
    final a = <String, TaxAssignment>{
      'category:C': (rule: 'b', inclusive: false),
      'group:P': (rule: 'c', inclusive: null),
      'product:P': (rule: 'outside', inclusive: true),
    };
    TaxPart part([int at = 1799999999999]) =>
        AdaptiveTaxEngine.resolve(p, a, 'P', 'C', 10000, at, 'IDR');
    expect(part().rule.kind, TaxKind.outside);
    a.remove('product:P');
    expect(part().rule.kind, TaxKind.exempt);
    a.remove('group:P');
    expect(() => part(), throwsA(invalidTax));
    p.local = true;
    expect(part().added, 550);
    expect(() => part(1800000000000), throwsA(invalidTax));
    a.clear();
    expect(part().rule, rate);
    p.rules.add(rate);
    expect(() => p.validate(1799999999999, 'IDR'), throwsA(invalidTax));
  });
  test('M514 expiry at the UTC boundary and changed rule review', () {
    final rules = [
      const TaxRule('x', 'Service', TaxKind.custom, 300, until: 6000),
      const TaxRule('x', 'Service', TaxKind.custom, 700, from: 6000),
    ];
    final profile = TaxProfile(
      enabled: true,
      pkp: PkpStatus.nonPkp,
      fallback: 'x',
      admin: 'x',
      rules: rules,
      revision: 1,
    );
    profile.validate(5000, 'USD');
    TaxQuote at(int ms) => TaxQuote(profile.revision, true, {
      'item': AdaptiveTaxEngine.resolve(
        profile,
        {},
        'item',
        null,
        100,
        ms,
        'USD',
      ),
    });
    expect(at(5999).parts['item']!.included, 3);
    expect(at(6000).parts['item']!.included, 7);
    expect(at(5999).review, isNot(at(6000).review));
  });
  test('M514 small exclusive charge keeps proceeds for its tax correction', () {
    const rule = TaxRule('tiny', 'Local service tax', TaxKind.custom, 10000);
    final quote = AdaptiveTaxEngine.calculate(rule, 1, false);
    expect(quote.added, 1);
    expect(quote.cashDiscountCapacity, 0);
    final row = {
      ...quote.amounts(),
      'rounding': 0,
      'component': 'service',
      'sale_transaction_id': 'fixture',
    };
    final reversal = AdaptiveTaxEngine.correction(row, 0, 1);
    expect(reversal['added'], 1);
    expect(reversal['basis'], 1);
    expect(AdaptiveTaxEngine.correction(row, 1, 0)['added'], 0);
  });
  test(
    'M514 every fresh onboarding preset exposes owner tax with collection off',
    () async {
      final root = await Directory.systemTemp.createTemp('fresh_tax_presets_');
      try {
        for (final preset in StoreProfileTemplate.values) {
          final db = DatabaseCoordinator(
            factory: databaseFactoryFfi,
            databasePath: '${root.path}/${preset.name}.db',
          );
          try {
            final app = AppServices(db);
            final draft = await app.onboarding.load(forWizard: true);
            final ready = await app.onboarding.save(
              OnboardingDraft(
                name: 'Synthetic ${preset.name}',
                profileTemplate: preset,
              ),
              step: 2,
              revision: draft.revision,
            );
            await app.onboarding.finishWithoutPin(ready.revision);
            await app.management.enterLocalOwner();
            final owner = TaxSettings(app.paymentSettings);
            final profile = await owner.load();
            expect(profile.enabled, isFalse);
            expect(profile.revision, 0);
            expect((await owner.preview(profile, {})).affected, 0);
          } finally {
            await db.close();
          }
        }
      } finally {
        await root.delete(recursive: true);
      }
    },
  );

  test(
    'M514 upgrade, active mixed sale, stale quote, idempotency, residual returns, validation',
    () async {
      await m514Fixture(
        Directory.systemTemp,
        (path, schema) => DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: path,
          schemaVersion: schema,
        ),
      );
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
