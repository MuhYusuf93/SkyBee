import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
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
