import 'package:sqflite/sqflite.dart';

import '../../../core/time/store_clock.dart';

/// Resolve a documented agreement share against recorded profile history.
/// An intra-day archival or role change is ambiguous for that local day.
Future<({int revision, String changedDay})?> investorHistoricalRight(
  DatabaseExecutor db, {
  required String agreement,
  required String participant,
  required String firstDay,
  required int periodStart,
  required int periodEnd,
  required String zone,
  required int confirmedAt,
}) async {
  final row = (await db.rawQuery(
    '''
    SELECT s.profile_revision,a.recorded_at AS agreement_recorded,
      (SELECT min(change.recorded_at)
       FROM finance_investor_profiles n
       JOIN finance_investor_commands change ON change.id=n.operation
       WHERE n.participant=s.participant AND n.revision>s.profile_revision
         AND (n.archived=1 OR n.roles&7=0) AND change.recorded_at<=?) AS ended_at
    FROM finance_investor_shares s
    JOIN finance_investor_profiles p ON p.participant=s.participant AND p.revision=s.profile_revision
    JOIN finance_investor_commands a ON a.id=s.agreement
    JOIN finance_investor_commands profile ON profile.id=p.operation
    WHERE s.agreement=? AND s.participant=? AND p.archived=0 AND p.roles&7<>0
      AND p.joined<=? AND profile.recorded_at<=a.recorded_at
      AND NOT EXISTS(SELECT 1 FROM finance_investor_profiles n
        JOIN finance_investor_commands change ON change.id=n.operation
        WHERE n.participant=s.participant AND n.revision<s.profile_revision
          AND (n.archived=1 OR n.roles&7=0) AND change.recorded_at>=?)
    ''',
    [confirmedAt, agreement, participant, firstDay, periodStart],
  )).singleOrNull;
  if (row == null || row['ended_at'] is! int) return null;
  final endedAt = row['ended_at'] as int;
  if (endedAt <= (row['agreement_recorded'] as int)) return null;
  final clock = StoreClock();
  final day = clock.dateAt(endedAt, zone);
  if (periodEnd > clock.dayStart(day, zone).milliseconds) return null;
  return (revision: row['profile_revision'] as int, changedDay: day.iso);
}
