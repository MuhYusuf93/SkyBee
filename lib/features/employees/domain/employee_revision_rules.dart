import '../../../core/domain/value_types.dart';
import 'employee.dart';

/// Checks the adjacent facts written by the employee service and replays
/// those same rules on an authenticated archive. V85's first-edit convention
/// remains readable because the original revisions cannot be rewritten.
final class EmployeeRevisionRules {
  static const profileFields = [
    'code',
    'name',
    'name_key',
    'phone',
    'job',
    'work_type',
    'notes',
  ];

  static bool validTransition(
    Map<String, Object?>? previous,
    Map<String, Object?> row,
    EmployeeAction action,
    String? reason,
  ) {
    final start = row['starts_on'] as String;
    final end = row['ends_on'] as String?;
    final effective = row['effective_on'] as String;
    if (!validPeriod(start, end) || !_calendar(effective)) return false;
    if (previous == null) {
      return action == EmployeeAction.created &&
          row['revision'] == 1 &&
          row['period'] == 1 &&
          row['status'] == 'active' &&
          end == null &&
          row['archived'] == 0 &&
          row['account'] == null &&
          effective == start;
    }
    final oldStatus = previous['status'];
    final status = row['status'];
    final oldEnd = previous['ends_on'] as String?;
    final archiveChanged = previous['archived'] != row['archived'];
    final startChanged = previous['starts_on'] != start;
    final endChanged = oldEnd != end;
    final legacyFirstCorrection =
        previous['revision'] == 1 &&
        action == EmployeeAction.edited &&
        startChanged;
    final previousDay = previous['effective_on'] as String;
    if (row['revision'] != (previous['revision'] as int) + 1 ||
        (effective.compareTo(previousDay) < 0 && !legacyFirstCorrection) ||
        (effective.compareTo(start) < 0 && !legacyFirstCorrection) ||
        ((action != EmployeeAction.edited || startChanged) &&
            (reason == null || reason.trim().isEmpty))) {
      return false;
    }
    if (action == EmployeeAction.rehire) {
      return oldStatus == 'ended' &&
          status == 'active' &&
          oldEnd != null &&
          row['period'] == (previous['period'] as int) + 1 &&
          validPeriod(start, end, previousEnd: oldEnd) &&
          effective == start &&
          row['archived'] == 0 &&
          row['account'] == null &&
          end == null &&
          profileFields.every((key) => row[key] == previous[key]);
    }
    if (row['period'] != previous['period'] ||
        (oldStatus == 'ended' && status != 'ended')) {
      return false;
    }

    final sameLifecycle = status == oldStatus && !endChanged && !archiveChanged;
    final account = row['account'];
    final oldAccount = previous['account'];
    if (action == EmployeeAction.edited) {
      return sameLifecycle && account == oldAccount;
    }
    if (startChanged || profileFields.any((key) => row[key] != previous[key])) {
      return false;
    }
    return switch (action) {
      EmployeeAction.link =>
        sameLifecycle &&
            status == 'active' &&
            row['archived'] == 0 &&
            oldAccount == null &&
            account == 'owner',
      EmployeeAction.unlink =>
        sameLifecycle &&
            status == 'active' &&
            oldAccount == 'owner' &&
            account == null,
      EmployeeAction.archive || EmployeeAction.status =>
        (action == EmployeeAction.archive
                ? archiveChanged
                : !archiveChanged && !sameLifecycle) &&
            !(previous['archived'] == 1 &&
                row['archived'] == 1 &&
                status != oldStatus) &&
            (status == 'active'
                ? row['archived'] == 0 && account == oldAccount
                : account == null) &&
            (status != 'ended' || oldStatus == 'ended' || effective == end),
      _ => false,
    };
  }

  /// The end date is the first ended day. Rehire must start strictly after it.
  static bool validPeriod(String start, String? end, {String? previousEnd}) =>
      _calendar(start) &&
      (end == null || (_calendar(end) && end.compareTo(start) >= 0)) &&
      (previousEnd == null || start.compareTo(previousEnd) > 0);

  static bool _calendar(String value) {
    try {
      CalendarDate(value);
      return true;
    } on FormatException {
      return false;
    }
  }
}
