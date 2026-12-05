import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import '../../../data/database/database_gate.dart';
import 'report_work_gate.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../data/database/database_coordinator.dart';
import '../../inventory/application/warehouse_query.dart';
import '../../inventory/domain/inventory_models.dart';
import '../../inventory/domain/stock_rules.dart';
import '../../management/application/management_service.dart';
import '../../suppliers/application/supplier_service.dart';
import '../../suppliers/domain/supplier_invoice.dart';
import '../../suppliers/domain/supplier_credit.dart';
import '../domain/operational_report.dart';
import 'report_export_service.dart';
import 'report_file_writer.dart';
import 'report_workbook.dart';
import '../presentation/operational_report_labels.dart';
part 'operational_report_queries.dart';
part 'operational_report_values.dart';

/// Owner-only read models. Bounded keyset reads share one snapshot, calendar
/// cutoff and ledger projections; no current price ever rewrites sale history.
final class OperationalReportsService {
  const OperationalReportsService(this.database, this.access, {this.workGate});
  final DatabaseGate? workGate;
  final DatabaseCoordinator database;
  final ManagementService access;

  void _validate(OperationalScope scope) {
    if (scope.search.length > 200 ||
        (scope.from == null) != (scope.through == null) ||
        scope.from != null &&
            scope.from!.iso.compareTo(scope.through!.iso) > 0) {
      throw const AppError('m4InvalidPeriod');
    }
  }

  Future<T> _read<T>(
    Future<T> Function(
      Transaction sql,
      _ReportContext c,
      Future<void> Function() check,
    )
    work,
  ) async {
    access.requireAccess();
    final grant = access.generation, generation = database.generation;
    return database.read(
      (db) => db.transaction((sql) async {
        Future<void> check() async {
          if (grant != access.generation || generation != database.generation) {
            throw const AppError('m53OperationalReportChanged');
          }
          await access.authorize(sql);
        }

        await check();
        final settings = (await sql.query(
          'store_settings',
          where: 'id=1',
        )).single;
        final zone = settings['time_zone'] as String,
            captured = access.clock.milliseconds;
        final c = _ReportContext(
          zone,
          access.clock.dateAt(captured, zone).iso,
          captured,
          generation,
          database.revision,
        );
        final result = await work(sql, c, check);
        await check();
        return result;
      }, exclusive: false),
    );
  }

  /// Summary streams the ENTIRE filtered scope; the UI retains at most20 rows.
  /// Mutable cursor contexts reject both commits and a change of shop day.
  Future<OperationalSnapshot> load(
    OperationalScope scope, {
    OperationalCursor? after,
    bool Function()? cancelled,
  }) {
    _validate(scope);
    return _read((sql, c, authorize) async {
      Future<void> check() async {
        if (cancelled?.call() == true) throw const ReportExportCancelled();
        await authorize();
      }

      await check();
      final identity = jsonEncode(scope.identity);
      if (after != null &&
          (after.scope != identity ||
              after.generation != c.generation ||
              after.revision != c.revision ||
              after.day != c.day)) {
        throw const AppError('m53OperationalReportChanged');
      }
      final totals = <String, Map<String, BigInt>>{};
      final rows = <OperationalRow>[];
      await for (final row in _rows(sql, scope, c, check)) {
        _accumulate(
          totals.putIfAbsent('${row.currency}:${row.scale}', () => {}),
          row.amounts,
        );
        if (after == null && rows.length < 21) rows.add(row);
      }
      if (after != null) {
        await for (final row in _rows(sql, scope, c, check, after: after)) {
          rows.add(row);
          if (rows.length == 21) break;
        }
      }
      final hasMore = rows.length > 20;
      if (hasMore) rows.removeLast();
      final last = rows.isEmpty ? null : rows.last;
      await check();
      return OperationalSnapshot(
        c.zone,
        c.day,
        c.captured,
        Map.unmodifiable({
          for (final e in totals.entries)
            e.key: Map<String, BigInt>.unmodifiable(e.value),
        }),
        List.unmodifiable(rows),
        !hasMore || last == null
            ? null
            : OperationalCursor(
                last.group,
                last.id,
                identity,
                c.generation,
                c.revision,
                c.day,
              ),
      );
    });
  }

  /// Read-only diagnostics use the actual paged query, including its cursor.
  /// They report planner metadata only, never business rows or query arguments.
  Future<List<String>> queryPlan(
    OperationalScope scope, {
    bool withCursor = false,
  }) {
    _validate(scope);
    return _read((sql, c, check) async {
      final plans = <String>[];
      for (final nextGroup
          in withCursor && _pagedByGroup(scope) ? [false, true] : [true]) {
        final page = _pageQuery(
          _query(scope, c),
          withCursor ? '' : null,
          '',
          nextGroup: nextGroup,
        );
        plans.addAll(
          (await sql.rawQuery(
            'EXPLAIN QUERY PLAN ${page.$1}',
            page.$2,
          )).map((row) => row['detail'] as String),
        );
      }
      return plans;
    });
  }

  static (String, List<Object?>) _pageQuery(
    (String, List<Object?>) query,
    String? group,
    String? id, {
    bool nextGroup = false,
    int limit = 100,
  }) => (
    '''WITH q AS (${query.$1}) SELECT * FROM q
        ${group == null
        ? ''
        : nextGroup
        ? 'WHERE report_group COLLATE BINARY>?'
        : 'WHERE report_group COLLATE BINARY=? AND id COLLATE BINARY>?'}
        ORDER BY ${group != null && !nextGroup ? 'id COLLATE BINARY' : 'report_group COLLATE BINARY,id COLLATE BINARY'} LIMIT $limit''',
    [
      ...query.$2,
      if (group != null) ...[group, if (!nextGroup) id],
    ],
  );

  static bool _grouped(OperationalScope scope) =>
      scope.section == OperationalSection.potential &&
          scope.grouping != PotentialGrouping.product ||
      scope.section == OperationalSection.supplierInvoices &&
          scope.grouping == PotentialGrouping.supplier ||
      scope.section == OperationalSection.pendingReturns;

  /// Financial UNIONs need (event kind, table ID), even if two tables reuse a
  /// UUID. They share cursor groups without aggregating distinct event rows.
  static bool _pagedByGroup(OperationalScope scope) =>
      _grouped(scope) ||
      scope.section == OperationalSection.supplierPayments ||
      scope.section == OperationalSection.supplierRefunds;

  Stream<OperationalRow> _rows(
    Transaction sql,
    OperationalScope scope,
    _ReportContext c,
    Future<void> Function() check, {
    OperationalCursor? after,
  }) async* {
    final query = _query(scope, c);
    String? group = after?.group, id = after?.id;
    OperationalRow? pending;
    final grouped = _grouped(scope);
    final pagedByGroup = _pagedByGroup(scope);
    while (true) {
      await check();
      final page = _pageQuery(query, group, id, nextGroup: !pagedByGroup);
      final sources = (await sql.rawQuery(page.$1, page.$2)).toList();
      // Equality on the group followed by an ID range makes SQLite SEEK both
      // index columns. A row-value expression index comparison can still SCAN
      // every prior row. At a group boundary one second bounded read fills the
      // remainder; large groups need only one source call per100 rows.
      if (pagedByGroup && group != null && sources.length < 100) {
        final rest = _pageQuery(
          query,
          group,
          id,
          nextGroup: true,
          limit: 100 - sources.length,
        );
        sources.addAll(await sql.rawQuery(rest.$1, rest.$2));
      }
      if (sources.isEmpty) break;
      final stock = scope.section == OperationalSection.potential
          ? await warehouseProductsOn(
              sql,
              sources,
              c.day,
              reserveStock: database.schemaVersion >= 47,
            )
          : const <InventoryProduct>[];
      for (var n = 0; n < sources.length; n++) {
        final row = _value(
          scope,
          sources[n],
          c,
          stock.isEmpty ? null : stock[n],
        );
        if (grouped) {
          if (pending != null && pending.group != row.group) {
            yield pending;
            pending = null;
          }
          final amounts = <String, BigInt>{...?pending?.amounts};
          _accumulate(amounts, row.amounts);
          pending = OperationalRow(
            id: row.id,
            group: row.group,
            currency: row.currency,
            scale: row.scale,
            details: {
              'name': row.details['group_name'],
              'supplier_id': row.details['supplier_id'],
              'grouping': scope.section == OperationalSection.pendingReturns
                  ? 'pending_return'
                  : scope.grouping.name,
            },
            amounts: amounts,
          );
        } else {
          yield row;
        }
      }
      group = sources.last['report_group'] as String;
      id = sources.last['id'] as String;
      if (sources.length < 100) break;
      // Yield to input and paint while scanning a large report scope.
      await Future<void>.delayed(Duration.zero);
    }
    if (pending != null) yield pending;
  }

  /// Uses the existing typed CSV/SpreadsheetML writer and destination flow.
  /// One protected snapshot includes whole-scope totals, every matching row,
  /// exact integer units, filter definition and capture/timezone metadata.
  Future<ReportArtifact> export(
    OperationalScope scope, {
    required bool xlsx,
    String language = 'en',
    required ReportExportControl control,
    void Function(int)? progress,
    Future<void> Function()? testPage,
  }) {
    final grant = access.generation, generation = database.generation;
    return (workGate ?? defaultReportWorkGate()).run(() async {
      await access.authorizeCurrent();
      if (grant != access.generation || generation != database.generation) {
        throw StateError('reportSessionChanged');
      }
      return _export(
        scope,
        xlsx: xlsx,
        language: language,
        control: control,
        progress: progress,
        testPage: testPage,
      );
    });
  }

  Future<ReportArtifact> _export(
    OperationalScope scope, {
    required bool xlsx,
    String language = 'en',
    required ReportExportControl control,
    void Function(int)? progress,
    Future<void> Function()? testPage,
  }) async {
    _validate(scope);
    await access.authorizeCurrent();
    final exportGrant = access.generation,
        exportGeneration = database.generation;
    if (kIsWeb && xlsx) throw UnsupportedError('browserCsvOnly');
    final exportId = const Uuid().v4();
    final directory = kIsWeb
        ? null
        : await Directory(
            p.join(p.dirname(database.databasePath), 'm51_report_$exportId'),
          ).create();
    const keys = [
      'section',
      'row_id',
      'group_id',
      'currency',
      'scale',
      'field',
      'value',
      'unit',
      'zone',
      'shop_day',
      'captured_utc',
      'scope',
    ];
    final writer = directory == null
        ? ReportFileWriter.browserCsv(fieldKeys: keys)
        : ReportFileWriter(directory, xlsx, fieldKeys: keys);
    final book = xlsx ? ReportWorkbook(writer, language) : null;
    var success = false;
    try {
      await _read((sql, c, authorize) async {
        Future<void> check() async {
          control.check();
          await authorize();
        }

        final common = <String, Object?>{
          'zone': c.zone,
          'shop_day': c.day,
          'captured_utc': DateTime.fromMillisecondsSinceEpoch(
            c.captured,
            isUtc: true,
          ).toIso8601String(),
          'scope': jsonEncode(scope.identity),
        };
        void add(Map<String, Object?> values) {
          control.check();
          writer.add({...common, ...values});
          control.rows++;
        }

        if (book == null) {
          await writer.start('Details');
        } else {
          await writer.start(
            book.label('Rincian', 'Details'),
            table: book.operationalColumns(scope),
          );
        }
        final totals = <String, Map<String, BigInt>>{};
        var count = 0;
        await for (final row in _rows(sql, scope, c, check)) {
          final base = <String, Object?>{
            'section': scope.section.name,
            'row_id': row.id,
            'group_id': row.group,
            'currency': row.currency,
            'scale': row.scale,
          };
          _accumulate(
            totals.putIfAbsent('${row.currency}:${row.scale}', () => {}),
            row.amounts,
          );
          if (book == null) {
            for (final field in row.details.entries) {
              add({
                ...base,
                'field': field.key,
                'value': field.value?.toString(),
                'unit': 'text',
              });
            }
            for (final field in row.amounts.entries) {
              add({
                ...base,
                'field': field.key,
                'value': field.value.toString(),
                'unit': unit(field.key),
              });
            }
          } else {
            writer.add(book.operationalRow(row, c.zone));
            control.rows++;
          }
          if (++count % 100 == 0) {
            await writer.flush();
            await Future<void>.delayed(Duration.zero);
            progress?.call(control.rows);
            await testPage?.call();
            await check();
          }
        }
        if (book == null) {
          await writer.start('Summary');
          for (final currency in totals.entries) {
            for (final field in currency.value.entries) {
              add({
                'section': 'summary',
                'currency': currency.key.split(':').first,
                'scale': int.parse(currency.key.split(':').last),
                'field': field.key,
                'value': field.value.toString(),
                'unit': unit(field.key),
              });
            }
          }
        } else {
          Future<String?> masterName(String table, EntityId? id) async {
            if (id == null) return null;
            final matches = await sql.query(
              table,
              columns: ['name'],
              where: 'id=?',
              whereArgs: [id.value],
              limit: 1,
            );
            return matches.singleOrNull?['name'] as String? ?? id.value;
          }

          final supplier = await masterName('suppliers', scope.supplierId);
          final category = await masterName('categories', scope.categoryId);
          final store = (await sql.query(
            'store_settings',
            columns: ['currency_code'],
            where: 'id=1',
          )).single;
          final title = book.label(
            'Laporan Stok dan Supplier',
            'Stock and Supplier Report',
          );
          final groupingApplies =
              scope.section == OperationalSection.potential ||
              scope.section == OperationalSection.supplierInvoices;
          final groupToken = groupingApplies
              ? ReportWorkbook.token(book.groupingLabel(scope))
              : '';
          final instant = DateTime.fromMillisecondsSinceEpoch(
            c.captured,
            isUtc: true,
          );
          final filenameParts = [
            title.replaceAll(' ', '-'),
            c.day,
            if (scope.from != null) '${scope.from!.iso}-${scope.through!.iso}',
            scope.section == OperationalSection.potential
                ? book.label('Potensi', 'Potential')
                : ReportWorkbook.token(book.sectionLabel(scope)),
            if (groupToken.isNotEmpty) groupToken,
            if (supplier != null)
              book.label('Supplier-Terpilih', 'Selected-Supplier'),
            if (category != null)
              '${book.label('Kategori', 'Category')}-${ReportWorkbook.token(category)}',
            if (scope.search.trim().isNotEmpty)
              book.label('Pencarian', 'Search'),
            if (scope.section == OperationalSection.supplierInvoices &&
                scope.balance != InvoiceBalanceFilter.all)
              scope.balance.name,
            '${ReportWorkbook.stamp(instant, c.zone)}-${exportId.substring(0, 6)}',
          ];
          writer.filename = '${filenameParts.join('_')}.xlsx';
          await book.startSummary();
          book.fact(title, book.sectionLabel(scope));
          book.fact(
            book.label('Mata uang', 'Currency'),
            totals.isEmpty
                ? store['currency_code']
                : totals.keys
                      .map((value) => value.split(':').first)
                      .toSet()
                      .join(', '),
          );
          book.fact(
            book.t('m53OpCaptured'),
            ReportWorkbook.date(common['captured_utc'] as String, c.zone),
          );
          book.fact(book.label('Zona waktu toko', 'Store time zone'), c.zone);
          if (groupingApplies) {
            book.fact(
              book.label('Tampilan', 'View'),
              book.groupingLabel(scope),
            );
          }
          if (scope.section != OperationalSection.variance) {
            book.fact(
              book.t('suppliers'),
              supplier ?? book.t('m53OpAllSuppliers'),
            );
          }
          if (scope.section == OperationalSection.potential) {
            book.fact(
              book.t('categories'),
              category ?? book.t('m53OpAllCategories'),
            );
          }
          book.fact(
            book.t('m53OpSearch'),
            scope.search.trim().isEmpty
                ? book.label('Semua kata kunci', 'No search filter')
                : scope.search.trim(),
          );
          if (scope.usesPeriod) {
            book.fact(
              book.t('m4SelectPeriod'),
              scope.from == null
                  ? book.t('m53OpAllDates')
                  : '${scope.from!.iso} – ${scope.through!.iso}',
            );
          }
          if (scope.section == OperationalSection.supplierInvoices) {
            book.fact(
              book.label('Status tagihan', 'Invoice status'),
              book.t(operationalReportKey('m53OpBalance', scope.balance.name)),
            );
          }
          book.fact(book.label('Jumlah baris', 'Row count'), count);
          book.fact(
            book.t('m53OpAssumptions'),
            book.t(operationalReportKey('m53OpHelp', scope.section.name)),
          );
          for (final currency in totals.entries) {
            final parts = currency.key.split(':');
            for (final field in currency.value.entries) {
              book.fact(
                book.t(operationalReportKey('m53OpField', field.key)),
                ReportWorkbook.operationalNumber(
                  field.key,
                  field.value,
                  int.parse(parts.last),
                  currency: parts.first,
                ),
                currency:
                    field.key.endsWith('_micros') ||
                        field.key.endsWith('_minor')
                    ? parts.first
                    : null,
              );
            }
          }
        }
        await writer.flush();
        progress?.call(control.rows);
        await check();
      });
      control.check();
      final result = directory == null ? null : await writer.finish();
      await access.authorizeCurrent();
      if (exportGrant != access.generation ||
          exportGeneration != database.generation) {
        throw const AppError('m53OperationalReportChanged');
      }
      control.check();
      success = true;
      return result == null
          ? ReportArtifact.browser(
              writer.browserBytes(),
              accessGeneration: exportGrant,
              databaseGeneration: exportGeneration,
            )
          : ReportArtifact(
              directory!,
              result,
              accessGeneration: exportGrant,
              databaseGeneration: exportGeneration,
            );
    } finally {
      if (!success) {
        await writer.endSheet();
        if (directory != null && await directory.exists()) {
          await directory.delete(recursive: true);
        }
      }
    }
  }

  static String unit(String key) => key.endsWith('_micros')
      ? 'millionth_minor'
      : key.endsWith('_minor')
      ? 'minor'
      : key.endsWith('_quantity')
      ? 'base_units'
      : 'count';
  static void _accumulate(
    Map<String, BigInt> target,
    Map<String, BigInt> values,
  ) {
    for (final e in values.entries) {
      target[e.key] = (target[e.key] ?? BigInt.zero) + e.value;
    }
  }
}

final class _ReportContext {
  const _ReportContext(
    this.zone,
    this.day,
    this.captured,
    this.generation,
    this.revision,
  );
  final String zone, day;
  final int captured, generation, revision;
}
