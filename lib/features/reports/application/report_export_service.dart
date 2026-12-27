import '../../tax/application/tax_report.dart';
import '../../pricing/domain/pricing_sale_facts.dart';
import '../../loyalty/application/loyalty_admin.dart';
import '../../loyalty/application/loyalty_tiers.dart';
import '../../loyalty/application/loyalty_service.dart';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import '../../../data/database/database_gate.dart';
import 'report_work_gate.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' show DatabaseExecutor;
import 'package:uuid/uuid.dart';
import '../../../core/domain/value_types.dart';
import '../../../data/database/database_coordinator.dart';
import '../../../data/database/encrypted_database.dart';
import '../../../data/repositories/sqlite_reports_repository.dart';
import '../../management/application/management_service.dart';
import '../domain/grouped_profit.dart';
import '../domain/report_models.dart';
import '../domain/report_profit.dart';
import 'report_file_writer.dart';
import 'report_workbook.dart';

final class ReportExportCancelled implements Exception {
  const ReportExportCancelled();
}

final class ReportExportControl {
  bool cancelled = false;
  int rows = 0;
  void cancel() => cancelled = true;
  void check() {
    if (cancelled) throw const ReportExportCancelled();
  }
}

final class ReportArtifact {
  const ReportArtifact(
    Directory directory,
    File file, {
    this.accessGeneration,
    this.databaseGeneration,
  }) : _directory = directory,
       _file = file,
       browserCsv = null;

  const ReportArtifact.browser(
    this.browserCsv, {
    required this.accessGeneration,
    required this.databaseGeneration,
  }) : _directory = null,
       _file = null;

  final Directory? _directory;
  final File? _file;
  final Uint8List? browserCsv;
  Directory get directory => _directory!;
  File get file => _file!;
  final int? accessGeneration, databaseGeneration;

  /// A new unlock or replaced store cannot release an older protected export.
  void requireCurrent(ManagementService access) {
    if (accessGeneration != null && accessGeneration != access.generation ||
        databaseGeneration != null &&
            databaseGeneration != access.database.generation) {
      throw StateError('reportSessionChanged');
    }
  }

  Future<void> dispose() async {
    final directory = _directory;
    if (directory != null && await directory.exists()) {
      await directory.delete(recursive: true);
    }
  }
}

/// All sections use one consistent database view. On encrypted native stores,
/// CSV formatting uses a private, encrypted copy after the live lease ends.
final class ReportExportService {
  const ReportExportService(this.database, this.access, {this.workGate});
  final DatabaseGate? workGate;
  final DatabaseCoordinator database;
  final ManagementService access;
  static String decimal(int minor, int scale) {
    final digits = minor.abs().toString().padLeft(scale + 1, '0');
    return '${minor < 0 ? '-' : ''}${scale == 0 ? digits : '${digits.substring(0, digits.length - scale)}.${digits.substring(digits.length - scale)}'}';
  }

  static String _profitStatus(ReportCostCoverage coverage) =>
      coverage.status == ReportProfitStatus.noActivity
      ? 'no_activity'
      : coverage.status.name;

  static Map<String, Object?> _coverageValues(ReportCostCoverage coverage) => {
    'known_sales_minor': coverage.knownSalesMinor,
    'unknown_sales_minor': coverage.unknownSalesMinor,
    'known_cost_micros': coverage.knownCostMicros,
    'partial_profit_micros': coverage.partialProfitMicros,
    'coverage_percent': coverage.coverageTenths,
    'known_activity_minor': coverage.knownActivityMinor,
    'sales_activity_minor': coverage.activityMinor,
  };

  Future<void> _readReportView(
    Directory? directory,
    bool xlsx,
    ReportExportControl control, {
    required void Function() requireCurrent,
    required Future<void> Function(DatabaseExecutor) read,
  }) async {
    if (directory == null || xlsx || database.encryption == null) {
      await database.read((db) => db.transaction(read, exclusive: false));
      return;
    }
    final snapshot = await Directory(
      p.join(directory.path, 'snapshot'),
    ).create();
    final path = p.join(snapshot.path, 'report.db');
    // A process restart cannot reopen this temporary database. Its key is
    // never persisted or derived from the store's long-lived key.
    final random = Random.secure();
    final key = List.generate(
      32,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    try {
      await database.read((source) async {
        control.check();
        requireCurrent();
        await access.authorize(source);
        await EncryptedDatabase.export(source, path, key);
        control.check();
        requireCurrent();
        await access.authorize(source);
      });
      final copy = await EncryptedDatabase.openFile(path, key, readOnly: true);
      try {
        await read(copy);
      } finally {
        await copy.close();
      }
    } finally {
      await snapshot.delete(recursive: true);
    }
  }

  Future<ReportArtifact> create(
    ReportFilter filter, {
    required bool xlsx,
    ReportProfitPeriod? profitPeriod,
    GroupProfitScope? grouped,
    String language = 'en',
    required ReportExportControl control,
    void Function(int rows)? progress,
    Future<void> Function()? testPage,
  }) {
    final grant = access.generation, generation = database.generation;
    return (workGate ?? defaultReportWorkGate()).run(() async {
      await access.authorizeCurrent();
      if (grant != access.generation || generation != database.generation) {
        throw StateError('reportSessionChanged');
      }
      return _create(
        filter,
        xlsx: xlsx,
        profitPeriod: profitPeriod,
        grouped: grouped,
        language: language,
        control: control,
        grant: grant,
        generation: generation,
        progress: progress,
        testPage: testPage,
      );
    });
  }

  Future<ReportArtifact> _create(
    ReportFilter filter, {
    required bool xlsx,
    required ReportProfitPeriod? profitPeriod,
    required GroupProfitScope? grouped,
    required String language,
    required ReportExportControl control,
    required int grant,
    required int generation,
    void Function(int rows)? progress,
    Future<void> Function()? testPage,
  }) async {
    if (grouped != null && grouped.filter != filter) {
      throw ArgumentError('Grouped profit filter mismatch');
    }
    void requireCurrent() {
      if (database.generation != generation || access.generation != grant) {
        throw StateError('reportSessionChanged');
      }
    }

    if (kIsWeb && xlsx) throw UnsupportedError('browserCsvOnly');
    final exportId = const Uuid().v4();
    final directory = kIsWeb
        ? null
        : await Directory(
            p.join(p.dirname(database.databasePath), 'm51_report_$exportId'),
          ).create();
    final writer = directory == null
        ? ReportFileWriter.browserCsv()
        : ReportFileWriter(directory, xlsx);
    final book = xlsx ? ReportWorkbook(writer, language) : null;
    var succeeded = false;
    try {
      await _readReportView(
        directory,
        xlsx,
        control,
        requireCurrent: requireCurrent,
        read: (sql) async {
          requireCurrent();
          await access.authorize(sql);
          final settings = (await sql.query(
            'store_settings',
            where: 'id=1',
          )).single;
          final currency = CurrencyPolicy.forCode(
            settings['currency_code'] as String,
          );
          final zone = settings['time_zone'] as String;
          final now = access.clock.now.toUtc();
          final captured = now.toIso8601String();
          final common = <String, Object?>{
            'currency': currency.code,
            'scale': currency.scale,
            'zone': zone,
            'captured_utc': captured,
            'period_start_utc': DateTime.fromMillisecondsSinceEpoch(
              filter.start.milliseconds,
              isUtc: true,
            ).toIso8601String(),
            'period_end_exclusive_utc': DateTime.fromMillisecondsSinceEpoch(
              filter.end.milliseconds,
              isUtc: true,
            ).toIso8601String(),
          };
          void add(String section, Map<String, Object?> row) {
            control.check();
            writer.add(
              book == null
                  ? {
                      ...common,
                      'section': section,
                      ...row,
                      if (row['coverage_percent'] case final int tenths)
                        'coverage_percent': decimal(tenths, 1),
                    }
                  : book.periodRow(
                      {'currency': currency.code, ...row},
                      zone,
                      currency.scale,
                    ),
            );
            control.rows++;
          }

          Future<void> start(String name) => book == null
              ? writer.start(name)
              : writer.start(
                  book.periodSheet(name),
                  table: book.periodColumns(name),
                );

          Future<void> page() async {
            await writer.flush();
            await Future<void>.delayed(Duration.zero);
            control.check();
            requireCurrent();
            await access.authorize(sql);
            progress?.call(control.rows);
            await testPage?.call();
          }

          Future<void> groupedSheet(GroupProfitScope scope) async {
            control.check();
            final sheet = switch (scope.grouping) {
              ProfitGrouping.product => 'Profit by product',
              ProfitGrouping.category => 'Profit by category',
              ProfitGrouping.supplier => 'Profit by supplier',
            };
            final section = 'profit_by_${scope.grouping.name}';
            await start(sheet);
            await SqliteReportsRepository.exportGroupedProfitDatabase(
              sql,
              scope,
              currency,
              schema: database.schemaVersion,
              writePage: (rows) async {
                for (final row in rows) {
                  final unassigned = scope.grouping == ProfitGrouping.supplier;
                  add(section, {
                    'group_id': row.id,
                    'name':
                        row.name ??
                        book?.t(
                          unassigned
                              ? 'm56UnattributedSupplier'
                              : 'm56NoCategory',
                        ),
                    'amount_minor': row.revenueMinor,
                    'amount_decimal': decimal(row.revenueMinor, currency.scale),
                    'cost_micros': row.costMicros,
                    'gross_profit_micros': row.grossProfitMicros,
                    'cost_status': _profitStatus(row.coverage),
                    ..._coverageValues(row.coverage),
                  });
                }
                if (rows.isEmpty) add(section, {'cost_status': 'no_activity'});
                await page();
              },
            );
          }

          if (book == null) {
            await writer.start('Summary');
          } else {
            final first = access.clock
                .dateAt(filter.start.milliseconds, zone)
                .iso;
            final last = access.clock
                .dateAt(filter.end.milliseconds - 1, zone)
                .iso;
            final person = filter.customerId;
            final customers = person == null
                ? const <Map<String, Object?>>[]
                : await sql.query(
                    'customers',
                    columns: ['name'],
                    where: 'id=?',
                    whereArgs: [person.value],
                    limit: 1,
                  );
            final customerLabel = person == null
                ? book.t('m4AllCustomers')
                : customers.singleOrNull?['name'] ?? person.value;
            final title = book.label('Laporan Penjualan', 'Sales Report');
            final range = book.label('sampai', 'through');
            final filterToken = person == null
                ? book.label('Semua-Pelanggan', 'All-Customers')
                : book.label('Pelanggan-Terpilih', 'Selected-Customer');
            writer.filename =
                '${title.replaceAll(' ', '-')}_$first-$range-${last}_${filterToken}_${ReportWorkbook.stamp(now, zone)}-${exportId.substring(0, 6)}.xlsx';
            await book.startSummary();
            book.fact(title, currency.code);
            book.fact(book.t('m4SelectPeriod'), '$first – $last');
            book.fact(
              book.label('Mulai periode', 'Period start'),
              ReportWorkbook.date(first, zone),
            );
            book.fact(
              book.label('Akhir periode (inklusif)', 'Period end (inclusive)'),
              ReportWorkbook.date(last, zone),
            );
            book.fact(
              book.label('Waktu ekspor lokal', 'Local export time'),
              ReportWorkbook.date(captured, zone),
            );
            book.fact(book.label('Zona waktu toko', 'Store time zone'), zone);
            book.fact(book.label('Pelanggan', 'Customer'), customerLabel);
            book.fact(
              book.label('Stok saat ekspor', 'Stock at export'),
              ReportWorkbook.date(captured, zone),
            );
            book.fact(
              book.label('Cakupan saldo', 'Balance scope'),
              book.t('m4CurrentSnapshot'),
            );
            book.fact(
              book.label('Presisi Excel', 'Excel precision'),
              book.label(
                'Nominal di atas 15 digit signifikan disimpan sebagai teks.',
                'Amounts above 15 significant digits are kept as text.',
              ),
            );
          }
          if (grouped != null) {
            if (book == null) {
              add('summary', {
                'metric': 'customer_filter',
                'value': filter.customerId?.value ?? 'ALL',
              });
              add('summary', {
                'metric': 'group_search',
                'value': grouped.search,
              });
            } else if (grouped.search.isNotEmpty) {
              book.fact(book.t('m573GroupSearch'), grouped.search);
            }
            await page();
            await groupedSheet(grouped);
            return;
          }
          final summary = await SqliteReportsRepository.summaryDatabase(
            sql,
            filter,
            access.clock.dateAt(now.millisecondsSinceEpoch, zone).iso,
          );
          final metrics = <String, (Object?, String)>{
            'net_sales': (summary.salesMinor.toString(), 'minor'),
            if (summary.paymentFees case final fees?
                when fees.hasItemizedFees) ...{
              'administration_net': (fees.adminNet, 'minor'),
              'administration_reduced': (fees.adminReduced, 'minor'),
              'processing_fee_estimated': (fees.estimatedFee, 'minor'),
              'processing_fee_unknown_gross': (fees.unknownGross, 'minor'),
              'estimated_net_receipts': (fees.estimatedNet, 'minor'),
              if (fees.hasRefundFees) ...{
                'refund_processing_fees_confirmed_minor': (
                  fees.confirmedRefundFees,
                  'minor',
                ),
                'refund_processing_fees_unknown_count': (
                  fees.unknownRefundFees,
                  'count',
                ),
              },
              'gross_profit_after_estimated_processing_micros': (
                summary.profitAfterFeesMicros,
                'millionth_minor',
              ),
            },
            'cost': (summary.costMicros?.toString() ?? '', 'millionth_minor'),
            'gross_profit': (
              summary.grossProfitMicros?.toString() ?? '',
              'millionth_minor',
            ),
            if (profitPeriod != null || summary.writeDownMicros != 0)
              'quarantine_write_down': (
                summary.writeDownMicros?.toString() ?? '',
                'millionth_minor',
              ),
            'net_payments': (summary.paymentsMinor.toString(), 'minor'),
            'checkout_payments': (
              summary.checkoutPaymentsMinor.toString(),
              'minor',
            ),
            'repayments': (summary.repaymentsMinor.toString(), 'minor'),
            'sale_refunds': (summary.refundsMinor.toString(), 'minor'),
            'unknown_payments': (
              summary.unknownPaymentsMinor.toString(),
              'minor',
            ),
            'current_receivables': (
              summary.receivablesMinor.toString(),
              'minor',
            ),
            'incomplete_cost_events': (summary.incompleteSaleEvents, 'count'),
            'incomplete_inventory_products': (
              summary.incompleteInventoryProducts,
              'count',
            ),
            'sale_count': (summary.saleCount, 'count'),
            'reversal_count': (summary.returnCount, 'count'),
            'current_inventory_value': (
              summary.inventoryMicros?.toString() ?? '',
              'millionth_minor',
            ),
            'current_stock': (summary.inventoryQuantity, 'pcs'),
            'current_expired': (summary.expiredQuantity, 'pcs'),
            'customer_filter': (filter.customerId?.value ?? 'ALL', 'id'),
            'profit_status': (_profitStatus(summary.coverage), 'status'),
            for (final entry in _coverageValues(summary.coverage).entries)
              entry.key: (
                entry.value,
                switch (entry.key) {
                  'coverage_percent' => 'percent',
                  _ when entry.key.endsWith('_minor') => 'minor',
                  _ => 'millionth_minor',
                },
              ),
          };
          const labels = {
            'net_sales': 'm4NetSales',
            'administration_net': 'm513Admin',
            'administration_reduced': 'm513AdminReturned',
            'processing_fee_estimated': 'm513Fees',
            'processing_fee_unknown_gross': 'm513FeeCoverage',
            'estimated_net_receipts': 'm513Net',
            'refund_processing_fees_confirmed_minor': 'm513ConfirmedRefundFees',
            'refund_processing_fees_unknown_count': 'm513UnknownRefundFees',
            'gross_profit_after_estimated_processing_micros': 'm513AfterFees',
            'cost': 'm3CostSnapshot',
            'gross_profit': 'm4GrossProfit',
            'quarantine_write_down': 'm54ProfitWriteDown',
            'net_payments': 'm4NetPayments',
            'checkout_payments': 'm4CheckoutPayments',
            'repayments': 'm4Repayments',
            'sale_refunds': 'm54RefundSettled',
            'unknown_payments': 'm4UnknownPayments',
            'current_receivables': 'm4CurrentReceivables',
            'incomplete_cost_events': 'm53IncompleteSaleEvents',
            'incomplete_inventory_products': 'm53IncompleteInventoryProducts',
            'sale_count': 'm4SalesCount',
            'reversal_count': 'm4ReturnsCount',
            'current_inventory_value': 'm4InventoryValue',
            'current_stock': 'm4PhysicalStock',
            'current_expired': 'm4ExpiredStock',
            'profit_status': 'm573ProfitStatus',
            ...profitCoverageLabels,
          };
          for (final e in metrics.entries) {
            if (book == null) {
              add('summary', {
                'metric': e.key,
                'value': e.value.$2 == 'percent' && e.value.$1 != null
                    ? decimal(e.value.$1 as int, 1)
                    : e.value.$1,
                'unit': e.value.$2,
              });
            } else if (labels[e.key] case final key?) {
              final fraction = switch (e.value.$2) {
                'minor' => currency.scale,
                'millionth_minor' => currency.scale + 6,
                'percent' => 1,
                _ => 0,
              };
              book.fact(
                book.t(key),
                e.value.$2 == 'status'
                    ? book.profitStatus(e.value.$1 as String)
                    : ReportWorkbook.number(
                        e.value.$1,
                        decimals: fraction,
                        currency: e.value.$2.endsWith('minor')
                            ? currency.code
                            : null,
                      ),
                currency: e.value.$2.endsWith('minor') ? currency.code : null,
              );
              control.rows++;
            }
          }
          await page();
          final interval =
              profitPeriod ?? (book == null ? null : ReportProfitPeriod.month);
          if (interval != null) {
            final calendar = ReportProfitCalendar(
              filter,
              interval,
              access.clock,
              zone,
            );
            await start('Gross profit');
            for (var index = 0; index < calendar.pages; index++) {
              control.check();
              final buckets = await SqliteReportsRepository.profitPageDatabase(
                sql,
                calendar,
                currency,
                database.schemaVersion,
                index,
              );
              for (final bucket in buckets.buckets) {
                final range = bucket.range;
                add('gross_profit', {
                  'kind': interval.name,
                  'bucket_first_local': range.first.iso,
                  'bucket_last_local': range.last.iso,
                  'period_start_utc': range.start.dateTime.toIso8601String(),
                  'period_end_exclusive_utc': range.end.dateTime
                      .toIso8601String(),
                  'amount_minor': BigInt.from(bucket.salesMinor),
                  'amount_decimal': decimal(bucket.salesMinor, currency.scale),
                  'cost_micros': bucket.costMicros?.toString(),
                  'gross_profit_micros': bucket.grossProfitMicros,
                  'write_down_micros': bucket.writeDownMicros?.toString(),
                  'cost_status': _profitStatus(bucket.coverage),
                  ..._coverageValues(bucket.coverage),
                });
              }
              await page();
            }
          }
          if (book == null && database.schemaVersion >= 72) {
            await start('Tax');
            Map<String, Object?>? after;
            while (true) {
              final rows = await TaxReport.page(sql, filter, after: after);
              for (final row in rows) {
                add('tax', TaxReport.csv(row));
              }
              await page();
              if (rows.length < 50) break;
              after = rows.last;
            }
          }
          for (final section in ReportSection.values) {
            await start(section == ReportSection.sales ? 'Sales' : 'Payments');
            final selection = filter.withSection(section);
            ReportCursor? cursor;
            while (true) {
              final query = reportEventsQuery(
                selection,
                cursor,
                100,
                costKnowledge: database.schemaVersion >= 17,
                saleReturns: database.schemaVersion >= 41,
                administration: database.schemaVersion >= 70,
                taxes: database.schemaVersion >= 72,
                saleRefunds: database.schemaVersion >= 42,
              );
              final entries = (await sql.rawQuery(
                query.sql,
                query.arguments,
              )).take(100).map(ReportEntry.new).toList();
              if (entries.isEmpty) break;
              for (final row in entries) {
                add(section.name, {
                  'event_id': row.id.value,
                  'sale_id': row.saleId?.value,
                  'created_utc': DateTime.fromMillisecondsSinceEpoch(
                    row.createdAt,
                    isUtc: true,
                  ).toIso8601String(),
                  'kind': row.isReversal ? 'reversal' : row.origin,
                  'origin': row.origin,
                  'reversed': row.reversed ? 1 : 0,
                  'amount_minor': row.amountMinor.toString(),
                  'amount_decimal': decimal(row.amountMinor, currency.scale),
                  'cost_micros': row.costMicros?.toString(),
                  if (row.isSaleReturn)
                    'write_down_micros': row.writeDownMicros?.toString(),
                  'cost_status': row.costMicros == null
                      ? 'incomplete'
                      : 'complete',
                  'customer': row.customerName,
                  'reason': row.reason,
                });
              }
              final last = entries.last, first = entries.first;
              cursor = ReportCursor(
                last.createdAt,
                last.kind,
                last.id.value,
                cursor?.upperCreatedAt ?? first.createdAt,
                cursor?.upperKind ?? first.kind,
                cursor?.upperId ?? first.id.value,
                selection,
                0,
              );
              await page();
            }
          }
          final exportSchema = database.schemaVersion;
          if (exportSchema >= 69) {
            final program = await LoyaltyService.programOn(sql);
            final hasLedger = (await sql.query(
              'loyalty_ledger',
              columns: ['id'],
              limit: 1,
            )).isNotEmpty;
            if (hasLedger) {
              await start('Loyalty events');
              List<Object?>? after;
              while (true) {
                final rows = await sql.query(
                  'loyalty_ledger',
                  where:
                      'created_at>=? AND created_at<? '
                      '${filter.customerId == null ? '' : 'AND member_id=? '}${after == null ? '' : 'AND (created_at,id)>(?,?)'}',
                  whereArgs: [
                    filter.start.milliseconds,
                    filter.end.milliseconds,
                    if (filter.customerId != null) filter.customerId!.value,
                    ...?after,
                  ],
                  orderBy: 'created_at,id COLLATE BINARY',
                  limit: 100,
                );
                if (rows.isEmpty) break;
                for (final row in rows) {
                  add('loyalty_events', {
                    'event_id': row['id'],
                    'sale_id': row['sale_transaction_id'],
                    'member_id': row['member_id'],
                    'created_utc': DateTime.fromMillisecondsSinceEpoch(
                      row['created_at'] as int,
                      isUtc: true,
                    ).toIso8601String(),
                    'kind': row['kind'],
                    'loyalty_points': row['points'],
                    'reason': row['reason'],
                  });
                }
                after = [rows.last['created_at'], rows.last['id']];
                await page();
              }
            }
            if (hasLedger || program.points.enabled || program.tiers.enabled) {
              await start('Loyalty balances');
              final counted = <String?, int>{};
              final asOf = access.clock.milliseconds;
              String? after;
              while (true) {
                final members = await sql.query(
                  'customers',
                  columns: ['id', 'is_deleted'],
                  where:
                      'id>? AND (is_deleted=0 OR EXISTS(SELECT 1 FROM loyalty_accounts a WHERE a.member_id=customers.id) '
                      'OR EXISTS(SELECT 1 FROM loyalty_sales s WHERE s.member_id=customers.id)) '
                      '${filter.customerId == null ? '' : 'AND id=?'}',
                  whereArgs: [
                    after ?? '',
                    if (filter.customerId != null) filter.customerId!.value,
                  ],
                  orderBy: 'id COLLATE BINARY',
                  limit: 100,
                );
                if (members.isEmpty) break;
                for (final row in members) {
                  final member = row['id'] as String;
                  final tier = program.tiers.enabled && row['is_deleted'] == 0
                      ? (await LoyaltyTiers.evaluate(
                          sql,
                          program,
                          member,
                          asOf,
                          zone,
                        )).tier?.name
                      : null;
                  if (program.tiers.enabled && row['is_deleted'] == 0) {
                    counted.update(tier, (n) => n + 1, ifAbsent: () => 1);
                  }
                  add('loyalty_balances', {
                    'member_id': member,
                    'tier': tier,
                    'loyalty_balance': await LoyaltyService.balanceOn(
                      sql,
                      member,
                      asOf,
                    ),
                    'pending_points': await LoyaltyAdmin.pendingOn(sql, member),
                  });
                }
                after = members.last['id'] as String;
                await page();
              }
              if (program.tiers.enabled) {
                await start('Loyalty tiers');
                for (final entry in counted.entries) {
                  add('loyalty_tiers', {
                    'tier': entry.key,
                    'value': entry.value,
                  });
                }
                await page();
              }
            }
          }
          await start('Items');
          List<Object?>? cursor;
          while (true) {
            final rows = await sql.rawQuery(
              '''SELECT i.*,s.created_at,s.customer_name_snapshot,
            EXISTS(SELECT 1 FROM sale_transaction_reversals r WHERE r.sale_transaction_id=s.id) AS reversed
            FROM sale_transaction_items i
            JOIN sale_transactions s ON s.id=i.sale_transaction_id WHERE s.created_at>=? AND s.created_at<?
            ${filter.customerId == null ? '' : 'AND s.customer_id=?'}
            ${cursor == null ? '' : 'AND (s.created_at,s.id,i.id)>(?,?,?)'}
            ORDER BY s.created_at,s.id COLLATE BINARY,i.id COLLATE BINARY LIMIT 100''',
              [
                filter.start.milliseconds,
                filter.end.milliseconds,
                if (filter.customerId != null) filter.customerId!.value,
                ...?cursor,
              ],
            );
            if (rows.isEmpty) break;
            for (final row in rows) {
              add('items', {
                'event_id': row['id'],
                'sale_id': row['sale_transaction_id'],
                'created_utc': DateTime.fromMillisecondsSinceEpoch(
                  row['created_at'] as int,
                  isUtc: true,
                ).toIso8601String(),
                'product_id': row['product_id'],
                'kind': 'original_sale_item',
                'reversed': row['reversed'],
                'sku': row['sku_snapshot'],
                'barcode': row['barcode_snapshot'],
                'name': row['product_name_snapshot'],
                'quantity': row['quantity'],
                'base_unit': row['base_unit_snapshot'] ?? 'pcs',
                'price_minor': '${row['unit_price_rupiah']}',
                'amount_minor': '${row['total_rupiah']}',
                'amount_decimal': decimal(
                  row['total_rupiah'] as int,
                  currency.scale,
                ),
                'cost_micros': row['cost_complete'] == 0
                    ? null
                    : row['cost_micros'],
                'cost_status': row['cost_complete'] == 0
                    ? 'incomplete'
                    : 'complete',
                'pricing_mode': row['pricing_mode'],
                'stock_tracking': row['stock_tracking_snapshot'] == 0
                    ? 'untracked'
                    : 'tracked',
                'cost_basis': row['stock_tracking_snapshot'] == 0
                    ? 'reference_purchase_per_unit'
                    : 'moving_weighted_average',
                'gross_minor': row['gross_minor']?.toString(),
                'discount_minor': row['discount_minor']?.toString(),
                if (row['adaptive_price_json'] case final String snapshot
                    when exportSchema >= 69)
                  ...loyaltyExportFields(snapshot),
                'promo_snapshot': row['promo_snapshot_json'],
                'customer': row['customer_name_snapshot'],
              });
            }
            final last = rows.last;
            cursor = [
              last['created_at'],
              last['sale_transaction_id'],
              last['id'],
            ];
            await page();
          }
          await start('Current inventory');
          String? productCursor;
          while (true) {
            final rows = await sql.rawQuery(
              '''SELECT id,sku,barcode,name,stock_quantity,pack_size,base_unit_label,pack_label,size_milli,size_unit,
            shelf_location,product_note,is_deleted,inventory_value_micros ${database.schemaVersion >= 25 ? ',size_ons_milli' : ''} ${database.schemaVersion >= 17 ? ',cost_complete' : ''} ${database.schemaVersion >= 14 ? ',stock_tracking_enabled,reference_cost_micros' : ''} FROM products
            ${productCursor == null ? '' : 'WHERE id COLLATE BINARY>?'} ORDER BY id COLLATE BINARY LIMIT 100''',
              [?productCursor],
            );
            if (rows.isEmpty) break;
            for (final row in rows) {
              add('current_inventory', {
                'product_id': row['id'],
                'sku': row['sku'],
                'barcode': row['barcode'],
                'name': row['name'],
                'stock_pcs': row['stock_tracking_enabled'] == 0
                    ? '999 — Stok fiktif (tidak dilacak)'
                    : row['stock_quantity'],
                'stock_base_quantity': row['stock_tracking_enabled'] == 0
                    ? null
                    : row['stock_quantity'],
                'stock_tracking': row['stock_tracking_enabled'] == 0
                    ? 'untracked'
                    : 'tracked',
                'cost_basis': row['stock_tracking_enabled'] == 0
                    ? 'reference_purchase_per_unit'
                    : 'moving_weighted_average',
                'pcs_per_pack': row['pack_size'],
                'base_unit': row['base_unit_label'],
                'pack_label': row['pack_label'],
                'size_milli': row['size_ons_milli'] ?? row['size_milli'],
                'size_unit': row['size_ons_milli'] != null
                    ? 'ons (100 g)'
                    : row['size_unit'],
                'shelf': row['shelf_location'],
                'note': row['product_note'],
                'archived': row['is_deleted'],
                'cost_status': row['cost_complete'] == 0
                    ? 'incomplete'
                    : 'complete',
                'cost_micros': row['cost_complete'] == 0
                    ? null
                    : row['stock_tracking_enabled'] == 0
                    ? '—'
                    : '${row['inventory_value_micros']}',
              });
            }
            productCursor = rows.last['id'] as String;
            await page();
          }
          for (final grouping in ProfitGrouping.values) {
            await groupedSheet((
              filter: filter,
              grouping: grouping,
              search: '',
            ));
          }
          if (summary.paymentFees case final fees?
              when fees.hasItemizedFees && fees.methods.isNotEmpty) {
            final metrics = [
              ('gross_minor', 'm513Gross'),
              ('estimated_fee_minor', 'm513Fees'),
              ('unknown_fee_gross_minor', 'm513FeeCoverage'),
              ('estimated_net_minor', 'm513Net'),
              ('refunded_minor', 'm54RefundSettled'),
              ('reversed_minor', 'm513Correction'),
              if (fees.hasRefundFees) ...[
                (
                  'refund_processing_fees_confirmed_minor',
                  'm513ConfirmedRefundFees',
                ),
                (
                  'refund_processing_fees_unknown_count',
                  'm513UnknownRefundFees',
                ),
              ],
            ];
            if (book != null) {
              await writer.start(
                book.t('m513Methods'),
                table: [
                  book.c('group_id', 'ID metode', 'Method ID', 24),
                  book.c('name', 'Nama metode', 'Method name', 32),
                  for (final (key, label) in metrics)
                    (key: key, label: book.t(label), width: 24),
                  book.c('currency', 'Mata uang', 'Currency'),
                ],
              );
            }
            for (final (index, method) in fees.methods.indexed) {
              control.check();
              final name = method.id == null
                  ? book?.t('m513Unknown') ?? ''
                  : method.name;
              final amounts = [
                method.gross,
                method.estimatedFee,
                method.unknownGross,
                method.estimatedNet,
                method.refunds,
                method.reversals,
                if (fees.hasRefundFees) ...[
                  method.confirmedRefundFees,
                  method.unknownRefundFees,
                ],
              ];
              if (book == null) {
                for (final (i, metric) in metrics.indexed) {
                  add('payment_methods', {
                    'group_id': method.id,
                    'name': name,
                    'metric': metric.$1,
                    'value': amounts[i],
                    'unit': metric.$1.endsWith('_count') ? 'count' : 'minor',
                  });
                }
              } else {
                writer.add({
                  'group_id': method.id,
                  'name': name,
                  'currency': currency.code,
                  for (final (i, metric) in metrics.indexed)
                    metric.$1: ReportWorkbook.number(
                      amounts[i],
                      decimals: metric.$1.endsWith('_count')
                          ? 0
                          : currency.scale,
                      currency: metric.$1.endsWith('_count')
                          ? null
                          : currency.code,
                    ),
                });
                control.rows++;
              }
              if ((index + 1) % 100 == 0) await page();
            }
            await page();
          }
          await access.authorize(sql);
          requireCurrent();
          control.check();
        },
      );
      control.check();
      final file = directory == null ? null : await writer.finish();
      await access.authorizeCurrent();
      final artifact = file == null
          ? ReportArtifact.browser(
              writer.browserBytes(),
              accessGeneration: grant,
              databaseGeneration: generation,
            )
          : ReportArtifact(
              directory!,
              file,
              accessGeneration: grant,
              databaseGeneration: generation,
            );
      artifact.requireCurrent(access);
      control.check();
      succeeded = true;
      return artifact;
    } finally {
      if (!succeeded) {
        await writer.endSheet();
        if (directory != null && await directory.exists()) {
          await directory.delete(recursive: true);
        }
      }
    }
  }
}
