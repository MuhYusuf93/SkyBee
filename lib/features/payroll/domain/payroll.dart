import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';

enum PayrollRateBasis { monthly, daily, hourly, shift, commission }

enum PayrollFrequency { daily, weekly, fortnightly, monthly, custom }

enum PayrollSource { manual, attendance }

enum PayrollProration { review, calendar, agreedDays, manual }

enum PayrollLineKind { income, deduction }

/// Quantities and percentages use localized input with an exact decimal scale.
int parsePayrollDecimal(String value, int scale, String separator) {
  final parts = value.split(separator);
  if (parts.length > 2 ||
      !RegExp(r'^\d{1,13}$').hasMatch(parts.first) ||
      (parts.length == 2 &&
          (parts.last.length > scale ||
              !RegExp(r'^\d+$').hasMatch(parts.last)))) {
    throw const FormatException('Invalid payroll quantity');
  }
  final digits =
      parts.first + (parts.length == 2 ? parts.last : '').padRight(scale, '0');
  final amount = BigInt.parse(digits);
  if (amount > BigInt.from(payrollLimit)) invalidPayroll();
  return amount.toInt();
}

/// Formats stored payroll quantities without rounding through a floating point.
String formatPayrollDecimal(int units, int scale, String separator) {
  final digits = '$units'.padLeft(scale + 1, '0');
  final point = digits.length - scale;
  final fraction = digits.substring(point).replaceFirst(RegExp(r'0+$'), '');
  final whole = digits.substring(0, point);
  return fraction.isEmpty ? whole : '$whole$separator$fraction';
}

enum PayrollBasis {
  fixed,
  days,
  hours,
  shifts,
  basePercent,
  salesPercent,
  manual,
}

const payrollQuantityBases = {
  PayrollBasis.days,
  PayrollBasis.hours,
  PayrollBasis.shifts,
};

/// Agreed work days are needed only for a partial monthly salary calculation.
bool payrollRateUsesUnits(PayrollRate terms, CalendarDate first, int days) {
  if (const {
    PayrollRateBasis.daily,
    PayrollRateBasis.hourly,
    PayrollRateBasis.shift,
  }.contains(terms.basis)) {
    return true;
  }
  if (terms.basis != PayrollRateBasis.monthly ||
      terms.proration != PayrollProration.agreedDays) {
    return false;
  }
  final start = DateTime.parse('${first.iso}T00:00:00Z');
  return days != DateTime.utc(start.year, start.month + 1, 0).day;
}

enum PayrollState { draft, finalized, cancelled, reversed, adjusted }

enum PayrollPaymentState { unpaid, partial, paid, overpaid }

enum PayrollMethod { cash, transfer, other }

enum PayrollAdvanceKind { advance, salaryAdvance }

/// Day pay with recorded work uses half a day for a valid half-day leave.
/// Leave credit is included only under the explicit pay-period policy.
int payrollAttendanceDayUnits({
  required bool worked,
  required bool halfDayLeave,
  required int paidLeaveUnits,
}) {
  final actual = worked ? (halfDayLeave ? 500 : 1000) : 0;
  final total = actual + paidLeaveUnits;
  return total > 1000 ? 1000 : total;
}

const payrollLimit = 9000000000000;

Never invalidPayroll() => throw const AppError('payrollInvalid');

int payrollAmount(int value) {
  if (value < 0 || value > payrollLimit) invalidPayroll();
  return value;
}

String payrollText(String value, {int max = 200, bool optional = false}) {
  final text = value.trim();
  if ((!optional && text.isEmpty) || text.length > max) invalidPayroll();
  return text;
}

/// Round positive rational amounts once to the nearest minor unit, ties up.
/// BigInt keeps intermediate multiplication exact on Dart VM and Web.
int payrollMultiply(int rate, int numerator, int denominator) {
  payrollAmount(rate);
  payrollAmount(numerator);
  if (denominator < 1 || denominator > payrollLimit) invalidPayroll();
  final divisor = BigInt.from(denominator);
  final rounded =
      (BigInt.from(rate) * BigInt.from(numerator) + divisor ~/ BigInt.two) ~/
      divisor;
  if (rounded > BigInt.from(payrollLimit)) invalidPayroll();
  return rounded.toInt();
}

final class PayrollPeriod {
  PayrollPeriod({
    required this.first,
    required this.last,
    required this.frequency,
    required this.source,
    this.paidLeaveDays = false,
  }) {
    final count = days;
    final firstDate = DateTime.parse('${first.iso}T00:00:00Z');
    final lastDate = DateTime.parse('${last.iso}T00:00:00Z');
    if ((paidLeaveDays && source != PayrollSource.attendance) ||
        count < 1 ||
        count > 366 ||
        !switch (frequency) {
          PayrollFrequency.daily => count == 1,
          PayrollFrequency.weekly => count == 7,
          PayrollFrequency.fortnightly => count == 14,
          PayrollFrequency.monthly =>
            firstDate.day == 1 &&
                firstDate.month == lastDate.month &&
                lastDate.add(const Duration(days: 1)).day == 1,
          PayrollFrequency.custom => true,
        }) {
      invalidPayroll();
    }
  }

  final CalendarDate first, last;
  final PayrollFrequency frequency;
  final PayrollSource source;
  final bool paidLeaveDays;
  int get days =>
      DateTime.parse(
        '${last.iso}T00:00:00Z',
      ).difference(DateTime.parse('${first.iso}T00:00:00Z')).inDays +
      1;
}

final class PayrollRate {
  const PayrollRate(this.basis, this.amount, this.proration, {this.agreedDays});
  final PayrollRateBasis basis;
  final int amount;
  final PayrollProration proration;
  final int? agreedDays;

  factory PayrollRate.fromJson(Map<String, Object?> json) => PayrollRate(
    PayrollRateBasis.values.byName(json['basis'] as String),
    json['amount'] as int,
    PayrollProration.values.byName(json['proration'] as String),
    agreedDays: json['agreedDays'] as int?,
  )..validate();

  Map<String, Object?> toJson() => {
    'basis': basis.name,
    'amount': amount,
    'proration': proration.name,
    'agreedDays': agreedDays,
  };

  void validate() {
    payrollAmount(amount);
    if ((basis == PayrollRateBasis.commission) != (amount == 0) ||
        (proration == PayrollProration.agreedDays
            ? agreedDays == null || agreedDays! < 1 || agreedDays! > 31
            : agreedDays != null)) {
      invalidPayroll();
    }
  }
}

/// Each line keeps the full arithmetic and a reference with its source context.
/// Hours use milliseconds, day fractions use thousandths, percents use bps.
final class PayrollLine {
  PayrollLine({
    required this.label,
    required this.kind,
    required this.rate,
    required this.numerator,
    required this.denominator,
    required this.source,
  }) : amount = payrollMultiply(rate, numerator, denominator) {
    payrollText(label, max: 120);
    payrollText(source, max: 400);
  }

  final String label, source;
  final PayrollLineKind kind;
  final int rate, numerator, denominator, amount;

  factory PayrollLine.fromJson(Map<String, Object?> json) {
    final line = PayrollLine(
      label: json['label'] as String,
      kind: PayrollLineKind.values.byName(json['kind'] as String),
      rate: json['rate'] as int,
      numerator: json['numerator'] as int,
      denominator: json['denominator'] as int,
      source: json['source'] as String,
    );
    if (line.amount != json['amount']) invalidPayroll();
    return line;
  }

  Map<String, Object?> toJson() => {
    'label': label,
    'kind': kind.name,
    'rate': rate,
    'numerator': numerator,
    'denominator': denominator,
    'source': source,
    'amount': amount,
  };
}

/// Replace one deduction without inventing an income line or rewriting history.
List<PayrollLine> payrollCorrectAllocationLines(
  List<PayrollLine> lines,
  String advance,
  int before,
  int amount,
) {
  final key = 'advance:$advance';
  final original = lines.where((line) => line.source == key).singleOrNull;
  if (original == null ||
      original.kind != PayrollLineKind.deduction ||
      original.amount != before) {
    invalidPayroll();
  }
  return [
    for (final line in lines)
      if (line == original)
        PayrollLine(
          label: line.label,
          kind: line.kind,
          rate: amount,
          numerator: 1,
          denominator: 1,
          source: key,
        )
      else
        line,
  ];
}

final class PayrollTotals {
  PayrollTotals(Iterable<PayrollLine> lines) {
    for (final line in lines) {
      if (line.kind == PayrollLineKind.income) {
        gross = payrollAmount(gross + line.amount);
      } else {
        deductions = payrollAmount(deductions + line.amount);
      }
    }
  }
  int gross = 0, deductions = 0;
  int get net => gross - deductions;
}

final class PayrollComponent {
  const PayrollComponent(
    this.name,
    this.kind,
    this.basis,
    this.rate, {
    required this.recurring,
  });
  final String name;
  final PayrollLineKind kind;
  final PayrollBasis basis;
  final int rate;
  final bool recurring;

  factory PayrollComponent.fromJson(Map<String, Object?> json) =>
      PayrollComponent(
        json['name'] as String,
        PayrollLineKind.values.byName(json['kind'] as String),
        PayrollBasis.values.byName(json['basis'] as String),
        json['rate'] as int,
        recurring: json['recurring'] as bool,
      )..validate();

  Map<String, Object?> toJson() => {
    'name': name,
    'kind': kind.name,
    'basis': basis.name,
    'rate': rate,
    'recurring': recurring,
  };

  void validate() {
    payrollText(name, max: 120);
    payrollAmount(rate);
    if ((basis == PayrollBasis.basePercent ||
            basis == PayrollBasis.salesPercent) &&
        rate > 10000) {
      invalidPayroll();
    }
    if (basis == PayrollBasis.manual && rate != 0) invalidPayroll();
  }

  PayrollLine calculate(
    PayrollUnits units,
    int base,
    int? manual,
    String source,
  ) {
    validate();
    final (value, quantity, divisor) = switch (basis) {
      PayrollBasis.fixed => (rate, 1, 1),
      PayrollBasis.days => (rate, units.dayThousandths, 1000),
      PayrollBasis.hours => (rate, units.milliseconds, 3600000),
      PayrollBasis.shifts => (rate, units.shifts, 1),
      PayrollBasis.basePercent => (base, rate, 10000),
      PayrollBasis.salesPercent => (manual ?? invalidPayroll(), rate, 10000),
      PayrollBasis.manual => (manual ?? invalidPayroll(), 1, 1),
    };
    if (manual != null &&
        basis != PayrollBasis.manual &&
        basis != PayrollBasis.salesPercent) {
      invalidPayroll();
    }
    return PayrollLine(
      label: name,
      kind: kind,
      rate: value,
      numerator: quantity,
      denominator: divisor,
      source: source,
    );
  }
}

final class PayrollUnits {
  const PayrollUnits({
    this.dayThousandths = 0,
    this.milliseconds = 0,
    this.shifts = 0,
  });
  final int dayThousandths, milliseconds, shifts;
  PayrollUnits operator +(PayrollUnits other) => PayrollUnits(
    dayThousandths: dayThousandths + other.dayThousandths,
    milliseconds: milliseconds + other.milliseconds,
    shifts: shifts + other.shifts,
  );
  Map<String, Object?> toJson() => {
    'days': dayThousandths,
    'milliseconds': milliseconds,
    'shifts': shifts,
  };
  factory PayrollUnits.fromJson(Map<String, Object?> json) => PayrollUnits(
    dayThousandths: json['days'] as int,
    milliseconds: json['milliseconds'] as int,
    shifts: json['shifts'] as int,
  );
  void validateDay() {
    if (dayThousandths < 0 ||
        dayThousandths > 1000 ||
        milliseconds < 0 ||
        milliseconds > 24 * 3600000 ||
        shifts < 0 ||
        shifts > 48) {
      invalidPayroll();
    }
  }
}
