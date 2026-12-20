import 'dart:convert';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';

const invalidTax = AppError('taxReviewRequired');

enum TaxKind { ppn, fullPpn, pbjt, custom, zero, exempt, notCollected, outside }

enum PkpStatus { unknown, nonPkp, pkp }

typedef TaxAssignment = ({String? rule, bool? inclusive});
typedef TaxRow = Map<String, Object?>;
typedef TaxSelection = ({
  String? rule,
  bool inclusive,
  String ruleOrigin,
  String modeOrigin,
});

/// One immutable window of a named tax group. Instants use epoch milliseconds.
class TaxRule {
  const TaxRule(
    this.id,
    this.label,
    this.kind,
    this.bps, {
    this.from = 0,
    this.until,
    this.numerator = 1,
    this.denominator = 1,
    this.source = '',
  });
  final String id, label, source;
  final TaxKind kind;
  final int bps, numerator, denominator, from;
  final int? until;
  bool get national => kind == TaxKind.ppn || kind == TaxKind.fullPpn;
  bool get statutory => national || kind == TaxKind.pbjt;
  bool applies(int at) => at >= from && (until == null || at < until!);
  String get effective {
    final n = bps * numerator, d = 100 * denominator, g = n.gcd(d);
    return d == g ? ' ${n ~/ g}%' : ' ${n ~/ g}/${d ~/ g}%';
  }

  void validate() {
    if (id.isEmpty ||
        label.trim().isEmpty ||
        label.length > 48 ||
        source.length > 240 ||
        RegExp(r'[\x00-\x1f\u202a-\u202e]').hasMatch(label) ||
        from < 0 ||
        (until != null && until! <= from) ||
        bps < 0 ||
        bps > 10000 ||
        numerator <= 0 ||
        numerator > denominator ||
        denominator > 10000 ||
        (kind.index < TaxKind.zero.index) != (bps > 0) ||
        (national &&
            (bps != 1200 ||
                label != 'PPN' ||
                from <
                    (kind == TaxKind.fullPpn
                        ? 1738368000000
                        : 1735689600000))) ||
        (kind == TaxKind.ppn
            ? numerator != 11 || denominator != 12
            : kind != TaxKind.custom && (numerator != 1 || denominator != 1)) ||
        (kind == TaxKind.pbjt &&
            (label != 'PBJT' || source.trim().isEmpty || bps > 1000)) ||
        (!statutory &&
            RegExp(
              'ppn|pbjt|vat|gst|pph|pajakpertambahannilai|fakturpajak|pajakbarangdanjasa',
            ).hasMatch(label.toLowerCase().replaceAll(RegExp('[^a-z]'), '')))) {
      throw invalidTax;
    }
  }

  TaxRow toJson() => {
    'id': id,
    'label': label,
    'kind': kind.name,
    'bps': bps,
    'n': numerator,
    'd': denominator,
    'from': from,
    'until': until,
    'source': source,
  };
  factory TaxRule.read(TaxRow r) => TaxRule(
    r['id'] as String,
    r['label'] as String,
    TaxKind.values.byName(r['kind'] as String),
    r['bps'] as int,
    from: r['from'] as int,
    until: r['until'] as int?,
    numerator: r['n'] as int,
    denominator: r['d'] as int,
    source: r['source'] as String,
  );
}

/// Editing creates a new whole profile. Archived groups remain in earlier
/// revisions. No fallback is allowed when a selected window is unavailable.
class TaxProfile {
  TaxProfile({
    this.revision = 0,
    this.enabled = false,
    this.pkp = PkpStatus.unknown,
    this.local = false,
    this.inclusive = true,
    this.fallback,
    this.admin,
    this.adminInclusive = true,
    this.detailed = true,
    List<TaxRule>? rules,
  }) : rules =
           rules ?? [const TaxRule('outside', 'Non-tax', TaxKind.outside, 0)];
  final int revision;
  bool enabled, local, inclusive, adminInclusive, detailed;
  PkpStatus pkp;
  String? fallback, admin;
  final List<TaxRule> rules;
  TaxRow toJson() => {
    'version': 1,
    'enabled': enabled,
    'pkp': pkp.name,
    'local': local,
    'inclusive': inclusive,
    'fallback': fallback,
    'admin': admin,
    'adminInclusive': adminInclusive,
    'detailed': detailed,
    'rules': rules,
  };
  factory TaxProfile.read(int revision, String definition) {
    final r = jsonDecode(definition) as TaxRow;
    if (r['version'] != 1) throw invalidTax;
    return TaxProfile(
      revision: revision,
      enabled: r['enabled'] as bool,
      pkp: PkpStatus.values.byName(r['pkp'] as String),
      local: r['local'] as bool,
      inclusive: r['inclusive'] as bool,
      fallback: r['fallback'] as String?,
      admin: r['admin'] as String?,
      adminInclusive: r['adminInclusive'] as bool,
      detailed: r['detailed'] as bool,
      rules: [
        for (final rule in r['rules'] as List) TaxRule.read(rule as TaxRow),
      ],
    );
  }
  TaxRule rule(String? id, int at, String code) {
    final r = rules.where((e) => e.id == id && e.applies(at)).firstOrNull;
    if (r == null ||
        r.national && pkp != PkpStatus.pkp ||
        r.kind == TaxKind.pbjt && !local ||
        r.statutory && code != 'IDR') {
      throw invalidTax;
    }
    return r;
  }

  void validate(int at, String code) {
    final ends = <String, int?>{};
    for (final r in rules.toList()..sort((a, b) => a.from.compareTo(b.from))) {
      r.validate();
      if (ends.containsKey(r.id) && ends[r.id] != r.from) throw invalidTax;
      ends[r.id] = r.until;
    }
    if (enabled) {
      if (pkp == PkpStatus.unknown) throw invalidTax;
      rule(fallback, at, code);
      rule(admin, at, code);
      for (final r in rules.where((r) => r.until == null || r.until! > at)) {
        rule(r.id, r.from, code);
      }
    }
  }
}

class TaxPart {
  const TaxPart(
    this.rule,
    this.origin,
    this.inclusive,
    this.basis,
    this.dpp,
    this.included,
    this.added, {
    String? modeOrigin,
  }) : modeOrigin = modeOrigin ?? origin;
  final TaxRule rule;
  final String origin, modeOrigin;
  final bool inclusive;
  final int basis, dpp, included, added;
  int get net => basis - included;

  /// Retain a unit of proceeds to carry an exclusive tax residual on return.
  int get cashDiscountCapacity => net - (added > 0 ? 1 : 0);
  TaxRow facts(bool detailed) => {
    'rule': rule,
    'origin': origin,
    'inclusive': inclusive,
    'policy': 'component-half-up-v1',
    'detail': detailed,
    // Absent on +59 and whenever both origins agree. Historical facts retain
    // their original byte representation and are never resolved again.
    if (modeOrigin != origin) 'modeOrigin': modeOrigin,
  };
  TaxRow amounts() => {
    'basis': basis,
    'dpp': dpp,
    'included': included,
    'added': added,
  };
}

class TaxQuote {
  TaxQuote(this.revision, this.detailed, this.parts);
  final int revision;
  final bool detailed;
  final Map<String, TaxPart> parts;
  int get added => parts.values.fold(0, (a, b) => a + b.added);
  int get cashDiscountCapacity =>
      parts.values.fold(0, (total, part) => total + part.cashDiscountCapacity);
  int get embeddedMerchandise => parts.entries.fold(
    0,
    (a, b) => a + (b.key == 'admin' ? 0 : b.value.included),
  );
  late final String review = jsonEncode([
    revision,
    for (final k in parts.keys.toList()..sort())
      [
        k,
        parts[k]!.rule.id,
        parts[k]!.rule.from,
        parts[k]!.inclusive,
        parts[k]!.basis,
        parts[k]!.origin,
        if (parts[k]!.modeOrigin != parts[k]!.origin) parts[k]!.modeOrigin,
      ],
  ]);
}

abstract final class AdaptiveTaxEngine {
  static int halfUp(int value, int n, int d) {
    if (value < 0 || value > Money.maxAmountMinor || n < 0 || d <= 0) {
      throw invalidTax;
    }
    return ((BigInt.from(value) * BigInt.from(n) + BigInt.from(d ~/ 2)) ~/
            BigInt.from(d))
        .toInt();
  }

  static TaxPart calculate(
    TaxRule r,
    int basis,
    bool inclusive, {
    String origin = 'store',
    String? modeOrigin,
  }) {
    r.validate();
    final n = r.bps * r.numerator, d = 10000 * r.denominator;
    final tax = halfUp(basis, n, inclusive ? d + n : d);
    final net = inclusive ? basis - tax : basis;
    if (net + tax > Money.maxAmountMinor) throw invalidTax;
    return TaxPart(
      r,
      origin,
      inclusive,
      basis,
      r.bps == 0 && r.kind != TaxKind.zero
          ? 0
          : halfUp(net, r.numerator, r.denominator),
      inclusive ? tax : 0,
      inclusive ? 0 : tax,
      modeOrigin: modeOrigin,
    );
  }

  static TaxPart resolve(
    TaxProfile profile,
    Map<String, TaxAssignment> assignments,
    String sku,
    String? category,
    int basis,
    int at,
    String code,
  ) {
    final resolved = selection(profile, assignments, sku, category);
    return calculate(
      profile.rule(resolved.rule, at, code),
      basis,
      resolved.inclusive,
      origin: resolved.ruleOrigin,
      modeOrigin: resolved.modeOrigin,
    );
  }

  /// A mode-only assignment participates independently from rule selection.
  static TaxSelection selection(
    TaxProfile profile,
    Map<String, TaxAssignment> assignments,
    String sku,
    String? category, {
    bool includeProduct = true,
  }) {
    if (sku == 'admin') {
      return (
        rule: profile.admin,
        inclusive: profile.adminInclusive,
        ruleOrigin: 'admin',
        modeOrigin: 'admin',
      );
    }
    final keys = [
      if (includeProduct) 'product:$sku',
      if (sku.isNotEmpty) 'group:$sku',
      if (category != null) 'category:$category',
    ];
    final rule = keys.where((k) => assignments[k]?.rule != null).firstOrNull;
    final mode = keys
        .where((k) => assignments[k]?.inclusive != null)
        .firstOrNull;
    return (
      rule: assignments[rule]?.rule ?? profile.fallback,
      inclusive: assignments[mode]?.inclusive ?? profile.inclusive,
      ruleOrigin: rule ?? 'store',
      modeOrigin: mode ?? 'store',
    );
  }

  /// Use cumulative actual unit proceeds, so an expensive pack and a free
  /// unit never share equal tax. The last eligible return absorbs residues.
  static TaxRow correction(TaxRow row, int previous, int amount) {
    int get(String name) => row[name] as int;
    final total = get('basis') - get('rounding');
    if (previous < 0 || amount < 0 || previous + amount > total) {
      throw invalidTax;
    }
    int share(String name) => total == 0
        ? 0
        : halfUp(get(name), previous + amount, total) -
              halfUp(get(name), previous, total);
    final rounding = share('rounding');
    return {
      'component': row['component'],
      'sale_transaction_id': row['sale_transaction_id'],
      'basis': amount + rounding,
      'dpp': share('dpp'),
      'included': share('included'),
      'added': share('added'),
      'rounding': rounding,
    };
  }
}
