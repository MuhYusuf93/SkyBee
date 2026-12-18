import 'dart:convert';

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';

enum PaymentKind { cash, transfer, qris, debitCard, creditCard, wallet, other }

const invalidPaymentRule = AppError('m513Invalid');
const paymentChanged = AppError('m513Changed');

/// Rates are parts per million of the full payment. Bands are inclusive
/// upper bounds, in ascending order, with one final unbounded band.
final class ProcessingBand {
  const ProcessingBand({this.through, this.rate = 0, this.fixed = 0});
  final int? through;
  final int rate, fixed;

  List<Object?> toJson() => [through, rate, fixed];
}

final class ProcessingRule {
  ProcessingRule(Iterable<ProcessingBand> bands, {this.template})
    : bands = List.unmodifiable(bands) {
    if (this.bands.isEmpty || this.bands.length > 20) throw invalidPaymentRule;
    var prior = 0;
    for (final (i, band) in this.bands.indexed) {
      final end = band.through;
      if ((end == null) != (i == this.bands.length - 1) ||
          (end != null && (end <= prior || end > Money.maxAmountMinor)) ||
          band.rate < 0 ||
          band.rate > 1000000 ||
          band.fixed < 0 ||
          band.fixed > Money.maxAmountMinor) {
        throw invalidPaymentRule;
      }
      if (end != null) prior = end;
    }
    if (template != null) {
      final micro = template == 'bi-qris-2026-10-01-umi';
      if ((!micro && template != 'bi-qris-2026-10-01-regular') ||
          this.bands.length != 2 ||
          this.bands[0].through != (micro ? 500000 : 100000) ||
          this.bands[0].rate != 0 ||
          this.bands[0].fixed != 0 ||
          this.bands[1].fixed != 0 ||
          this.bands[1].rate != (micro ? 3000 : 7000)) {
        throw invalidPaymentRule;
      }
    }
  }

  factory ProcessingRule.qrisTemplate({required bool micro}) => ProcessingRule([
    ProcessingBand(through: micro ? 500000 : 100000),
    ProcessingBand(rate: micro ? 3000 : 7000),
  ], template: micro ? 'bi-qris-2026-10-01-umi' : 'bi-qris-2026-10-01-regular');

  static const templateSource =
      'https://www.bi.go.id/id/publikasi/ruang-media/news-release/Pages/sp_2815926.aspx';
  static const templateEffective = '2026-10-01';

  final List<ProcessingBand> bands;
  final String? template;
  bool get explicitlyFree =>
      bands.length == 1 && bands.single.fixed == 0 && bands.single.rate == 0;

  /// Half-up once per actual payment, in the currency's minor unit.
  int estimate(Money amount) {
    if (amount.amountMinor <= 0 ||
        (template != null && amount.currencyCode != 'IDR')) {
      throw invalidPaymentRule;
    }
    final band = bands.firstWhere(
      (b) => b.through == null || amount.amountMinor <= b.through!,
    );
    final fee = roundedRate(amount.amountMinor, band.rate) + band.fixed;
    if (fee > amount.amountMinor) throw invalidPaymentRule;
    return fee;
  }

  String encode() => jsonEncode({
    'bands': [for (final band in bands) band.toJson()],
    if (template != null) 'template': template,
  });

  static ProcessingRule? decode(String? value) {
    if (value == null) return null;
    final data = jsonDecode(value) as Map<String, dynamic>;
    return ProcessingRule([
      for (final band in data['bands'] as List)
        ProcessingBand(
          through: band[0] as int?,
          rate: band[1] as int,
          fixed: band[2] as int,
        ),
    ], template: data['template'] as String?);
  }
}

int roundedRate(int amount, int rate) =>
    ((BigInt.from(amount) * BigInt.from(rate) + BigInt.from(500000)) ~/
            BigInt.from(1000000))
        .toInt();

final class PaymentInstrument {
  const PaymentInstrument({
    required this.id,
    required this.kind,
    required this.name,
    this.revision = 0,
    this.active = true,
    this.order = 0,
    this.icon = 'default',
    this.destination = '',
    this.notes = '',
    this.rule,
  });

  static const cash = PaymentInstrument(
    id: 'cash',
    kind: PaymentKind.cash,
    name: 'Tunai',
  );
  static const qris = PaymentInstrument(
    id: 'qris',
    kind: PaymentKind.qris,
    name: 'QRIS',
  );
  static const transfer = PaymentInstrument(
    id: 'transfer',
    kind: PaymentKind.transfer,
    name: 'Transfer',
    order: 1,
  );
  static const builtIns = [cash, qris, transfer];
  static const icons = ['default', 'bank', 'card', 'wallet', 'qr'];

  final String id, name, icon, destination, notes;
  final PaymentKind kind;
  final bool active;
  final int revision, order;
  final ProcessingRule? rule;
  bool get builtIn => id == cash.id || id == qris.id || id == transfer.id;
  String? get labelKey => switch (id) {
    'cash' => 'm56CashOnly',
    'qris' => 'm54PayQris',
    'transfer' => 'm54PayTransfer',
    _ => null,
  };
}

/// An independently confirmed tender under the existing checkout collection.
/// A repayment can have multiple receivable allocations under one event.
final class PaymentEvent {
  const PaymentEvent(this.instrument, this.amount, this.fee);
  final PaymentInstrument instrument;
  final Money amount;
  final int? fee;
  int? get net => fee == null ? null : amount.amountMinor - fee!;
}

enum AdminScope { all, selected }

/// Basis is eligible merchandise after promotions and before redemption.
final class AdminRule {
  AdminRule({
    required this.revision,
    required this.enabled,
    required this.label,
    required this.currency,
    this.fixed = 0,
    this.rate = 0,
    this.minimum = 0,
    this.maximum,
    this.scope = AdminScope.all,
    Set<String> products = const {},
    Set<String> categories = const {},
  }) : products = Set.unmodifiable(products),
       categories = Set.unmodifiable(categories) {
    validatePaymentLabel(label);
    if (RegExp(
      r'\b(mdr|qris|merchant discount rate|processing fee)\b',
      caseSensitive: false,
    ).hasMatch(label)) {
      throw invalidPaymentRule;
    }
    if (revision < 0 ||
        (fixed > 0) == (rate > 0) ||
        rate < 0 ||
        rate > 1000000 ||
        [
          fixed,
          minimum,
          maximum ?? 0,
        ].any((value) => value < 0 || value > Money.maxAmountMinor) ||
        (maximum != null && maximum! <= 0) ||
        (scope == AdminScope.selected &&
            this.products.isEmpty &&
            this.categories.isEmpty) ||
        this.products.length + this.categories.length > 200) {
      throw invalidPaymentRule;
    }
  }

  final int revision, fixed, rate, minimum;
  final int? maximum;
  final bool enabled;
  final String label;
  final CurrencyPolicy currency;
  final AdminScope scope;
  final Set<String> products, categories;

  AdminCharge? charge(Map<String, int> eligible) {
    if (!enabled || eligible.isEmpty) return null;
    final basis = eligible.values.fold(0, (a, b) => a + b);
    if (basis <= 0 || basis < minimum) return null;
    final value = fixed > 0 ? fixed : roundedRate(basis, rate);
    final amount = maximum != null && value > maximum! ? maximum! : value;
    return amount == 0 ? null : AdminCharge(this, basis, amount, eligible);
  }

  String encode() => jsonEncode({
    'enabled': enabled,
    'label': label,
    'currency': currency.code,
    'fixed': fixed,
    'rate': rate,
    'minimum': minimum,
    'maximum': maximum,
    'scope': scope.name,
    'products': products.toList()..sort(),
    'categories': categories.toList()..sort(),
  });

  factory AdminRule.decode(int revision, String value) {
    final data = jsonDecode(value) as Map<String, dynamic>;
    return AdminRule(
      revision: revision,
      enabled: data['enabled'] as bool,
      label: data['label'] as String,
      currency: CurrencyPolicy.forCode(data['currency'] as String),
      fixed: data['fixed'] as int,
      rate: data['rate'] as int,
      minimum: data['minimum'] as int,
      maximum: data['maximum'] as int?,
      scope: AdminScope.values.byName(data['scope'] as String),
      products: Set<String>.from(data['products'] as List),
      categories: Set<String>.from(data['categories'] as List),
    );
  }
}

final class AdminCharge {
  AdminCharge(this.rule, this.basis, this.amount, Map<String, int> eligible)
    : eligible = Map.unmodifiable(eligible);
  final AdminRule rule;
  final int basis, amount;
  final Map<String, int> eligible;

  String get review => jsonEncode([rule.revision, basis, amount, eligible]);
}

void validatePaymentLabel(String name) {
  if (name.trim() != name ||
      name.isEmpty ||
      name.runes.length > 64 ||
      RegExp(
        r'[\x00-\x1f\x7f-\x9f\u200b-\u200f\u202a-\u202e\u2066-\u2069\ufeff]',
      ).hasMatch(name)) {
    throw invalidPaymentRule;
  }
}
