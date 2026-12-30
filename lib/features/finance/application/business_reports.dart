part of 'finance_service.dart';

const _reportDisabled = AppError('businessReportDisabled');
const _reportChanged = AppError('businessReportChanged');

extension BusinessReports on FinanceService {
  bool get businessReportsSupported =>
      access.database.schemaVersion >= Schema.businessReportsVersion;

  Future<BusinessReportPolicy> _businessPolicyOn(DatabaseExecutor db) async {
    if (!businessReportsSupported) throw _reportDisabled;
    final row = (await db.query(
      'store_feature_policy',
      columns: ['profile_origin', 'business_report_flags'],
      where: 'id=1',
    )).single;
    final defaults = BusinessReportOption.defaults(
      row['profile_origin'] as String?,
    );
    final override = row['business_report_flags'] as int?;
    return (
      flags: override ?? defaults,
      defaults: defaults,
      override: override,
    );
  }

  Future<BusinessReportPolicy> businessReportPolicy() =>
      _read(_businessPolicyOn);

  Future<void> saveBusinessReportPolicy(
    int? flags, {
    required BusinessReportPolicy expected,
    required int generation,
    required FreshActionProof proof,
  }) => _write(generation, (db) async {
    if (flags != null && (flags < 0 || flags > 7)) throw _invalid;
    if (await _businessPolicyOn(db) != expected) throw _stale;
    await db.update('store_feature_policy', {
      'business_report_flags': flags,
    }, where: 'id=1');
    await access.audit(db, 'business_report_policy_changed');
  }, proof: proof);

  Future<({int flags, String zone, CalendarDate today, bool active})>
  businessReportContext() => _read((db) async {
    final policy = await _businessPolicyOn(db);
    final zone = (await FinanceService._settings(db))['time_zone'] as String;
    return (
      flags: policy.flags,
      zone: zone,
      today: access.clock.today(zone),
      active: await FinanceService._opening(db) != null,
    );
  });

  static bool enabled(BusinessReport report, int flags) => switch (report) {
    BusinessReport.overview => true,
    BusinessReport.position => flags & BusinessReportOption.position.bit != 0,
    _ => flags & BusinessReportOption.details.bit != 0,
  };

  /// Grouped reads share one coordinator lease, including persisted owner
  /// authorization, calendar bounds and cutoff. No query writes business data.
  Future<BusinessReportSnapshot> businessReport(
    BusinessReport report,
    BusinessPeriod period, {
    BusinessFilter filter = emptyBusinessFilter,
  }) => _read((db) => _businessReportOn(db, report, period, filter: filter));

  /// Ratios use the same accrual window and minor units as the profit report.
  /// Missing, partial and non-positive denominators have no percentage.
  Future<({int? sales, int? gross})> payrollCostRatios(BusinessPeriod period) =>
      _read((db) => payrollCostRatiosOn(db, period));

  /// For usage inside the Owner-authorized analytics lease. Reuse its labor
  /// numerator so the reported amount and percentage use the same facts.
  Future<({int? sales, int? gross})> payrollCostRatiosOn(
    DatabaseExecutor db,
    BusinessPeriod period, {
    BigInt? recordedLabor,
  }) async {
    if (access.database.schemaVersion < payrollFinanceVersion) {
      return (sales: null, gross: null);
    }
    final report = await _businessReportOn(
      db,
      BusinessReport.profit,
      period,
      analytics: true,
    );
    final cutoff =
        (await db.query(
              'finance_payroll_cutover',
              columns: ['effective_at'],
              where: 'id=1',
            )).singleOrNull?['effective_at']
            as int?;
    if (cutoff == null ||
        cutoff > report.start ||
        report.cutover == null ||
        report.cutover! > report.start) {
      return (sales: null, gross: null);
    }
    final laborMinor =
        recordedLabor ??
        readExactSqlSum(
          (await db.rawQuery(
            '''SELECT ${exactSqlSum('labor', 'l.minor')}
          FROM finance_payroll_posts p JOIN finance_payroll_legs l ON l.post_id=p.id
          WHERE p.effective_at>=? AND p.effective_at<?
            AND l.account_key='operatingExpense' ''',
            [report.start, report.end],
          )).single,
          'labor',
        );
    final labor = laborMinor * _unit;
    int? tenths(BusinessMetric metric) {
      final row = report.rows.where((r) => r.metric == metric).singleOrNull;
      final amount = row?.micros;
      if (row?.state != BusinessValueState.recorded ||
          amount == null ||
          amount <= BigInt.zero) {
        return null;
      }
      final ratio = labor * BigInt.from(1000) ~/ amount;
      return ratio.abs().isValidInt ? ratio.toInt() : null;
    }

    return (
      sales: tenths(BusinessMetric.sales),
      gross: tenths(BusinessMetric.gross),
    );
  }

  Future<BusinessReportSnapshot> _businessReportOn(
    DatabaseExecutor db,
    BusinessReport report,
    BusinessPeriod period, {
    BusinessFilter filter = emptyBusinessFilter,
    bool analytics = false,
  }) async {
    final policy = await _businessPolicyOn(db);
    if (!analytics && !enabled(report, policy.flags)) throw _reportDisabled;
    if (report != BusinessReport.income && filter != emptyBusinessFilter) {
      throw _invalid;
    }
    final settings = (await db.query('store_settings', where: 'id=1')).single;
    final zone = settings['time_zone'] as String;
    final currency = CurrencyPolicy.forCode(
      settings['currency_code'] as String,
    );
    final clock = access.clock;
    final start = clock.dayStart(period.first, zone);
    final end = clock.dayStart(period.last, zone, nextDay: true);
    if (start.milliseconds >= end.milliseconds) throw _invalid;
    final opening = await FinanceService._opening(db);
    final cutoff = opening?['cutoff_at'] as int?;
    final active = cutoff != null && cutoff < end.milliseconds;
    final s = start.milliseconds, e = end.milliseconds;
    final rows = <BusinessMetricRow>[];
    final balances = <BusinessBalance>[];
    final accounts = <String, String>{};
    final categories = <String, String>{};
    var groups = <BusinessGroup>[];
    BusinessCoverage? coverage;
    var matchedTransfers = BigInt.zero;

    void add(
      BusinessMetric metric,
      BigInt? amount, {
      int count = 0,
      bool partial = false,
      bool empty = false,
    }) => rows.add((
      metric: metric,
      micros: amount,
      count: count,
      state: amount == null
          ? BusinessValueState.unknown
          : partial
          ? BusinessValueState.partial
          : empty
          ? BusinessValueState.empty
          : BusinessValueState.recorded,
    ));

    final profit =
        report == BusinessReport.overview || report == BusinessReport.profit;
    final positions = const {
      BusinessReport.overview,
      BusinessReport.cash,
      BusinessReport.position,
      BusinessReport.obligations,
    }.contains(report);
    if (profit && (!active || s < cutoff)) {
      final sales = await businessSalesTotalsOn(
        db,
        ReportFilter(start: start, end: end),
        currency,
        postedFinance: false,
      );
      add(
        BusinessMetric.operationalSales,
        sales.net * _unit,
        count: sales.count,
        empty: sales.count == 0,
      );
    }
    if (active) {
      final feeCoverage =
          (profit || report == BusinessReport.income) &&
              access.database.schemaVersion >= businessIntegrityVersion
          ? await _feeCoverageOn(db, s, e, filter)
          : (unknown: 0, zero: 0);
      final unresolvedFees = feeCoverage.unknown;
      if (profit || report == BusinessReport.income) {
        groups = await _incomeGroups(
          db,
          s,
          e,
          filter,
          supportsFunding:
              access.database.schemaVersion >= businessIntegrityVersion,
        );
        for (final metric in const [
          BusinessMetric.administration,
          BusinessMetric.income,
          BusinessMetric.expense,
          BusinessMetric.fee,
        ]) {
          final matching = groups.where((g) => g.metric == metric);
          final unknownFee = metric == BusinessMetric.fee && unresolvedFees > 0;
          final zeroFees = metric == BusinessMetric.fee ? feeCoverage.zero : 0;
          add(
            metric,
            unknownFee && matching.isEmpty && zeroFees == 0
                ? null
                : matching.fold<BigInt>(
                    BigInt.zero,
                    (sum, g) => sum + g.micros,
                  ),
            count: matching.fold(
              (unknownFee ? unresolvedFees : 0) + zeroFees,
              (sum, g) => sum + g.count,
            ),
            partial: unknownFee,
            empty: matching.isEmpty && zeroFees == 0,
          );
        }
      }
      if (profit) {
        final sales = await businessSalesTotalsOn(
          db,
          ReportFilter(start: start, end: end),
          currency,
          postedFinance: true,
        );
        final empty = sales.count == 0;
        coverage = (
          status: ReportCostCoverage.statusOf(
            !empty,
            sales.knownLines,
            sales.unknownLines,
          ),
          knownActivityMinor: sales.knownActivity,
          activityMinor: sales.activity,
          coverageTenths: ReportCostCoverage.activityTenths(
            sales.knownActivity,
            sales.activity,
          ),
        );
        final partial =
            !empty && coverage.status != ReportProfitStatus.complete;
        final knownCost = sales.cost;
        final gross = knownCost == null
            ? null
            : (partial ? sales.knownSales : sales.net) * _unit - knownCost;
        add(
          BusinessMetric.sales,
          sales.net * _unit,
          count: sales.count,
          empty: empty,
          partial: s < cutoff,
        );
        if (partial) {
          add(
            BusinessMetric.knownSales,
            sales.knownSales * _unit,
            count: sales.knownLines,
          );
          add(
            BusinessMetric.unknownSales,
            sales.unknownSales * _unit,
            count: sales.unknownLines,
          );
        }
        add(
          BusinessMetric.cost,
          knownCost,
          count: sales.count,
          empty: empty,
          partial: partial,
        );
        add(
          BusinessMetric.gross,
          gross,
          empty: empty,
          partial: partial || s < cutoff,
        );
        final writeDown = sales.writeDown;
        if (writeDown != BigInt.zero) {
          add(BusinessMetric.writeDown, writeDown, count: sales.count);
        }
        final stock = access.database.schemaVersion >= businessIntegrityVersion
            ? await _stockLossOn(
                db,
                s,
                e,
                refined:
                    access.database.schemaVersion >= businessRefinementVersion,
              )
            : (known: BigInt.zero, classified: 0, unknown: 0, unclassified: 0);
        if (stock.classified + stock.unknown > 0) {
          add(
            BusinessMetric.stockLoss,
            stock.classified > 0 ? stock.known : null,
            count: stock.classified + stock.unknown,
            partial: stock.unknown > 0,
          );
        }
        if (stock.unclassified > 0) {
          add(
            BusinessMetric.unclassifiedStock,
            null,
            count: stock.unclassified,
          );
        }
        if (access.database.schemaVersion >= businessIntegrityVersion) {
          final unresolved = await _unresolvedReceiptsOn(db, s, e);
          if (unresolved > 0) {
            add(
              BusinessMetric.unresolvedReceiptFunding,
              null,
              count: unresolved,
            );
          }
        }
        final other = rows.fold(
          BigInt.zero,
          (sum, row) => switch (row.metric) {
            BusinessMetric.income ||
            BusinessMetric.administration => sum + row.micros!,
            BusinessMetric.expense ||
            BusinessMetric.fee => sum - (row.micros ?? BigInt.zero),
            _ => sum,
          },
        );
        add(
          BusinessMetric.result,
          gross == null
              ? null
              : gross + other - (writeDown ?? BigInt.zero) - stock.known,
          partial:
              partial ||
              s < cutoff ||
              writeDown == null ||
              unresolvedFees > 0 ||
              stock.unknown > 0 ||
              stock.unclassified > 0,
        );
      }
      if (positions || report == BusinessReport.income) {
        final accountRows = await db.rawQuery(
          '''SELECT a.id,a.name,a.kind,a.archived,a.updated_at,
            e.source_at AS opening_at,l.entry_id IS NOT NULL AS known
          FROM finance_accounts a LEFT JOIN finance_entries e ON e.id='opening:'||a.id
          LEFT JOIN finance_lines l ON l.entry_id=e.id AND l.leg='position' AND l.account_id=a.id
          WHERE a.created_at<? ORDER BY a.archived,a.normalized_name,a.id''',
          [e],
        );
        accounts.addEntries(
          accountRows.map(
            (a) => MapEntry(a['id'] as String, a['name'] as String),
          ),
        );
        if (positions) {
          final data = await _reportPositions(db, s, e);
          final byKey = <String, List<Map<String, Object?>>>{};
          for (final row in data) {
            (byKey[row['account_key'] as String] ??= []).add(row);
          }
          for (final account in accountRows) {
            final key = account['id'] as String;
            final kind = account['kind'] as String;
            if (!businessAvailableFundsKind(kind) &&
                kind != 'pending' &&
                kind != 'other') {
              continue;
            }
            final at = account['opening_at'] as int?;
            balances.add(
              _balanceFor(
                key,
                account['name'] as String,
                kind,
                byKey[key] ?? [],
                archived:
                    account['archived'] == 1 &&
                    (account['updated_at'] as int) < e,
                openingKnown: at != null && at < s && account['known'] == 1,
                closingKnown: at != null && at < e && account['known'] == 1,
              ),
            );
          }
          int? payrollCutover;
          if (access.database.schemaVersion >= payrollFinanceVersion) {
            final matches = await db.rawQuery(
              'SELECT effective_at FROM finance_payroll_cutover WHERE effective_at<?',
              [e],
            );
            payrollCutover = matches.singleOrNull?['effective_at'] as int?;
          }
          _appendPosition(
            report,
            byKey,
            balances,
            add,
            cutover: cutoff,
            start: s,
            partnership:
                investorsSupported && byKey.containsKey(investorPayable),
            payrollCutover: payrollCutover,
          );
        }
      }
      if (report == BusinessReport.income) {
        final categoryRows = await db.query(
          'finance_manual_categories',
          columns: ['id', 'name'],
          orderBy: 'archived,kind,name,id',
        );
        categories.addEntries(
          categoryRows.map(
            (c) => MapEntry(c['id'] as String, c['name'] as String),
          ),
        );
        if (groups.any((group) => group.category == 'payroll:labor')) {
          categories['payroll:labor'] = 'payrollLabor';
        }
      }
      if (report == BusinessReport.cash) {
        final cash = await _reportCashTotals(db, s, e);
        var net = BigInt.zero;
        var movements = 0;
        for (final metric in _cashMetrics) {
          final row = cash.where((r) => r['role'] == metric.name).firstOrNull;
          final value = row == null ? BigInt.zero : _reportSum(row);
          if (metric == BusinessMetric.transfer && row != null) {
            matchedTransfers = _reportSum(row, prefix: 'inflow_');
          }
          add(metric, value, count: row?['n'] as int? ?? 0, empty: row == null);
          if (metric != BusinessMetric.transfer) {
            net += value;
            movements += row?['n'] as int? ?? 0;
          }
        }
        add(
          BusinessMetric.netMovement,
          net,
          count: movements,
          empty: movements == 0,
        );
      }
      if (report == BusinessReport.overview ||
          report == BusinessReport.obligations) {
        if (collectiveTaxSupported) {
          final overpaid = await _taxOverpaymentOn(db, e - 1);
          if (overpaid.count > 0) {
            add(
              BusinessMetric.taxOverpaid,
              overpaid.total * _unit,
              count: overpaid.count,
              partial: true,
            );
          }
        }
        final observed = await _reportObservations(db, s, e);
        for (final metric in const [
          BusinessMetric.supportedDifference,
          BusinessMetric.unsupportedGross,
          BusinessMetric.observed,
        ]) {
          final row = observed
              .where((r) => r['metric'] == metric.name)
              .firstOrNull;
          add(
            metric,
            row == null ? BigInt.zero : _reportSum(row),
            count: row?['n'] as int? ?? 0,
            empty: row == null,
          );
        }
      }
    }
    if (active && report == BusinessReport.obligations) {
      final payout = (await db.rawQuery(
        '''WITH funds AS (
          SELECT CASE WHEN reverses IS NULL THEN net ELSE -net END AS minor,0 AS residual
          FROM finance_settlements WHERE source_at>=? AND source_at<?
        ) SELECT COUNT(*) AS n,$_splitSum FROM funds''',
        [s, e],
      )).single;
      add(
        BusinessMetric.payout,
        _reportSum(payout),
        count: payout['n'] as int,
        empty: payout['n'] == 0,
      );
      final fees = await _incomeGroups(
        db,
        s,
        e,
        emptyBusinessFilter,
        supportsFunding:
            access.database.schemaVersion >= businessIntegrityVersion,
      );
      final providerFees = fees.where((g) => g.metric == BusinessMetric.fee);
      final feeCoverageForObligations =
          access.database.schemaVersion >= businessIntegrityVersion
          ? await _feeCoverageOn(db, s, e, emptyBusinessFilter)
          : (unknown: 0, zero: 0);
      add(
        BusinessMetric.fee,
        feeCoverageForObligations.unknown > 0 &&
                providerFees.isEmpty &&
                feeCoverageForObligations.zero == 0
            ? null
            : providerFees.fold<BigInt>(
                BigInt.zero,
                (sum, g) => sum + g.micros,
              ),
        count: providerFees.fold<int>(
          feeCoverageForObligations.unknown + feeCoverageForObligations.zero,
          (sum, g) => sum + g.count,
        ),
        empty: providerFees.isEmpty && feeCoverageForObligations.zero == 0,
        partial: feeCoverageForObligations.unknown > 0,
      );
    }
    return BusinessReportSnapshot(
      report: report,
      period: period,
      filter: filter,
      start: s,
      end: e,
      generated: clock.milliseconds,
      cutover: cutoff,
      zone: zone,
      store: settings['name'] as String? ?? '',
      currency: currency,
      generation: access.database.generation,
      session: access.generation,
      revision: access.database.revision,
      flags: policy.flags,
      rows: List.unmodifiable(rows),
      balances: List.unmodifiable(balances),
      groups: List.unmodifiable(groups),
      categories: Map.unmodifiable(categories),
      accounts: Map.unmodifiable(accounts),
      coverage: coverage,
      matchedTransfers: matchedTransfers,
    );
  }

  Future<void> requireBusinessSnapshot(
    BusinessReportSnapshot snapshot, {
    bool exporting = false,
  }) => _read(
    (db) => _requireBusinessSnapshotOn(db, snapshot, exporting: exporting),
  );

  /// A completely staged artifact stays bound to its displayed snapshot.
  /// Reauthentication after the Android picker can write PIN-attempt metadata.
  Future<void> authorizeBusinessExportRelease(
    BusinessReportSnapshot snapshot,
  ) => _read(
    (db) => _requireBusinessSnapshotOn(
      db,
      snapshot,
      exporting: true,
      checkRevision: false,
    ),
  );

  Future<void> _requireBusinessSnapshotOn(
    DatabaseExecutor db,
    BusinessReportSnapshot snapshot, {
    required bool exporting,
    bool checkRevision = true,
  }) async {
    final policy = await _businessPolicyOn(db);
    if (!enabled(snapshot.report, policy.flags) ||
        exporting && policy.flags & BusinessReportOption.export.bit == 0) {
      throw _reportDisabled;
    }
    if (snapshot.generation != access.database.generation ||
        snapshot.session != access.generation) {
      throw _reportChanged;
    }
    if (snapshot.closeId case final id?) {
      final close = await _periodCloseOn(db, snapshot.start, snapshot.end);
      if (close?['id'] != id || close?['snapshot'] != _encodeClose(snapshot)) {
        throw _reportChanged;
      }
    } else if (checkRevision && snapshot.revision != access.database.revision) {
      throw _reportChanged;
    }
  }
}

BusinessBalance _balanceFor(
  String key,
  String name,
  String kind,
  List<Map<String, Object?>> rows, {
  required bool archived,
  required bool openingKnown,
  required bool closingKnown,
}) {
  var opening = BigInt.zero, inflow = BigInt.zero, outflow = BigInt.zero;
  var adjustment = BigInt.zero;
  for (final row in rows) {
    final amount = _reportSum(row);
    switch (row['segment']) {
      case 'opening':
        opening += amount;
      case 'openingAdjustment':
        adjustment += amount;
      case 'decrease':
        outflow -= amount;
      case 'increase':
        inflow += amount;
    }
  }
  return (
    key: key,
    name: name,
    kind: kind,
    archived: archived,
    openingKnown: openingKnown,
    closingKnown: closingKnown,
    opening: opening,
    inflow: inflow,
    outflow: outflow,
    adjustment: adjustment,
    closing: opening + adjustment + inflow - outflow,
  );
}

typedef _AddBusinessMetric =
    void Function(
      BusinessMetric,
      BigInt?, {
      int count,
      bool partial,
      bool empty,
    });

void _appendPosition(
  BusinessReport report,
  Map<String, List<Map<String, Object?>>> byKey,
  List<BusinessBalance> balances,
  _AddBusinessMetric add, {
  required int cutover,
  required int start,
  required bool partnership,
  required int? payrollCutover,
}) {
  const payrollMetrics = [
    BusinessMetric.payrollPayable,
    BusinessMetric.employeeAdvanceReceivable,
    BusinessMetric.payrollOverpaid,
    BusinessMetric.payrollOtherPayable,
  ];
  final funds = balances.where((b) => businessAvailableFundsKind(b.kind));
  final pending = balances.where((b) => b.kind == 'pending');
  BigInt sumKnown(Iterable<BusinessBalance> accounts) => accounts
      .where((b) => b.closingKnown)
      .fold(BigInt.zero, (sum, b) => sum + b.closing);
  final fundsTotal = sumKnown(funds);
  final pendingTotal = sumKnown(pending);
  final missingFunds = funds.isEmpty || funds.any((b) => !b.closingKnown);
  final missingPending = pending.any((b) => !b.closingKnown);
  final unassigned = byKey['unassigned'] ?? [];
  final unmapped =
      unassigned.any((r) => _reportSum(r) != BigInt.zero) ||
      balances.any((b) => b.kind == 'other' && b.closing != BigInt.zero);
  add(
    BusinessMetric.funds,
    funds.any((b) => b.closingKnown) ? fundsTotal : null,
    count: funds.length,
    partial: missingFunds || unmapped,
  );
  if (report != BusinessReport.cash) {
    add(
      BusinessMetric.pending,
      pending.isEmpty || pending.any((b) => b.closingKnown)
          ? pendingTotal
          : null,
      count: pending.length,
      partial: missingPending,
    );
  }
  if (unassigned.isNotEmpty) {
    add(
      BusinessMetric.unassigned,
      unassigned.fold<BigInt>(BigInt.zero, (sum, r) => sum + _reportSum(r)),
      count: unassigned.fold(0, (sum, r) => sum + (r['n'] as int)),
      partial: true,
    );
  }
  if (report == BusinessReport.cash) return;
  final metrics = [
    ...(report == BusinessReport.overview
        ? [
            BusinessMetric.receivable,
            BusinessMetric.supplierPayable,
            BusinessMetric.refundPayable,
            BusinessMetric.tax,
            BusinessMetric.loan,
            if (partnership) BusinessMetric.investorDistributionPayable,
          ]
        : report == BusinessReport.obligations
        ? [
            BusinessMetric.receivable,
            BusinessMetric.supplierPayable,
            BusinessMetric.supplierCredit,
            BusinessMetric.loan,
            BusinessMetric.refundPayable,
            if (partnership) BusinessMetric.investorDistributionPayable,
            BusinessMetric.providerClearing,
            BusinessMetric.tax,
          ]
        : [
            BusinessMetric.receivable,
            BusinessMetric.supplierPayable,
            BusinessMetric.supplierCredit,
            BusinessMetric.loan,
            BusinessMetric.refundPayable,
            if (partnership) BusinessMetric.investorDistributionPayable,
            BusinessMetric.providerClearing,
            BusinessMetric.inventory,
            BusinessMetric.businessAsset,
            BusinessMetric.tax,
          ]),
    if (payrollCutover != null) ...payrollMetrics,
  ];
  final totals = <BusinessMetric, BigInt>{};
  for (final metric in metrics) {
    final key = _metricKey(metric)!;
    final facts = byKey[key] ?? [];
    final balance = _balanceFor(
      key,
      metric.name,
      'position',
      facts,
      archived: false,
      openingKnown:
          start >
              (payrollMetrics.contains(metric) ? payrollCutover! : cutover) &&
          metric != BusinessMetric.loan &&
          metric != BusinessMetric.businessAsset,
      closingKnown: true,
    );
    final sign = _creditNormal(metric) ? -BigInt.one : BigInt.one;
    final partial = switch (metric) {
      BusinessMetric.inventory => facts.any((r) => r['cost_unknown'] != 0),
      BusinessMetric.tax ||
      BusinessMetric.providerClearing ||
      BusinessMetric.loan ||
      BusinessMetric.businessAsset => true,
      _ => false,
    };
    totals[metric] = balance.closing * sign;
    add(
      metric,
      totals[metric],
      count: facts.fold(0, (sum, r) => sum + (r['n'] as int)),
      partial: partial,
      empty: facts.isEmpty,
    );
    if (report == BusinessReport.obligations) {
      balances.add((
        key: key,
        name: metric.name,
        kind: 'position',
        archived: false,
        openingKnown: balance.openingKnown,
        closingKnown: !partial,
        opening: balance.opening * sign,
        inflow: sign.isNegative ? balance.outflow : balance.inflow,
        outflow: sign.isNegative ? balance.inflow : balance.outflow,
        adjustment: balance.adjustment * sign,
        closing: balance.closing * sign,
      ));
    }
  }
  if (report == BusinessReport.position) {
    final assets =
        fundsTotal +
        pendingTotal +
        const [
          BusinessMetric.receivable,
          BusinessMetric.supplierCredit,
          BusinessMetric.inventory,
          BusinessMetric.businessAsset,
        ].fold(BigInt.zero, (sum, metric) => sum + totals[metric]!) +
        (totals[BusinessMetric.employeeAdvanceReceivable] ?? BigInt.zero) +
        (totals[BusinessMetric.payrollOverpaid] ?? BigInt.zero);
    final liabilities = [
      BusinessMetric.supplierPayable,
      BusinessMetric.loan,
      BusinessMetric.refundPayable,
      if (partnership) BusinessMetric.investorDistributionPayable,
      if (payrollCutover != null) ...[
        BusinessMetric.payrollPayable,
        BusinessMetric.payrollOtherPayable,
      ],
    ].fold(BigInt.zero, (sum, metric) => sum + totals[metric]!);
    add(BusinessMetric.recordedResources, assets, partial: true);
    add(BusinessMetric.recordedObligations, liabilities, partial: true);
    add(BusinessMetric.recordedPosition, assets - liabilities, partial: true);
  }
}
