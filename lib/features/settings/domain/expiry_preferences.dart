import 'package:sqflite/sqflite.dart';

import '../../../core/domain/value_types.dart';

/// Persisted alongside the existing notification preferences. Global tracking
/// controls visibility, while notification delivery honors both switches.
typedef ExpiryPreferences = ({int days, bool reminders});

const expiryWarningOptions = [3, 5, 7, 14, 30];
const defaultExpiryWarningDays = 5;

Future<ExpiryPreferences> expiryPreferencesOn(DatabaseExecutor db) async {
  final row = (await db.query('m5_store', where: 'id=1')).singleOrNull;
  return (
    days: row?['expiry_warning_days'] as int? ?? defaultExpiryWarningDays,
    reminders: row?['expiry_reminders_enabled'] != 0,
  );
}

/// Date arithmetic uses date-only UTC values as calendar labels. The caller
/// gets today from StoreClock in the store zone before applying this window.
String expiryThrough(String today, int days) => DateTime.parse(
  '${today}T00:00:00Z',
).add(Duration(days: days)).toIso8601String().substring(0, 10);

int expiryDaysRemaining(CalendarDate date, String today) => DateTime.parse(
  '${date.iso}T00:00:00Z',
).difference(DateTime.parse('${today}T00:00:00Z')).inDays;
