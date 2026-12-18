import 'dart:math' as math;

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';

const maxLoyaltyPoints = 1000000000;

typedef LoyaltyPointRange = ({int start, int end});

enum LoyaltyCategoryMode { manual, automatic, none }

enum TierPeriod { lifetime, rolling, calendarMonth, calendarYear }

const invalidLoyalty = AppError('m512Invalid');
const unavailableRedemption = AppError('m512RedemptionUnavailable');

/// A version is immutable after activation. The draft's explicit points
/// request uses the active redemption rate; historical earning uses its own rate.
final class PointRules {
  const PointRules({
    this.enabled = false,
    this.step = 10000,
    this.earn = 1,
    this.value = 100,
    this.minimum = 1,
    this.maxPoints,
    this.maxAmount,
    this.maxBasisPoints = 10000,
    this.expiryMonths = 0,
    this.allowPromo = false,
  });
  final bool enabled, allowPromo;
  final int step, earn, value, minimum, maxBasisPoints, expiryMonths;
  final int? maxPoints, maxAmount;

  void validate() {
    if (step <= 0 ||
        step > Money.maxAmountMinor ||
        earn < 1 ||
        earn > maxLoyaltyPoints ||
        value <= 0 ||
        value > Money.maxAmountMinor ||
        minimum < 1 ||
        minimum > maxLoyaltyPoints ||
        (maxPoints != null &&
            (maxPoints! < minimum || maxPoints! > maxLoyaltyPoints)) ||
        (maxAmount != null &&
            (maxAmount! < value || maxAmount! > Money.maxAmountMinor)) ||
        maxBasisPoints < 1 ||
        maxBasisPoints > 10000 ||
        !const [0, 3, 6, 12].contains(expiryMonths)) {
      throw invalidLoyalty;
    }
  }

  int maximum(int eligible, int balance) {
    final fraction =
        (BigInt.from(eligible) *
                BigInt.from(maxBasisPoints) ~/
                BigInt.from(10000))
            .toInt();
    final available = math.min(
      math.min(fraction, maxAmount ?? eligible) ~/ value,
      math.min(balance, maxPoints ?? maxLoyaltyPoints),
    );
    return available < minimum ? 0 : available;
  }

  Map<String, Object?> toJson() => {
    'enabled': enabled,
    'step': step,
    'earn': earn,
    'value': value,
    'minimum': minimum,
    'maxPoints': maxPoints,
    'maxAmount': maxAmount,
    'maxBasisPoints': maxBasisPoints,
    'expiryMonths': expiryMonths,
    'allowPromo': allowPromo,
  };

  factory PointRules.fromJson(Map<String, dynamic> json) => PointRules(
    enabled: json['enabled'] as bool,
    step: json['step'] as int,
    earn: json['earn'] as int,
    value: json['value'] as int,
    minimum: json['minimum'] as int,
    maxPoints: json['maxPoints'] as int?,
    maxAmount: json['maxAmount'] as int?,
    maxBasisPoints: json['maxBasisPoints'] as int,
    expiryMonths: json['expiryMonths'] as int,
    allowPromo: json['allowPromo'] as bool,
  );
}

/// A tier qualifies when every configured threshold is met. The list order
/// determines the highest eligible tier, independently of operational roles.
final class LoyaltyTier {
  const LoyaltyTier(
    this.id,
    this.name, {
    this.spent = 0,
    this.sales = 0,
    this.days = 0,
    this.multiplier = 100,
    this.category,
  });
  final String id, name;
  final int spent, sales, days, multiplier;
  final String? category;

  bool qualifies(TierActivity activity) =>
      activity.spent >= spent &&
      activity.sales >= sales &&
      activity.days >= days;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'spent': spent,
    'sales': sales,
    'days': days,
    'multiplier': multiplier,
    'category': category,
  };
  factory LoyaltyTier.fromJson(Map<String, dynamic> j) => LoyaltyTier(
    j['id'] as String,
    j['name'] as String,
    spent: j['spent'] as int,
    sales: j['sales'] as int,
    days: j['days'] as int,
    multiplier: j['multiplier'] as int,
    category: j['category'] as String?,
  );
}

typedef TierActivity = ({int spent, int sales, int days});

final class TierRules {
  const TierRules({
    this.enabled = false,
    this.period = TierPeriod.rolling,
    this.months = 12,
    this.graceDays = 30,
    this.history = false,
    this.start = 0,
    this.levels = const [],
  });
  final bool enabled, history;
  final TierPeriod period;
  final int months, graceDays, start;
  final List<LoyaltyTier> levels;

  void validate() {
    if (!const [3, 6, 12].contains(months) ||
        graceDays < 0 ||
        graceDays > 365 ||
        start < 0 ||
        levels.length > 30 ||
        (enabled && levels.isEmpty)) {
      throw invalidLoyalty;
    }
    final ids = <String>{}, names = <String>{};
    LoyaltyTier? previous;
    for (final tier in levels) {
      if (!ids.add(tier.id) ||
          tier.id.isEmpty ||
          !names.add(tier.name.trim().toLowerCase()) ||
          tier.name.trim().isEmpty ||
          tier.name.runes.length > 80 ||
          tier.spent < 0 ||
          tier.spent > Money.maxAmountMinor ||
          tier.sales < 0 ||
          tier.sales > maxLoyaltyPoints ||
          tier.days < 0 ||
          tier.days > maxLoyaltyPoints ||
          tier.multiplier < 100 ||
          tier.multiplier > 10000 ||
          (previous != null &&
              (tier.spent < previous.spent ||
                  tier.sales < previous.sales ||
                  tier.days < previous.days ||
                  (tier.spent == previous.spent &&
                      tier.sales == previous.sales &&
                      tier.days == previous.days)))) {
        throw invalidLoyalty;
      }
      previous = tier;
    }
  }

  LoyaltyTier? highest(TierActivity activity) =>
      levels.reversed.where((tier) => tier.qualifies(activity)).firstOrNull;

  Map<String, Object?> toJson() => {
    'enabled': enabled,
    'period': period.name,
    'months': months,
    'graceDays': graceDays,
    'history': history,
    'start': start,
    'levels': levels.map((tier) => tier.toJson()).toList(),
  };

  factory TierRules.fromJson(Map<String, dynamic> j) => TierRules(
    enabled: j['enabled'] as bool,
    period: TierPeriod.values.byName(j['period'] as String),
    months: j['months'] as int,
    graceDays: j['graceDays'] as int,
    history: j['history'] as bool,
    start: j['start'] as int,
    levels: (j['levels'] as List)
        .cast<Map<String, dynamic>>()
        .map(LoyaltyTier.fromJson)
        .toList(),
  );
}

final class LoyaltyProgram {
  const LoyaltyProgram(
    this.revision, {
    this.points = const PointRules(),
    this.tiers = const TierRules(),
  });
  final int revision;
  final PointRules points;
  final TierRules tiers;

  Map<String, Object?> toJson() => {
    'points': points.toJson(),
    'tiers': tiers.toJson(),
  };
  factory LoyaltyProgram.fromJson(int revision, Map<String, dynamic> j) =>
      LoyaltyProgram(
        revision,
        points: PointRules.fromJson(j['points']),
        tiers: TierRules.fromJson(j['tiers']),
      );
}

int earnedPoints(int minor, int step, int rate, int multiplier) {
  if (step == 0 || minor <= 0) return 0;
  final result =
      BigInt.from(minor ~/ step) *
      BigInt.from(rate) *
      BigInt.from(multiplier) ~/
      BigInt.from(100);
  if (result > BigInt.from(maxLoyaltyPoints)) throw invalidLoyalty;
  return result.toInt();
}
