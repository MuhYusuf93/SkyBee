part of 'finance_service.dart';

const _analyticsUnavailable = AppError('analyticsUnavailable');

extension BusinessAnalytics on FinanceService {
  bool get businessAnalyticsSupported =>
      access.database.schemaVersion >= Schema.businessAnalyticsVersion;

  Future<AnalyticsPolicy> _analyticsPolicyOn(DatabaseExecutor db) async {
    if (!businessAnalyticsSupported) throw _analyticsUnavailable;
    final values = (await db.query(
      'store_feature_policy',
      where: 'id=1',
      columns: ['profile_origin', 'business_analytics_flags'],
    )).single;
    final defaults = AnalyticsOption.defaults(
      values['profile_origin'] as String?,
    );
    final override = values['business_analytics_flags'] as int?;
    return (
      flags: override ?? defaults,
      defaults: defaults,
      override: override,
    );
  }

  Future<AnalyticsPolicy> analyticsPolicy() => _read(_analyticsPolicyOn);

  Future<void> saveAnalyticsPolicy(
    int? flags, {
    required AnalyticsPolicy expected,
    required int generation,
    required FreshActionProof proof,
  }) => _write(generation, (db) async {
    if (flags != null && (flags < 0 || flags > 31)) throw _invalid;
    if (await _analyticsPolicyOn(db) != expected) throw _stale;
    await db.update('store_feature_policy', {
      'business_analytics_flags': flags,
    }, where: 'id=1');
    await access.audit(db, 'business_analytics_policy_changed');
  }, proof: proof);

  static bool viewAllowed(AnalyticsView view, int flags) =>
      !AnalyticsOption.hidden.inFlags(flags) &&
      switch (view) {
        AnalyticsView.overview => true,
        AnalyticsView.targets =>
          AnalyticsOption.targets.inFlags(flags) ||
              AnalyticsOption.budget.inFlags(flags) ||
              AnalyticsOption.projection.inFlags(flags),
        _ => AnalyticsOption.details.inFlags(flags),
      };

  Future<AnalyticsSnapshot> analytics(
    AnalyticsView view, {
    AnalyticsDate date = AnalyticsDate.month,
    BusinessPeriod? custom,
    bool priorYear = false,
    BusinessFilter filter = emptyBusinessFilter,
    AnalyticsGrouping grouping = AnalyticsGrouping.product,
    AnalyticsRank rank = AnalyticsRank.sales,
    String search = '',
    String? unit,
  }) => _read((db) async {
    final policy = await _analyticsPolicyOn(db);
    if (filter != emptyBusinessFilter && view != AnalyticsView.expenses) {
      throw _invalid;
    }
    final setting = await FinanceService._settings(db);
    final zone = setting['time_zone'] as String;
    final now = access.clock.today(zone);
    final periods = analyticsPeriods(
      now,
      date,
      custom: custom,
      priorYear: priorYear,
    );
    final active = await FinanceService._opening(db) != null;
    if (!viewAllowed(view, policy.flags)) throw _analyticsUnavailable;
    final enabled = active;
    if (!enabled && view != AnalyticsView.overview) throw _analyticsUnavailable;
    final current = await _businessReportOn(
      db,
      BusinessReport.overview,
      periods.current,
    );
    final previous = enabled && periods.prior != null
        ? await _businessReportOn(db, BusinessReport.overview, periods.prior!)
        : null;
    final report = switch (view) {
      AnalyticsView.expenses => BusinessReport.income,
      AnalyticsView.cash => BusinessReport.cash,
      AnalyticsView.obligations => BusinessReport.obligations,
      _ => BusinessReport.overview,
    };
    final detail = report == BusinessReport.overview
        ? current
        : await _businessReportOn(
            db,
            report,
            periods.current,
            filter: filter,
            analytics: true,
          );
    final prior = report == BusinessReport.overview || previous == null
        ? previous
        : await _businessReportOn(
            db,
            report,
            periods.prior!,
            filter: filter,
            analytics: true,
          );
    final extra = <String, BigInt?>{};
    AnalyticsCreditShare? creditShare;
    var trend = const <AnalyticsTrendPoint>[];
    if (enabled && current.activeAtCutoff) {
      if (view == AnalyticsView.overview || view == AnalyticsView.cash) {
        final intervals =
            (view == AnalyticsView.cash ||
                AnalyticsOption.details.inFlags(policy.flags))
            ? analyticsBuckets(current.period)
            : <BusinessPeriod>[];
        trend = await _analyticsTrend(
          db,
          access.clock,
          current,
          intervals,
          cash: view == AnalyticsView.cash,
        );
        final cash = (await _analyticsCash(db, [
          (start: current.start, end: current.end),
        ])).single;
        extra.addAll({
          'cashIn': cash.$1,
          'cashOut': cash.$2,
          'cashNet': cash.$1 - cash.$2,
        });
        if (view == AnalyticsView.overview &&
            AnalyticsOption.details.inFlags(policy.flags)) {
          final roles = await _reportCashTotals(db, current.start, current.end);
          final operating = roles
              .where((row) => row['role'] == BusinessMetric.operating.name)
              .firstOrNull;
          extra['operatingCash'] = operating == null
              ? BigInt.zero
              : _reportSum(operating);
        }
      }
      if (view == AnalyticsView.obligations || view == AnalyticsView.cash) {
        extra.addAll(
          await _analyticsPositionActivity(db, current.start, current.end),
        );
        creditShare = await _analyticsCreditShare(db, current);
      }
    }
    final month =
        enabled &&
            (view == AnalyticsView.overview || view == AnalyticsView.targets)
        ? _analyticsMonth(periods.selected, now)
        : null;
    final monthly = month != null && periods.selected != current.period
        ? await _businessReportOn(db, BusinessReport.overview, periods.selected)
        : current;
    final targets = month == null
        ? const <AnalyticsTarget, AnalyticsTargetProgress>{}
        : await _analyticsTargets(db, monthly, policy.flags, month);
    final projection =
        enabled &&
            AnalyticsOption.projection.inFlags(policy.flags) &&
            !monthly.crossesCutover
        ? analyticsProjection(
            sales: _analyticsRow(monthly, BusinessMetric.sales)?.micros,
            today: now,
            completed: monthly.period,
            covered: monthly.activeAtCutoff,
          )
        : null;
    final aging =
        enabled &&
            current.activeAtCutoff &&
            (view == AnalyticsView.obligations ||
                view == AnalyticsView.overview &&
                    AnalyticsOption.details.inFlags(policy.flags))
        ? await _supplierAnalyticsAging(db, current)
        : const <AnalyticsAging, BigInt>{};
    final providers =
        enabled && view == AnalyticsView.obligations && current.activeAtCutoff
        ? await _analyticsProviders(db, detail)
        : const <AnalyticsProvider>[];
    final profit = view == AnalyticsView.profitability && current.activeAtCutoff
        ? await _analyticsProfitOn(db, current, grouping, rank, search, unit)
        : null;
    return AnalyticsSnapshot(
      view: view,
      periods: periods,
      today: now,
      policy: policy,
      current: detail,
      summary: current,
      prior: prior,
      priorSummary: previous,
      trend: trend,
      targets: targets,
      targetMonth: month,
      projection: projection,
      aging: aging,
      providers: providers,
      creditShare: creditShare,
      extra: Map.unmodifiable(extra),
      profit: profit,
      grouping: grouping,
      rank: rank,
      search: search,
      unit: unit,
      enabled: enabled,
    );
  });

  Future<AnalyticsProfitPage> analyticsProfitPage(
    AnalyticsSnapshot snapshot,
    AnalyticsProfitCursor after,
  ) => _read((db) async {
    await _requireAnalyticsOn(db, snapshot);
    if (snapshot.view != AnalyticsView.profitability ||
        !snapshot.current.activeAtCutoff) {
      throw _analyticsUnavailable;
    }
    return _analyticsProfitOn(
      db,
      snapshot.current,
      snapshot.grouping,
      snapshot.rank,
      snapshot.search,
      snapshot.unit,
      after: after,
    );
  });

  Future<void> requireAnalyticsSnapshot(
    AnalyticsSnapshot snapshot, {
    bool exporting = false,
    bool staged = false,
  }) => _read(
    (db) =>
        _requireAnalyticsOn(db, snapshot, exporting: exporting, staged: staged),
  );

  Future<void> _requireAnalyticsOn(
    DatabaseExecutor db,
    AnalyticsSnapshot snapshot, {
    bool exporting = false,
    bool staged = false,
  }) async {
    final policy = await _analyticsPolicyOn(db);
    final report = await _businessPolicyOn(db);
    if (!snapshot.enabled ||
        !viewAllowed(snapshot.view, policy.flags) ||
        policy != snapshot.policy ||
        await FinanceService._opening(db) == null ||
        exporting && !snapshot.current.exportEnabled ||
        exporting && report.flags & BusinessReportOption.export.bit == 0) {
      throw _analyticsUnavailable;
    }
    if (snapshot.current.generation != access.database.generation ||
        snapshot.current.session != access.generation ||
        !staged && snapshot.current.revision != access.database.revision) {
      throw _reportChanged;
    }
  }

  Future<void> saveAnalyticsTarget({
    required AnalyticsSnapshot snapshot,
    required AnalyticsTarget metric,
    required int? minor,
    required FreshActionProof proof,
  }) => _write(snapshot.current.generation, (db) async {
    await _requireAnalyticsOn(db, snapshot, staged: true);
    final month = snapshot.targetMonth;
    if (snapshot.view != AnalyticsView.targets ||
        month == null ||
        !metric.option.inFlags(snapshot.policy.flags) ||
        minor != null &&
            (minor < (metric.allowsZero ? 0 : 1) ||
                minor > Money.maxAmountMinor)) {
      throw _invalid;
    }
    final currency = snapshot.current.currency.code;
    if ((await FinanceService._settings(db))['currency_code'] != currency) {
      throw _stale;
    }
    if (minor != null && await _analyticsStore(db) == null) {
      await db.insert('m5_store', {
        'id': 1,
        'store_id': const IdGenerator().next().value,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    final store = await _analyticsStore(db);
    if (store == null) return;
    const where = 'store_id=? AND month=? AND currency=? AND metric=?';
    final args = [store, month, currency, metric.name];
    final old =
        (await db.query(
              'business_monthly_targets',
              where: where,
              whereArgs: args,
              columns: ['minor'],
            )).singleOrNull?['minor']
            as int?;
    final expected = snapshot.targets[metric]?.target;
    if ((old == null ? null : BigInt.from(old) * _unit) != expected) {
      throw _stale;
    }
    if (old == minor) return;
    if (minor == null) {
      await db.delete(
        'business_monthly_targets',
        where: where,
        whereArgs: args,
      );
    } else {
      await db.insert('business_monthly_targets', {
        'store_id': store,
        'month': month,
        'currency': currency,
        'metric': metric.name,
        'minor': minor,
        'updated_at': access.clock.milliseconds,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await access.audit(db, 'business_analytics_target_changed');
  }, proof: proof);
}

BusinessMetricRow? _analyticsRow(
  BusinessReportSnapshot snapshot,
  BusinessMetric metric,
) => snapshot.rows.where((row) => row.metric == metric).firstOrNull;

String? _analyticsMonth(BusinessPeriod period, CalendarDate today) {
  final first = period.first.iso;
  final month = first.substring(0, 7);
  final start = DateTime.parse('$month-01T00:00:00Z');
  if (first != '$month-01') return null;
  if (today.iso == first && period.last == today) return month;
  final end = today.iso.startsWith(month)
      ? DateTime.parse(
          '${today.iso}T00:00:00Z',
        ).subtract(const Duration(days: 1))
      : DateTime.utc(start.year, start.month + 1, 0);
  return analyticsCalendar(end) == period.last ? month : null;
}

Future<String?> _analyticsStore(DatabaseExecutor db) async =>
    (await db.query(
          'm5_store',
          columns: ['store_id'],
          where: 'id=1',
        )).singleOrNull?['store_id']
        as String?;

Future<Map<AnalyticsTarget, AnalyticsTargetProgress>> _analyticsTargets(
  DatabaseExecutor db,
  BusinessReportSnapshot snapshot,
  int flags,
  String month,
) async {
  final store = await _analyticsStore(db);
  if (store == null) return const {};
  final records = await db.query(
    'business_monthly_targets',
    where: 'store_id=? AND month=? AND currency=?',
    whereArgs: [store, month, snapshot.currency.code],
  );
  final result = <AnalyticsTarget, AnalyticsTargetProgress>{};
  for (final record in records) {
    final metric = AnalyticsTarget.values.byName(record['metric'] as String);
    if (!metric.option.inFlags(flags)) continue;
    final target = BigInt.from(record['minor'] as int) * _unit;
    final row = _analyticsRow(snapshot, metric.metric);
    final actual = row?.micros;
    final usable =
        actual != null &&
        row!.state != BusinessValueState.partial &&
        (!snapshot.crossesCutover || metric == AnalyticsTarget.funds);
    result[metric] = (
      actual: actual,
      target: target,
      remaining: usable ? target - actual : null,
      basisPoints: usable ? analyticsPercent(actual, target) : null,
      state: usable
          ? row.state
          : actual == null
          ? BusinessValueState.unknown
          : BusinessValueState.partial,
    );
  }
  return Map.unmodifiable(result);
}

Future<AnalyticsProfitPage> _analyticsProfitOn(
  DatabaseExecutor db,
  BusinessReportSnapshot snapshot,
  AnalyticsGrouping grouping,
  AnalyticsRank rank,
  String search,
  String? unit, {
  AnalyticsProfitCursor? after,
}) => businessProfitPageOn(
  db,
  ReportFilter(
    start: _analyticsUtc(snapshot.start),
    end: _analyticsUtc(snapshot.end),
  ),
  snapshot.currency,
  grouping: grouping,
  rank: rank,
  search: normalizeName(search),
  unit: unit,
  after: after,
);

UtcInstant _analyticsUtc(int value) =>
    UtcInstant(DateTime.fromMillisecondsSinceEpoch(value, isUtc: true));
