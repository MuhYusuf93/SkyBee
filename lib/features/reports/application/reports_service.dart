import 'package:sqflite/sqflite.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/pagination/page.dart';
import '../../../data/database/database_coordinator.dart';
import '../../../data/repositories/sqlite_reports_repository.dart';
import '../../management/application/management_service.dart';
import '../domain/report_models.dart';
import '../domain/report_profit.dart';
import '../domain/grouped_profit.dart';

final class ReportsService {
  ReportsService(this.database, this.access)
    : repository = SqliteReportsRepository(
        database,
        authorize: access.authorize,
      );
  final DatabaseCoordinator database;
  final ManagementService access;
  final SqliteReportsRepository repository;
  Future<String> timeZone() async {
    await access.authorizeCurrent();
    final value = await database.read(
      (db) async =>
          (await db.query(
                'store_settings',
                columns: ['time_zone'],
                where: 'id=1',
              )).single['time_zone']
              as String,
    );
    await access.authorizeCurrent();
    return value;
  }

  Future<ReportFilter> period(
    CalendarDate from,
    CalendarDate through, {
    EntityId? customerId,
    ReportSection section = ReportSection.sales,
  }) async {
    final zone = await timeZone();
    final start = access.clock.dayStart(from, zone),
        end = access.clock.dayStart(through, zone, nextDay: true);
    if (start.milliseconds >= end.milliseconds) {
      throw const AppError('m4InvalidPeriod');
    }
    return ReportFilter(
      start: start,
      end: end,
      customerId: customerId,
      section: section,
    );
  }

  Future<ReportFilter> currentMonth() async {
    final today = access.clock.today(await timeZone());
    return period(CalendarDate('${today.iso.substring(0, 8)}01'), today);
  }

  Future<T> _protected<T>(Future<T> Function() read) async {
    await access.authorizeCurrent();
    try {
      final value = await read();
      await access.authorizeCurrent();
      return value;
    } on DatabaseException catch (e) {
      if (e.toString().contains('integer overflow')) {
        throw const AppError('m4AggregateTooLarge');
      }
      rethrow;
    }
  }

  Future<ReportSummary> summary(ReportFilter filter) => _protected(
    () async =>
        repository.summary(filter, access.clock.today(await timeZone()).iso),
  );

  Future<ReportProfitPage> profit(
    ReportFilter filter,
    ReportProfitPeriod period,
    int page,
  ) => _protected(
    () => database.read((db) async {
      await access.authorize(db);
      final settings = (await db.query('store_settings', where: 'id=1')).single;
      final calendar = ReportProfitCalendar(
        filter,
        period,
        access.clock,
        settings['time_zone'] as String,
      );
      final result = await SqliteReportsRepository.profitPageDatabase(
        db,
        calendar,
        CurrencyPolicy.forCode(settings['currency_code'] as String),
        database.schemaVersion,
        page,
      );
      await access.authorize(db);
      return result;
    }),
  );

  Future<GroupProfitPage> groupedProfit(
    GroupProfitScope scope, {
    GroupProfitCursor? after,
  }) => _protected(
    () => database.read(
      (db) => db.transaction((dbTxn) async {
        await access.authorize(dbTxn);
        final settings = (await dbTxn.query(
          'store_settings',
          where: 'id=1',
        )).single;
        final result = await SqliteReportsRepository.groupedProfitDatabase(
          dbTxn,
          scope,
          CurrencyPolicy.forCode(settings['currency_code'] as String),
          schema: database.schemaVersion,
          revision: database.revision,
          after: after,
        );
        await access.authorize(dbTxn);
        return result;
      }),
    ),
  );
  Future<Page<ReportEntry, ReportCursor>> events(
    ReportFilter filter, {
    ReportCursor? after,
    int pageSize = 50,
  }) => _protected(
    () => repository.events(filter, after: after, pageSize: pageSize),
  );
  Future<ReconciliationResult> reconcile() => _protected(repository.reconcile);
}
