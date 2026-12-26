part of 'finance_service.dart';

const _periodCloseInvalid = AppError('businessPeriodCloseInvalid');

extension BusinessPeriodClosing on FinanceService {
  bool get periodClosingSupported =>
      access.database.schemaVersion >= businessIntegrityVersion;

  /// Freeze the authorized overview in the same transaction that records the
  /// owner's confirmation. Exact replays resolve to the existing close.
  Future<String> closeBusinessPeriod(
    BusinessReportSnapshot preview,
    FreshActionProof proof,
  ) => _write(preview.generation, (db) async {
    if (!periodClosingSupported ||
        preview.report != BusinessReport.overview ||
        preview.closeId != null ||
        preview.session != access.generation) {
      throw _periodCloseInvalid;
    }
    final existing = await _periodCloseOn(db, preview.start, preview.end);
    if (existing != null) return existing['id'] as String;
    final current = await _businessReportOn(
      db,
      BusinessReport.overview,
      preview.period,
    );
    final now = access.clock.milliseconds;
    final snapshot = _encodeClose(current);
    if (!current.activeAtCutoff ||
        now < current.end ||
        current.start != preview.start ||
        current.end != preview.end ||
        current.zone != preview.zone ||
        current.cutover != preview.cutover ||
        current.currency.code != preview.currency.code ||
        snapshot != _encodeClose(preview)) {
      throw _periodCloseInvalid;
    }
    if ((await db.rawQuery(
      '''SELECT 1 FROM finance_period_closes
      WHERE period_start<? AND period_end>? LIMIT 1''',
      [current.end, current.start],
    )).isNotEmpty) {
      throw _periodCloseInvalid;
    }
    final id = FinanceService._ids.next().value;
    await db.insert('finance_period_closes', {
      'id': id,
      'first_day': current.period.first.iso,
      'last_day': current.period.last.iso,
      'period_start': current.start,
      'period_end': current.end,
      'time_zone': current.zone,
      'currency_code': current.currency.code,
      'currency_scale': current.currency.scale,
      'store_name': current.store,
      'cutover': current.cutover,
      'recorded_at': now,
      'actor': 'owner',
      'basis': 1,
      'snapshot': snapshot,
    });
    final audit = FinanceService._ids.next();
    await access.audit(
      db,
      'finance_period_closed',
      entityId: id,
      eventId: audit,
    );
    if (access.database.schemaVersion >= businessRefinementVersion) {
      final encoded = jsonDecode(snapshot) as Map<String, dynamic>;
      final watermark =
          (await db.rawQuery(
                'SELECT coalesce(max(sequence),0) AS n FROM finance_entries',
              )).single['n']
              as int;
      await db.insert('finance_period_confirmations', {
        'close_id': id,
        'audit_id': audit.value,
        'basis': 2,
        'journal_watermark': watermark,
        'source_basis': jsonEncode([
          id,
          current.period.first.iso,
          current.period.last.iso,
          current.start,
          current.end,
          current.zone,
          current.currency.code,
          current.currency.scale,
          current.store,
          current.cutover,
          now,
          'owner',
          watermark,
        ]),
        'metrics': jsonEncode(encoded['rows']),
        'coverage': jsonEncode(encoded['coverage']),
        'funds': jsonEncode([
          for (final balance in current.balances)
            [
              balance.key,
              balance.kind,
              balance.closingKnown,
              balance.opening.toString(),
              balance.inflow.toString(),
              balance.outflow.toString(),
              balance.adjustment.toString(),
              balance.closing.toString(),
            ],
        ]),
      });
    }
    return id;
  }, proof: proof);

  Future<BusinessReportSnapshot?> closedBusinessPeriod(
    BusinessReportSnapshot current,
  ) => _read((db) async {
    if (!periodClosingSupported ||
        current.report != BusinessReport.overview ||
        current.generation != access.database.generation ||
        current.session != access.generation) {
      return null;
    }
    final row = await _periodCloseOn(db, current.start, current.end);
    if (row == null) return null;
    final (rows, coverage) = decodeBusinessClose(row['snapshot'] as String);
    return BusinessReportSnapshot(
      report: BusinessReport.overview,
      period: (
        first: CalendarDate(row['first_day'] as String),
        last: CalendarDate(row['last_day'] as String),
      ),
      filter: emptyBusinessFilter,
      start: row['period_start'] as int,
      end: row['period_end'] as int,
      generated: row['recorded_at'] as int,
      cutover: row['cutover'] as int,
      zone: row['time_zone'] as String,
      store: row['store_name'] as String,
      currency: CurrencyPolicy.forCode(row['currency_code'] as String),
      generation: current.generation,
      session: current.session,
      revision: current.revision,
      flags: current.flags,
      rows: List.unmodifiable(rows),
      balances: const [],
      groups: const [],
      categories: const {},
      accounts: const {},
      coverage: coverage,
      matchedTransfers: BigInt.zero,
      closeId: row['id'] as String,
      closeBasis:
          access.database.schemaVersion >= businessRefinementVersion &&
              (await db.query(
                'finance_period_confirmations',
                columns: ['close_id'],
                where: 'close_id=?',
                whereArgs: [row['id']],
              )).isNotEmpty
          ? 2
          : 1,
    );
  });
}

Future<Map<String, Object?>?> _periodCloseOn(
  DatabaseExecutor db,
  int start,
  int end,
) async => (await db.query(
  'finance_period_closes',
  where: 'period_start=? AND period_end=?',
  whereArgs: [start, end],
)).singleOrNull;

String _encodeClose(BusinessReportSnapshot snapshot) => jsonEncode({
  'rows': [
    for (final row in snapshot.rows)
      [row.metric.name, row.state.name, row.micros?.toString(), row.count],
  ],
  'coverage': switch (snapshot.coverage) {
    final coverage? => [
      coverage.status.name,
      coverage.knownActivityMinor.toString(),
      coverage.activityMinor.toString(),
      coverage.coverageTenths,
    ],
    null => null,
  },
});

/// Frozen reporting version 1 serializes monetary aggregates as decimal text.
/// This parser is also used by staged restore before the workspace is promoted.
(List<BusinessMetricRow>, BusinessCoverage?) decodeBusinessClose(
  String encoded,
) {
  const invalid = FormatException('backupFinanceInvalid');
  final decoded = jsonDecode(encoded);
  if (decoded is! Map || decoded['rows'] is! List) throw invalid;
  final rows = <BusinessMetricRow>[];
  final metrics = <BusinessMetric>{};
  for (final raw in decoded['rows'] as List) {
    if (raw case [
      final String key,
      final String stateKey,
      final String? money,
      final int count,
    ]) {
      final metric = BusinessMetric.values.asNameMap()[key];
      final state = BusinessValueState.values.asNameMap()[stateKey];
      final micros = money == null ? null : BigInt.tryParse(money);
      if (metric == null ||
          state == null ||
          !metrics.add(metric) ||
          count < 0 ||
          (micros == null) != (state == BusinessValueState.unknown) ||
          (micros == null ? money != null : micros.toString() != money)) {
        throw invalid;
      }
      rows.add((metric: metric, state: state, micros: micros, count: count));
    } else {
      throw invalid;
    }
  }
  if (!metrics.containsAll({
    BusinessMetric.sales,
    BusinessMetric.cost,
    BusinessMetric.gross,
    BusinessMetric.result,
  })) {
    throw invalid;
  }
  final amounts = {for (final row in rows) row.metric: row.micros};
  final sales =
      amounts[BusinessMetric.knownSales] ?? amounts[BusinessMetric.sales];
  final cost = amounts[BusinessMetric.cost];
  final gross = sales == null || cost == null ? null : sales - cost;
  if (amounts[BusinessMetric.gross] != gross) throw invalid;
  BigInt amount(BusinessMetric metric) => amounts[metric] ?? BigInt.zero;
  final result = gross == null
      ? null
      : gross +
            amount(BusinessMetric.administration) +
            amount(BusinessMetric.income) -
            amount(BusinessMetric.expense) -
            amount(BusinessMetric.fee) -
            amount(BusinessMetric.writeDown) -
            amount(BusinessMetric.stockLoss);
  if (amounts[BusinessMetric.result] != result) throw invalid;
  if (decoded['coverage'] case [
    final String key,
    final String known,
    final String total,
    final int? tenths,
  ]) {
    final status = ReportProfitStatus.values.asNameMap()[key];
    final knownAmount = BigInt.tryParse(known), amount = BigInt.tryParse(total);
    if (status == null ||
        knownAmount == null ||
        amount == null ||
        knownAmount < BigInt.zero ||
        amount < knownAmount ||
        tenths != ReportCostCoverage.activityTenths(knownAmount, amount)) {
      throw invalid;
    }
    return (
      rows,
      (
        status: status,
        knownActivityMinor: knownAmount,
        activityMinor: amount,
        coverageTenths: tenths,
      ),
    );
  }
  throw invalid;
}
