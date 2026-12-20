import '../../../core/domain/value_types.dart';
import '../../../core/time/store_clock.dart';

/// The editor owns calendar dates. Persistence keeps exact UTC instants.
class TaxSchedule {
  const TaxSchedule(this.clock, this.zone);
  final StoreClock clock;
  final String zone;

  String date(int instant) => clock.dateAt(instant, zone).iso;
  String display(int instant) => '${clock.displayTime(instant, zone)} · $zone';

  /// An unchanged date on a legacy window preserves its original instant,
  /// even if the previous editor saved it at UTC midnight.
  int midnight(String input, {int? original}) {
    final day = CalendarDate(input.trim());
    if (original != null && date(original) == day.iso) return original;
    final instant = clock.dayStart(day, zone).milliseconds;
    if (date(instant) != day.iso) {
      throw FormatException('taxInvalidLocalDate', input);
    }
    return instant;
  }
}
