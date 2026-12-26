import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as hashes;
import 'package:flutter/foundation.dart' show listEquals, mapEquals;
import 'package:sqflite/sqflite.dart';

import '../../../core/domain/app_error.dart';
import '../../../core/domain/contact_validation.dart';
import '../../../core/domain/product_label_code.dart';
import '../../../core/domain/sale_receipt_code.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/security/recovery_mnemonic.dart';
import '../../../data/database/database_coordinator.dart';
import '../../../data/repositories/product_code_resolver.dart';
import '../../backup/application/backup_service.dart';
import '../../inventory/application/inventory_transactions.dart';
import '../../inventory/domain/inventory_models.dart';
import '../../inventory/domain/product_entry_rules.dart';
import '../../inventory/domain/product_group.dart';
import '../../inventory/domain/stock_input.dart';
import '../../management/application/management_service.dart';
import '../../members/application/member_rules.dart';
import '../../members/domain/member_models.dart';
import '../../settings/domain/store_feature_policy.dart';
import '../../settings/domain/store_profile.dart';
import '../../settings/domain/store_ui_preferences.dart';
import 'catalog_document.dart';
import 'catalog_mapping.dart';

/// The import owns the plan and batch receipts. Product operations use the
/// same inventory policy as the interactive editors on the acquired executor.
abstract interface class CatalogInventoryWrites {
  Future<void> insertGroup(
    Transaction dbTxn,
    EntityId id,
    String name,
    String? attribute,
  );
  Future<void> insertMaster(
    Transaction dbTxn,
    MasterKind kind,
    String name, {
    required EntityId id,
    String? contact,
    String? email,
    String? website,
  });
  Future<Map<String, Object?>> product(DatabaseExecutor db, EntityId id);
  Future<Map<String, Object?>> validateProduct(
    DatabaseExecutor db,
    ProductInput input,
    EntityId? previous,
  );
  Future<void> editProduct(
    Transaction dbTxn,
    EntityId id,
    ProductInput input,
    int revision, {
    CostAmount? referenceCost,
    required bool confirmedFree,
    CalendarDate? referenceExpiry,
  });
  Future<void> createProduct(
    Transaction dbTxn,
    ProductInput input, {
    int? initialQuantity,
    StockPurchase? initialPurchase,
    CostAmount? unitCost,
    CostAmount? referenceCost,
    required bool stockTracking,
    CalendarDate? expiry,
    required bool confirmedFree,
    EntityId? group,
    required ProductGroupChoice choice,
  });
}

enum CatalogDisposition { add, skip, update, problem }

enum CatalogPostingPhase { waiting, validating, writing, stopped, finished }

/// Counts for the approved page. The receipts from earlier attempts are
/// reported separately from this attempt's write set.
typedef CatalogPostingProgress = ({
  CatalogPostingPhase phase,
  int approved,
  int stored,
  int failed,
  int? failedRow,
  int remaining,
});

final class CatalogImportOptions {
  const CatalogImportOptions({
    this.numbers = CatalogNumberStyle.review,
    this.dates = CatalogDateOrder.review,
    this.openingStock = false,
    this.confirmEmptyStock = false,
    this.confirmFree = false,
    this.allowCached = false,
    this.updateExisting = false,
  });
  final CatalogNumberStyle numbers;
  final CatalogDateOrder dates;
  final bool openingStock,
      confirmEmptyStock,
      confirmFree,
      allowCached,
      updateExisting;
}

final class CatalogPreviewRow {
  const CatalogPreviewRow(
    this.row,
    this.name,
    this.disposition, {
    this.message,
    this.before = const {},
    this.after = const {},
  });
  final int row;
  final String? name, message;
  final CatalogDisposition disposition;
  final Map<CatalogField, String> before, after;
}

final class CatalogImportPlan {
  CatalogImportPlan._(
    this._service,
    this._request,
    this._preview,
    this._generation,
    this._grant,
    this._revision,
    this._commits,
    this.alreadyPosted,
    this.skippedInOpenGroups,
  );
  final CatalogImportService _service;
  final _CatalogRequest _request;
  final List<CatalogPreviewRow> _preview;
  final int _generation, _grant, _revision;
  final List<_CatalogCommit> _commits;
  final int alreadyPosted, skippedInOpenGroups;
  bool _posted = false;

  List<CatalogPreviewRow> get rows => _preview;
  int get total => _request.total;
  int get nextOffset => _request.offset + _request.sources.length;
  int get approvedWrites =>
      count(CatalogDisposition.add) + count(CatalogDisposition.update);
  int count(CatalogDisposition value) =>
      rows.where((row) => row.disposition == value).length;
}

final class CatalogUpdateBackup {
  const CatalogUpdateBackup._(this._plan, this._revision);
  final CatalogImportPlan _plan;
  final int _revision;
}

typedef _CatalogSource = ({
  int row,
  Map<CatalogField, String> values,
  Set<CatalogField> numericCells,
  String? error,
});

/// One import screen can keep one source index. It contains immutable input
/// identity and row positions only. SQL previews always take a new revision.
final class CatalogPreviewSession {
  _CatalogSourceIndex? _index;

  void clear() => _index = null;
}

typedef _CatalogSourceIndex = ({
  CatalogSheet sheet,
  CatalogRow header,
  CatalogData data,
  Map<int, CatalogField> mapping,
  bool cachedCells,
  bool officialCsv,
  Uint32List positions,
  Uint8List duplicates,
  int total,
});

typedef _CatalogRequest = ({
  CatalogData data,
  bool invariant,
  bool unitLabels,
  CatalogImportOptions options,
  List<_CatalogSource> sources,
  int offset,
  int total,
});

typedef _CatalogCommit = ({int start, int end, EntityId event});

typedef _CatalogContext = ({
  CurrencyPolicy currency,
  StoreFeaturePolicy policy,
  StoreProfileValues profile,
  String phoneRegion,
});

final class _CatalogChange {
  const _CatalogChange(this.preview, {this.write});
  final CatalogPreviewRow preview;
  final Future<void> Function(Transaction)? write;
}

/// Owner-only catalog I/O reuses the same SQL transaction, validation and
/// opening receipt paths as the editors. Each published group is atomic and
/// independently recorded. A plan stops when another writer changes its revision.
final class CatalogImportService {
  CatalogImportService(
    this._transactions,
    this._inventory, {
    this.catalogCommitRows,
  });

  final InventoryTransactions _transactions;
  final CatalogInventoryWrites _inventory;
  final int? catalogCommitRows;
  DatabaseCoordinator get database => _transactions.database;
  ManagementService get access => _transactions.access;
  static const _ids = IdGenerator();
  static const pageSize = 100;

  static String? _optional(String? value) =>
      value == null || value.trim().isEmpty ? null : value.trim();

  Future<CatalogImportPlan> previewCatalog({
    required CatalogData data,
    required CatalogSheet sheet,
    required CatalogRow header,
    required Map<int, CatalogField> mapping,
    required CatalogImportOptions options,
    required bool delimited,
    int offset = 0,
    CatalogPreviewSession? session,
    bool Function()? stillOpen,
  }) async {
    await access.authorizeCurrent();
    final generation = database.generation,
        grant = access.generation,
        revision = database.revision;
    if (!sheet.rows.contains(header) ||
        offset < 0 ||
        mapping.values.toSet().length != mapping.length ||
        !mapping.values.every(data.mappingFields.contains) ||
        !mapping.containsValue(CatalogField.name) ||
        mapping.keys.any((key) => key < 0 || key >= CatalogLimits.columns)) {
      throw const AppError('m59Missing');
    }
    final official = CatalogMapping.official(data, header);
    // Mapping order is meaningful when a row contains more than one error.
    final prior = session?._index;
    final sameInput =
        prior != null &&
        identical(prior.sheet, sheet) &&
        identical(prior.header, header) &&
        prior.data == data &&
        prior.cachedCells == options.allowCached &&
        prior.officialCsv == (official && delimited) &&
        mapEquals(prior.mapping, mapping) &&
        listEquals(prior.mapping.keys.toList(), mapping.keys.toList());
    final input = sameInput
        ? prior
        : await _indexSources(
            sheet,
            header,
            data,
            Map.unmodifiable(mapping),
            options.allowCached,
            official && delimited,
            () => _catalogCurrent(generation, grant, revision, stillOpen),
          );
    _catalogCurrent(generation, grant, revision, stillOpen);
    if (session != null) session._index = input;
    if (offset >= input.total) throw const AppError('m59NoRows');
    final end = (offset + pageSize).clamp(0, input.total);
    final sources = <_CatalogSource>[];
    for (var position = offset; position < end; position++) {
      final row = _normalizeSource(
        input.sheet.rows[input.positions[position]],
        input.data,
        input.mapping,
        input.cachedCells,
        input.officialCsv,
        findKeys: false,
      )!.source;
      sources.add((
        row: row.row,
        values: Map.unmodifiable(row.values),
        numericCells: Set.unmodifiable(row.numericCells),
        error: input.duplicates[position] == 1 ? 'm59FileDuplicate' : row.error,
      ));
    }
    final request = (
      data: data,
      invariant: official,
      unitLabels: official && header.at(0)?.value == CatalogMapping.unitsMarker,
      options: options,
      offset: offset,
      total: input.total,
      sources: List<_CatalogSource>.unmodifiable(sources),
    );
    final preview = <CatalogPreviewRow>[];
    final legacyEvent = _catalogEvent(request);
    // The ARM32 measurements put 100 writes at about 36 seconds. Bound each
    // lease and keep the same receipt boundaries across platforms and backups.
    final commitRows = (catalogCommitRows ?? 2).clamp(1, pageSize);
    final commits = <_CatalogCommit>[];
    for (var start = 0; start < sources.length; start += commitRows) {
      final end = (start + commitRows).clamp(0, sources.length);
      final slice = (
        data: request.data,
        invariant: request.invariant,
        unitLabels: request.unitLabels,
        options: request.options,
        sources: request.sources.sublist(start, end),
        offset: request.offset + start,
        total: request.total,
      );
      commits.add((start: start, end: end, event: _catalogEvent(slice)));
    }
    final savedRows = <int>{};
    var posted = 0;
    for (var start = 0; start < sources.length; start += 20) {
      await database.allowQueuedContinuations();
      final page = await database.read((db) async {
        await access.authorize(db);
        _catalogCurrent(generation, grant, revision, stillOpen);
        if (start == 0) {
          final receipts = await _catalogReceipts(db, {
            legacyEvent.value,
            for (final commit in commits) commit.event.value,
          });
          final legacy = receipts[legacyEvent.value];
          if (legacy != null) {
            posted = legacy;
            savedRows.addAll(List.generate(sources.length, (index) => index));
          } else {
            for (final commit in commits) {
              final count = receipts[commit.event.value];
              if (count == null) continue;
              posted += count;
              for (var index = commit.start; index < commit.end; index++) {
                savedRows.add(index);
              }
            }
          }
        }
        final setup = await _catalogContext(db);
        final rows = <CatalogPreviewRow>[];
        final end = (start + 20).clamp(0, sources.length);
        for (var index = start; index < end; index++) {
          final row = (await _catalogPlanRow(
            db,
            request,
            request.sources[index],
            setup,
          )).preview;
          rows.add(
            savedRows.contains(index) &&
                    row.disposition != CatalogDisposition.problem
                ? CatalogPreviewRow(row.row, row.name, CatalogDisposition.skip)
                : row,
          );
        }
        await access.authorize(db);
        _catalogCurrent(generation, grant, revision, stillOpen);
        return rows;
      });
      preview.addAll(page);
    }
    return CatalogImportPlan._(
      this,
      request,
      List.unmodifiable(preview),
      generation,
      grant,
      revision,
      List.unmodifiable(commits),
      posted,
      preview.indexed
          .where(
            (entry) =>
                !savedRows.contains(entry.$1) &&
                entry.$2.disposition == CatalogDisposition.skip,
          )
          .length,
    );
  }

  /// Keep at most five bytes per source row after indexing. Discard the
  /// temporary key map and materialize normalized content only for one page.
  static Future<_CatalogSourceIndex> _indexSources(
    CatalogSheet sheet,
    CatalogRow header,
    CatalogData data,
    Map<int, CatalogField> mapping,
    bool cachedCells,
    bool officialCsv,
    void Function() requireCurrent,
  ) async {
    if (sheet.rows.length > CatalogLimits.rows) catalogLimit();
    final positions = Uint32List(sheet.rows.length);
    final duplicates = Uint8List(sheet.rows.length);
    final firstOccurrence = <String, int>{};
    var inBody = false;
    var total = 0;
    for (final (index, row) in sheet.rows.indexed) {
      if (index % 240 == 0) {
        await Future<void>(() {});
        requireCurrent();
      }
      inBody = inBody || row.number > header.number;
      if (!inBody) continue;
      final normalized = _normalizeSource(
        row,
        data,
        mapping,
        cachedCells,
        officialCsv,
      );
      if (normalized == null) continue;
      positions[total] = index;
      for (final key in normalized.keys) {
        final first = firstOccurrence.putIfAbsent(key, () => total);
        if (first == total) continue;
        duplicates[first] = 1;
        duplicates[total] = 1;
      }
      total++;
    }
    return (
      sheet: sheet,
      header: header,
      data: data,
      mapping: mapping,
      cachedCells: cachedCells,
      officialCsv: officialCsv,
      positions: positions,
      duplicates: duplicates,
      total: total,
    );
  }

  static ({_CatalogSource source, Set<String> keys})? _normalizeSource(
    CatalogRow row,
    CatalogData data,
    Map<int, CatalogField> mapping,
    bool cachedCells,
    bool officialCsv, {
    bool findKeys = true,
  }) {
    final values = <CatalogField, String>{};
    final numeric = <CatalogField>{};
    String? error;
    for (final entry in mapping.entries) {
      final cell = row.at(entry.key);
      try {
        final value = CatalogMapping.value(
          cell,
          entry.value,
          allowCached: cachedCells,
          officialCsv: officialCsv,
        );
        if (value != null) values[entry.value] = value;
        if (cell?.kind == CatalogCellKind.number) numeric.add(entry.value);
      } on AppError catch (failure) {
        error ??= failure.message;
      }
    }
    if (values.isEmpty && error == null) return null;
    List<ProductUnitInput> fileUnits = const [];
    if (values[CatalogField.multipleUnits] case final encoded?) {
      try {
        fileUnits = _decodeCatalogUnits(encoded, 'IDR', 0);
      } on Object {
        error ??= 'm511UnitInvalid';
      }
    }
    final keyValues = !findKeys
        ? const <String?>[]
        : data == CatalogData.products
        ? [
            values[CatalogField.sku],
            values[CatalogField.barcode],
            values[CatalogField.unitBarcode],
            ...fileUnits.map((unit) => unit.barcode),
          ]
        : [
            values[CatalogField.recordId],
            if (data != CatalogData.members ||
                values[CatalogField.phone] == null)
              normalizeName(values[CatalogField.name] ?? '')
            else
              values[CatalogField.phone]!.replaceAll(RegExp(r'[\s()-]'), ''),
          ];
    final keys = keyValues
        .whereType<String>()
        .where((value) => value.isNotEmpty)
        .toSet();
    return (
      source: (
        row: row.number,
        values: values,
        numericCells: numeric,
        error: error,
      ),
      keys: keys,
    );
  }

  /// The receipt lives in the same SQL commit as the writers. Its UUID
  /// derives from versioned normalized input and options, and stores no
  /// filenames, header values or row contents in the audit log.
  EntityId _catalogEvent(_CatalogRequest request) {
    final options = request.options;
    final canonical = jsonEncode([
      'skybee-catalog-page-v1',
      request.data.name,
      request.offset,
      request.invariant,
      if (request.unitLabels) CatalogMapping.unitsMarker,
      options.numbers.name,
      options.dates.name,
      options.openingStock,
      options.confirmEmptyStock,
      options.confirmFree,
      options.allowCached,
      options.updateExisting,
      for (final source in request.sources)
        [
          source.row,
          source.error,
          for (final field in CatalogField.values)
            if (source.values.containsKey(field))
              [
                field.name,
                source.values[field],
                source.numericCells.contains(field),
              ],
        ],
    ]);
    final hash = hashes.sha256.convert(utf8.encode(canonical)).toString();
    return EntityId(
      '${hash.substring(0, 8)}-${hash.substring(8, 12)}-'
      '8${hash.substring(13, 16)}-a${hash.substring(17, 20)}-${hash.substring(20, 32)}',
    );
  }

  Future<Map<String, int>> _catalogReceipts(
    DatabaseExecutor db,
    Set<String> events,
  ) async {
    final keys = List.filled(events.length, '?').join(',');
    final rows = await db.query(
      'audit_log',
      columns: ['id', 'entity_id'],
      where: 'id IN ($keys) AND action=?',
      whereArgs: [...events, 'catalog_import_posted'],
    );
    return {
      for (final row in rows)
        if (int.tryParse(row['entity_id'] as String? ?? '') case final count?)
          if (count > 0) row['id'] as String: count,
    };
  }

  /// The native archive must exist, match the recorded digest and cover the
  /// reviewed DB revision. A concurrent business commit requires fresh review.
  Future<CatalogUpdateBackup> backupCatalogUpdate(
    CatalogImportPlan plan,
    BackupService backup, {
    bool Function()? stillOpen,
  }) async {
    if (!identical(plan._service, this) ||
        !identical(backup.database, database) ||
        !identical(backup.access, access)) {
      throw const AppError('m59ReviewAgain');
    }
    void requireIntent() => _catalogCurrent(
      plan._generation,
      plan._grant,
      plan._revision,
      stillOpen,
    );
    requireIntent();
    await access.authorizeCurrent();
    final archive = await backup.create(
      verifyOutsideSourceLease: true,
      checkAuthorization: () async {
        requireIntent();
      },
    );
    await backup.localFile(archive.manifest.id);
    final current = database.revision;
    // The asynchronous archive index runs in maintenance leases. A business
    // transaction during creation invalidates the reviewed revision.
    if (current != plan._revision) throw const AppError('m59ReviewAgain');
    requireIntent();
    return CatalogUpdateBackup._(plan, current);
  }

  Future<int> postCatalog(
    CatalogImportPlan plan, {
    CatalogUpdateBackup? backup,
    bool Function()? stillOpen,
    void Function(int row)? progress,
    void Function(int count)? committed,
    void Function(CatalogPostingProgress status)? postingStatus,
  }) async {
    if (!identical(plan._service, this) || plan._posted) {
      throw const AppError('m59ReviewAgain');
    }
    final updates = plan.count(CatalogDisposition.update);
    if (updates > 0 && !identical(backup?._plan, plan)) {
      throw const AppError('m59ConfirmBackup');
    }
    var revision = backup?._revision ?? plan._revision;
    var posted = 0;
    int? failedRow;
    final approved = plan.approvedWrites;
    void publish(CatalogPostingPhase phase) => postingStatus?.call((
      phase: phase,
      approved: approved,
      stored: posted,
      failed: failedRow == null ? 0 : 1,
      failedRow: failedRow,
      remaining: approved - posted - (failedRow == null ? 0 : 1),
    ));
    void requireIntent() =>
        _catalogCurrent(plan._generation, plan._grant, revision, stillOpen);
    for (final batch in plan._commits) {
      final actionable = [
        for (var index = batch.start; index < batch.end; index++)
          if (plan.rows[index].disposition == CatalogDisposition.add ||
              plan.rows[index].disposition == CatalogDisposition.update)
            index,
      ];
      if (actionable.isEmpty) continue;
      publish(CatalogPostingPhase.waiting);
      await database.allowQueuedContinuations();
      final int count;
      try {
        count = await _transactions.write(
          (dbTxn) async {
            publish(CatalogPostingPhase.validating);
            if ((await _catalogReceipts(dbTxn, {
              batch.event.value,
            })).isNotEmpty) {
              throw const AppError('m59ReviewAgain');
            }
            final setup = await _catalogContext(dbTxn);
            final changes = <_CatalogChange>[];
            for (final index in actionable) {
              final reviewed = plan.rows[index];
              final change = await _catalogPlanRow(
                dbTxn,
                plan._request,
                plan._request.sources[index],
                setup,
              );
              if (change.preview.disposition != reviewed.disposition ||
                  !mapEquals(change.preview.before, reviewed.before) ||
                  !mapEquals(change.preview.after, reviewed.after) ||
                  change.write == null) {
                throw const AppError('m59ReviewAgain');
              }
              changes.add(change);
            }
            publish(CatalogPostingPhase.writing);
            for (final change in changes) {
              requireIntent();
              try {
                await change.write!(dbTxn);
              } on AppError {
                // An identifiable writer rejection is a row failure. A
                // conflict, cancellation, or ambiguous I/O failure leaves rows
                // pending, and a rolled-back group never contributes to stored.
                failedRow = change.preview.row;
                rethrow;
              }
              progress?.call(change.preview.row);
            }
            await access.audit(
              dbTxn,
              'catalog_import_posted',
              eventId: batch.event,
              entityId: changes.length.toString(),
            );
            return changes.length;
          },
          capability: ManagementCapability.owner,
          requireIntent: requireIntent,
          inventoryChanged: plan._request.data != CatalogData.members,
        );
      } catch (_) {
        publish(CatalogPostingPhase.stopped);
        rethrow;
      }
      // This transaction advances exactly one revision. Reading the current
      // counter here could accidentally accept a concurrent checkout revision.
      revision++;
      posted += count;
      committed?.call(count);
    }
    if (posted == 0) {
      throw AppError(plan.alreadyPosted > 0 ? 'm59ReviewAgain' : 'm59NoRows');
    }
    plan._posted = true;
    publish(CatalogPostingPhase.finished);
    return posted;
  }

  void _catalogCurrent(
    int generation,
    int grant,
    int revision,
    bool Function()? stillOpen,
  ) {
    access.requireAccess();
    if (generation != database.generation ||
        grant != access.generation ||
        revision != database.revision ||
        (stillOpen != null && !stillOpen())) {
      throw const AppError('m59ReviewAgain');
    }
  }

  Future<_CatalogContext> _catalogContext(DatabaseExecutor db) async {
    final batch = db.batch()
      ..query('store_settings', where: 'id=1')
      ..query('store_feature_policy', where: 'id=1');
    final rows = await batch.apply();
    final settings = (rows[0] as List).single as Map<String, Object?>;
    final policy = (rows[1] as List).single as Map<String, Object?>;
    return (
      currency: CurrencyPolicy.forCode(settings['currency_code'] as String),
      phoneRegion: settings['phone_region'] as String,
      policy: StoreFeaturePolicy.fromRow(policy),
      profile: StoreProfileValues.fromRow({
        ...policy,
        'store_ui_flags':
            policy['store_ui_flags'] ?? const StoreUiPreferences().flags,
      }),
    );
  }

  Future<_CatalogChange> _catalogPlanRow(
    DatabaseExecutor db,
    _CatalogRequest request,
    _CatalogSource source,
    _CatalogContext setup,
  ) async {
    _CatalogChange failure(String key) => _CatalogChange(
      CatalogPreviewRow(
        source.row,
        source.values[CatalogField.name],
        CatalogDisposition.problem,
        message: key,
      ),
    );
    try {
      if (source.error case final error?) return failure(error);
      return request.data == CatalogData.products
          ? await _catalogProduct(db, request, source, setup)
          : await _catalogMaster(db, request.data, source, setup);
    } on AppError catch (error) {
      return failure(error.message);
    } on FormatException {
      return failure('m59Value');
    } on RangeError {
      return failure('m59Value');
    }
  }

  Future<_CatalogChange> _catalogMaster(
    DatabaseExecutor db,
    CatalogData data,
    _CatalogSource source,
    _CatalogContext setup,
  ) async {
    final values = source.values;
    final name = values[CatalogField.name];
    if (name == null || name.length > 200) throw const AppError('m59Missing');
    final sourceId = _catalogId(values[CatalogField.recordId]);
    final id = sourceId ?? _ids.next();
    _CatalogChange change(
      CatalogDisposition state, [
      Future<void> Function(Transaction)? write,
    ]) => _CatalogChange(
      CatalogPreviewRow(source.row, name, state, after: values),
      write: write,
    );
    if (data == CatalogData.members) {
      final input = MemberInput(
        name: name,
        phone: values[CatalogField.phone] ?? '',
        address: values[CatalogField.address] ?? '',
      );
      final member = MemberRules.normalize(
        input,
        setup.phoneRegion,
        setup.profile.identity,
      );
      final matches = await db.rawQuery(
        '''SELECT id,name,phone_e164,is_deleted FROM customers
        WHERE id=? OR phone_e164=? OR (?=1 AND normalized_name=?) LIMIT 2''',
        [
          sourceId?.value ?? '',
          member.phone ?? '',
          setup.profile.identity == MemberIdentityMode.uniqueName ? 1 : 0,
          normalizeName(name),
        ],
      );
      if (matches.isNotEmpty) {
        if (matches.length != 1 ||
            matches.single['is_deleted'] == 1 ||
            matches.single['name'] != member.name ||
            matches.single['phone_e164'] != member.phone) {
          throw const AppError('m59Conflict');
        }
        return change(CatalogDisposition.skip);
      }
      return change(CatalogDisposition.add, (txn) async {
        await MemberRules.createOn(
          txn,
          id,
          input,
          setup.phoneRegion,
          access.clock.milliseconds,
        );
        await access.audit(txn, 'member_created', entityId: id.value);
      });
    }
    if (data == CatalogData.groups) {
      if (!setup.profile.groups) throw const AppError('m59Unsupported');
      final group = ProductGroup.label(name, limit: 200, required: true)!;
      final attribute = ProductGroup.label(values[CatalogField.attribute]);
      final existing = await _catalogRelation(
        db,
        'product_groups',
        sourceId?.value,
        group,
        allowNew: true,
      );
      if (existing != null) return change(CatalogDisposition.skip);
      return change(CatalogDisposition.add, (txn) async {
        await _inventory.insertGroup(txn, id, group, attribute);
        await access.audit(txn, 'product_group_created', entityId: id.value);
      });
    }
    final (kind, feature) = switch (data) {
      CatalogData.categories => (
        MasterKind.category,
        StoreProfileFeature.categories,
      ),
      CatalogData.suppliers => (
        MasterKind.supplier,
        StoreProfileFeature.suppliers,
      ),
      CatalogData.shelves => (MasterKind.shelf, StoreProfileFeature.shelves),
      _ => throw const AppError('m59Unsupported'),
    };
    if (!setup.profile.allows(feature)) throw const AppError('m59Unsupported');
    if (await _catalogRelation(
          db,
          kind.table,
          sourceId?.value,
          name,
          allowNew: true,
        ) !=
        null) {
      return change(CatalogDisposition.skip);
    }
    final phone = values[CatalogField.phone],
        email = values[CatalogField.email],
        website = values[CatalogField.website];
    if (kind == MasterKind.supplier) {
      ContactValidation.phone(phone, region: setup.phoneRegion);
      ContactValidation.email(email);
      ContactValidation.website(website);
    }
    if (kind == MasterKind.shelf && name.runes.length > 80) {
      throw const AppError('m51AttributesInvalid');
    }
    return change(CatalogDisposition.add, (txn) async {
      await _inventory.insertMaster(
        txn,
        kind,
        name,
        id: id,
        contact: phone,
        email: email,
        website: website,
      );
    });
  }

  EntityId? _catalogId(String? id) {
    if (id == null) return null;
    if (!RegExp(r'^[A-Za-z0-9_-]{1,80}$').hasMatch(id)) {
      throw const AppError('m59Value');
    }
    return EntityId(id);
  }

  Future<EntityId?> _catalogRelation(
    DatabaseExecutor db,
    String table,
    String? id,
    String? name, {
    bool allowNew = false,
  }) async {
    if (id == null && name == null) return null;
    final groups = table == 'product_groups';
    final archived = groups ? 'archived' : 'is_deleted';
    final nameCondition = groups
        ? 'name=? COLLATE BINARY'
        : 'normalized_name=?';
    final rows = await db.query(
      table,
      columns: ['id', 'name', archived],
      where: [
        if (id != null) 'id=?',
        if (name != null) nameCondition,
      ].join(' OR '),
      whereArgs: [?id, if (name != null) groups ? name : normalizeName(name)],
      limit: 2,
    );
    if (rows.isEmpty) {
      if (allowNew) return null;
      throw const AppError('recordUnavailableReload');
    }
    if (rows.length != 1) throw const AppError('m59MasterAmbiguous');
    final found = rows.single;
    if (found[archived] == 1 ||
        (name != null && found['name'] != name) ||
        (id != null && found['id'] != id)) {
      throw const AppError('m59Conflict');
    }
    return EntityId(found['id'] as String);
  }

  Future<_CatalogChange> _catalogProduct(
    DatabaseExecutor db,
    _CatalogRequest request,
    _CatalogSource source,
    _CatalogContext setup,
  ) async {
    final values = source.values;
    final options = request.options;
    String? get(CatalogField field) => values[field];
    final sku = get(CatalogField.sku), barcode = get(CatalogField.barcode);
    if (sku == null && barcode == null) {
      throw const AppError('m59IdentityRequired');
    }
    if ((sku?.length ?? 0) > 200 || (barcode?.length ?? 0) > 200) {
      throw const AppError('m59Value');
    }
    final matches = <String>{};
    for (final code in {sku, barcode}.whereType<String>()) {
      final same = await ProductCodeResolver.lookup(db, code);
      matches.addAll(same.map((row) => row['id'] as String));
    }
    if (matches.length > 1) throw const AppError('m59Conflict');
    final existingId = matches.singleOrNull;
    final old = existingId == null
        ? null
        : await _inventory.product(db, EntityId(existingId));
    if (old != null &&
        (old['is_deleted'] == 1 ||
            (sku != null && old['sku'] != sku) ||
            (barcode != null && old['barcode'] != barcode))) {
      throw const AppError('m59Conflict');
    }
    final name = get(CatalogField.name) ?? old?['name'] as String?;
    if (old != null && !options.updateExisting) {
      return _CatalogChange(
        CatalogPreviewRow(source.row, name, CatalogDisposition.skip),
      );
    }
    if (name == null || name.length > 200) throw const AppError('m59Missing');
    if (get(CatalogField.currency) case final currency?) {
      if (currency.toUpperCase() != setup.currency.code) {
        throw const AppError('currencyMismatch');
      }
    }
    final profile = setup.profile;
    void allow(bool enabled, List<CatalogField> fields) {
      if (!enabled && fields.any(values.containsKey)) {
        throw const AppError('m59Unsupported');
      }
    }

    allow(profile.barcode || old?['barcode'] == barcode && barcode != null, [
      CatalogField.barcode,
    ]);
    allow(profile.wholesale, [CatalogField.wholesale]);
    allow(profile.packaging, [
      CatalogField.packLabel,
      CatalogField.packSize,
      CatalogField.packCost,
      CatalogField.multipleUnits,
      ...CatalogField.flatUnits,
    ]);
    final expiryFlag = get(CatalogField.expiryEnabled);
    final explicitExpiry = expiryFlag == null
        ? null
        : CatalogValues.boolean(expiryFlag);
    // A SkyBee export contains false even when the form hides expiry. It can
    // round-trip this existing fact without activating a store feature.
    if (!profile.expiry &&
        (explicitExpiry == true || get(CatalogField.expiry) != null)) {
      throw const AppError('m59Unsupported');
    }
    allow(profile.warranty, [CatalogField.warranty]);
    allow(profile.groups, [CatalogField.group, CatalogField.groupId]);
    allow(profile.variants, [CatalogField.variant, CatalogField.distinction]);
    allow(profile.allows(StoreProfileFeature.singleSize), [
      CatalogField.size,
      CatalogField.sizeUnit,
    ]);
    allow(profile.allows(StoreProfileFeature.categories), [
      CatalogField.category,
      CatalogField.categoryId,
    ]);
    allow(profile.allows(StoreProfileFeature.suppliers), [
      CatalogField.supplier,
      CatalogField.supplierId,
    ]);
    allow(profile.allows(StoreProfileFeature.shelves), [
      CatalogField.shelf,
      CatalogField.shelfId,
    ]);
    allow(profile.allows(StoreProfileFeature.purchaseCost), [
      CatalogField.cost,
      CatalogField.packCost,
    ]);
    final unit = get(CatalogField.unit);
    final legacyBase =
        unit == null ||
        const {'pcs', 'pc', 'piece', 'pieces'}.contains(unit.toLowerCase());
    final flatUnit = CatalogField.flatUnits.any(values.containsKey);
    if (flatUnit &&
        (database.schemaVersion < 68 ||
            values.containsKey(CatalogField.multipleUnits))) {
      throw const AppError('m59Unsupported');
    }
    final explicitUnits =
        database.schemaVersion >= 68 &&
        (request.unitLabels ||
            flatUnit ||
            get(CatalogField.multipleUnits) != null);
    if (!legacyBase && !explicitUnits) {
      throw const AppError('m59ExplicitUnit');
    }
    if (!legacyBase && !profile.packaging && unit != old?['base_unit_label']) {
      throw const AppError('m59Unsupported');
    }
    final price = _catalogMoney(
      get(CatalogField.price),
      CatalogField.price,
      request,
      source,
      setup,
    );
    final wholesale = _catalogMoney(
      get(CatalogField.wholesale),
      CatalogField.wholesale,
      request,
      source,
      setup,
    );
    final retail =
        price ??
        (old == null
            ? null
            : Money.fromStoredMinor(
                old['selling_price_rupiah'] as int,
                setup.currency.code,
                setup.currency.scale,
              ));
    if (retail == null) throw const AppError('m59Missing');
    final usesPackFields =
        flatUnit &&
        (get(CatalogField.unitLabel) == null ||
            get(CatalogField.unitFactor) == null);
    final suppliedPackSize = _catalogQuantity(get(CatalogField.packSize));
    final suppliedPackLabel = get(CatalogField.packLabel);
    final packSize = suppliedPackSize ?? old?['pack_size'] as int?;
    final packLabel = suppliedPackLabel ?? old?['pack_label'] as String?;
    final group = await _catalogRelation(
      db,
      'product_groups',
      get(CatalogField.groupId),
      get(CatalogField.group),
    );
    final variant = ProductGroup.label(get(CatalogField.variant));
    final distinction = ProductGroup.label(get(CatalogField.distinction));
    if (group == null && (variant != null || distinction != null)) {
      throw const AppError('m581GroupUnavailable');
    }
    if (old != null &&
        (group != null || variant != null || distinction != null)) {
      final oldGroup = old['product_group_id'] as String?;
      final variantId = old['product_group_variant_id'];
      final oldVariant = variantId == null
          ? null
          : (await db.query(
              'product_group_variants',
              columns: ['label'],
              where: 'id=?',
              whereArgs: [variantId],
            )).singleOrNull?['label'];
      if (group?.value != oldGroup ||
          (variant != null && variant != oldVariant) ||
          (distinction != null &&
              distinction != old['product_group_distinction'])) {
        throw const AppError('m59Unsupported');
      }
    }
    Future<EntityId?> relation(
      String table,
      CatalogField id,
      CatalogField name,
      String prior,
    ) async =>
        await _catalogRelation(db, table, get(id), get(name)) ??
        (old?[prior] == null ? null : EntityId(old![prior] as String));

    final oldAttributes = old == null ? null : ProductAttributes.fromRow(old);
    final size = get(CatalogField.size);
    final sizeMilli = size == null
        ? oldAttributes?.sizeMilli
        : checkedNonNegative(
            CatalogValues.decimal(
              size,
              3,
              options.numbers,
              invariant:
                  request.invariant ||
                  source.numericCells.contains(CatalogField.size),
            ),
          );
    final contents = <ProductUnitInput>[];
    if (get(CatalogField.multipleUnits) case final encoded?) {
      if (database.schemaVersion < 68) throw const AppError('m59Unsupported');
      contents.addAll(
        _decodeCatalogUnits(encoded, setup.currency.code, setup.currency.scale),
      );
    }
    if (flatUnit) {
      final label = get(CatalogField.unitLabel) ?? suppliedPackLabel;
      final factor =
          _catalogQuantity(get(CatalogField.unitFactor)) ?? suppliedPackSize;
      if (label == null || factor == null || factor <= 0) {
        throw const AppError('m511UnitInvalid');
      }
      contents.add(
        ProductUnitInput(
          label: ProductUnit.validateLabel(label),
          factor: Quantity.positive(factor).value,
          barcode: get(CatalogField.unitBarcode),
          price: _catalogMoney(
            get(CatalogField.unitPrice),
            CatalogField.unitPrice,
            request,
            source,
            setup,
          ),
          purchase:
              get(CatalogField.unitPurchase) == null ||
              CatalogValues.boolean(get(CatalogField.unitPurchase)!),
          sale:
              get(CatalogField.unitSale) == null ||
              CatalogValues.boolean(get(CatalogField.unitSale)!),
        ),
      );
    }
    final unitEdits = await _catalogUnitsOn(
      db,
      contents,
      existingId,
      setup.currency,
      sku ?? old?['sku'] as String?,
      barcode ?? old?['barcode'] as String?,
      flatFields: flatUnit ? values.keys.toSet() : null,
      legacyLabel: usesPackFields ? (old?['pack_label'] as String?) : packLabel,
    );
    final fileBase = explicitUnits ? unit : null;
    final input = ProductInput(
      name: name,
      sellingPrice: retail,
      sku: sku ?? old?['sku'] as String?,
      barcode: barcode ?? old?['barcode'] as String?,
      categoryId: await relation(
        'categories',
        CatalogField.categoryId,
        CatalogField.category,
        'category_id',
      ),
      masterSupplierId: await relation(
        'suppliers',
        CatalogField.supplierId,
        CatalogField.supplier,
        'master_supplier_id',
      ),
      shelfId: await relation(
        'shelves',
        CatalogField.shelfId,
        CatalogField.shelf,
        'shelf_id',
      ),
      wholesalePrice:
          wholesale ??
          (old?['wholesale_price_minor'] == null
              ? null
              : Money.fromStoredMinor(
                  old!['wholesale_price_minor'] as int,
                  setup.currency.code,
                  setup.currency.scale,
                )),
      packLabel: usesPackFields ? (old?['pack_label'] as String?) : packLabel,
      packSize: usesPackFields ? (old?['pack_size'] as int?) : packSize,
      units: unitEdits,
      baseUnit:
          database.schemaVersion >= 68 &&
              profile.packaging &&
              fileBase != (old?['base_unit_label'] ?? 'pcs')
          ? fileBase
          : null,
      minStock:
          _catalogQuantity(get(CatalogField.minStock)) ??
          old?['min_stock'] as int? ??
          5,
      lowStockEnabled: get(CatalogField.lowStock) == null
          ? (old == null || old['low_stock_enabled'] != 0)
          : CatalogValues.boolean(get(CatalogField.lowStock)!),
      expiryEnabled:
          explicitExpiry ??
          (old?['expiry_enabled'] == 1 || get(CatalogField.expiry) != null),
      warrantyMonths: _catalogQuantity(get(CatalogField.warranty)),
      attributes: ProductAttributes(
        sizeMilli: sizeMilli,
        unit: get(CatalogField.sizeUnit)?.toLowerCase() ?? oldAttributes?.unit,
        shelf: oldAttributes?.shelf,
        note: get(CatalogField.note) ?? oldAttributes?.note,
      ),
      aliases: old == null
          ? const []
          : [
              for (final row in await db.query(
                'product_aliases',
                columns: ['normalized_alias'],
                where: 'product_id=?',
                whereArgs: [existingId],
              ))
                row['normalized_alias'] as String,
            ],
    );
    final oldId = existingId == null ? null : EntityId(existingId);
    final newColumns = await _inventory.validateProduct(db, input, oldId);
    final trackText = get(CatalogField.tracking);
    final explicitTracking = trackText == null
        ? null
        : CatalogValues.boolean(trackText);
    final suppliedStock = options.openingStock
        ? _catalogQuantity(get(CatalogField.stock))
        : null;
    final tracking = old == null
        ? explicitTracking ??
              switch (setup.policy.stockMode) {
                StockMode.off => false,
                StockMode.all => true,
                StockMode.partial => suppliedStock != null,
              }
        : old['stock_tracking_enabled'] != 0;
    if ((explicitTracking != null && explicitTracking != tracking) ||
        (setup.policy.stockMode == StockMode.off && tracking) ||
        (setup.policy.stockMode == StockMode.all && !tracking)) {
      throw const AppError('m53StockModeConflict');
    }
    final quantity = tracking
        ? suppliedStock ?? (options.confirmEmptyStock ? 0 : null)
        : null;
    if ((!tracking && suppliedStock != null) ||
        (old == null && tracking && quantity == null)) {
      throw const AppError('m53InitialQuantityRequired');
    }
    if (quantity != null && quantity > 999999) {
      throw const AppError('m52InitialQuantityLimit');
    }
    final baseCost = _catalogCost(CatalogField.cost, request, source, setup);
    final packCost = _catalogCost(
      CatalogField.packCost,
      request,
      source,
      setup,
    );
    if (packCost != null &&
        (baseCost != null ||
            !tracking ||
            packSize == null ||
            packLabel == null ||
            quantity == null ||
            quantity % packSize != 0)) {
      throw const AppError('m31ConflictingInput');
    }
    final cost = baseCost ?? packCost;
    final day = get(CatalogField.expiry);
    final expiry = day == null ? null : CatalogValues.date(day, options.dates);
    if (expiry != null &&
        (!input.expiryEnabled || (tracking && (quantity ?? 0) == 0))) {
      throw const AppError('m59Unsupported');
    }
    if (old == null || expiry?.iso != old['reference_expiry_date']) {
      validateNewExpiry(expiry, access.clock.now);
    }
    if (cost?.micros == 0 && !options.confirmFree) {
      throw const AppError('m59ConfirmZero');
    }
    if (old == null &&
        (profile.ui.requirePurchaseCost ||
            (setup.policy.cost && (!tracking || (quantity ?? 0) > 0))) &&
        cost == null) {
      throw const AppError('purchasePriceIsRequiredForInitialStock');
    }
    if (old != null && tracking && (cost != null || expiry != null)) {
      throw const AppError('m59Unsupported');
    }
    if (old != null &&
        unitEdits.isEmpty &&
        newColumns.entries.every((entry) => old[entry.key] == entry.value) &&
        (input.warrantyMonths == null ||
            input.warrantyMonths == old['warranty_months']) &&
        (baseCost == null || baseCost.micros == old['reference_cost_micros']) &&
        (expiry == null || expiry.iso == old['reference_expiry_date'])) {
      return _CatalogChange(
        CatalogPreviewRow(source.row, name, CatalogDisposition.skip),
      );
    }
    final before = old == null
        ? const <CatalogField, String>{}
        : {
            CatalogField.name: old['name'] as String,
            CatalogField.sku: old['sku'] as String,
            CatalogField.price: old['selling_price_rupiah'].toString(),
            CatalogField.currency: setup.currency.code,
            if (old['barcode'] case final String value)
              CatalogField.barcode: value,
            if (tracking) CatalogField.stock: old['stock_quantity'].toString(),
          };
    final preview = CatalogPreviewRow(
      source.row,
      name,
      old == null ? CatalogDisposition.add : CatalogDisposition.update,
      before: Map.unmodifiable(before),
      after: Map.unmodifiable({
        ...values,
        CatalogField.name: name,
        CatalogField.tracking: tracking ? '1' : '0',
        CatalogField.currency: setup.currency.code,
        if (old != null || quantity == null) CatalogField.stock: '',
        if (old == null && quantity != null)
          CatalogField.stock: quantity.toString(),
      }),
    );
    if (oldId != null) {
      return _CatalogChange(
        preview,
        write: (txn) async {
          await _inventory.editProduct(
            txn,
            oldId,
            input,
            old!['revision'] as int,
            referenceCost: baseCost,
            confirmedFree: options.confirmFree,
            referenceExpiry: expiry,
          );
        },
      );
    }
    final purchase = packCost == null
        ? null
        : StockPurchase(
            StockInput(
              quantity! ~/ packSize!,
              unit: StockInputUnit.pack,
              packSize: packSize,
              packLabel: packLabel,
            ),
            packCost,
          );
    final errors = masterPriceErrors(
      retail: retail,
      wholesale: input.wholesalePrice,
      costMicros: cost?.micros,
      costQuantity: packCost == null ? 1 : packSize!,
    );
    if (errors.isNotEmpty) throw AppError(errors.first);
    return _CatalogChange(
      preview,
      write: (txn) async {
        await _inventory.createProduct(
          txn,
          input,
          initialQuantity: purchase == null ? quantity : null,
          initialPurchase: purchase,
          unitCost: tracking ? baseCost : null,
          referenceCost: tracking ? null : baseCost,
          stockTracking: tracking,
          expiry: expiry,
          confirmedFree: options.confirmFree,
          group: group,
          choice: ProductGroupChoice(
            variant: variant,
            distinction: distinction,
          ),
        );
      },
    );
  }

  static List<ProductUnitInput> _decodeCatalogUnits(
    String text,
    String currency,
    int scale,
  ) {
    final rows = (jsonDecode(text) as List).cast<Map<String, dynamic>>();
    const allowed = {
      'id',
      'label',
      'alias',
      'factor',
      'priceMinor',
      'barcode',
      'active',
      'purchase',
      'sale',
    };
    final submitted = <String>{};
    bool flag(Map<String, dynamic> row, String key, {bool fallback = true}) =>
        switch (row[key]) {
          null => fallback,
          true || 1 => true,
          false || 0 => false,
          _ => throw const AppError('m511UnitInvalid'),
        };
    return [
      for (final row in rows)
        (() {
          if (row.keys.any((key) => !allowed.contains(key))) {
            throw const AppError('m511UnitInvalid');
          }
          final label = ProductUnit.validateLabel(row['label'] as String);
          final factor = Quantity.positive(row['factor'] as int).value;
          final alias = _optional(row['alias'] as String?);
          final code = _optional(row['barcode'] as String?);
          if ((alias?.length ?? 0) > 80 || (code?.length ?? 0) > 256) {
            throw const AppError('m511UnitInvalid');
          }
          if (code != null && !submitted.add(code)) {
            throw const AppError('m59FileDuplicate');
          }
          final price = row['priceMinor'] as int?;
          final purchase = flag(row, 'purchase'), sale = flag(row, 'sale');
          if (!purchase && !sale) throw const AppError('m511UnitInvalid');
          return ProductUnitInput(
            id: row['id'] == null ? null : EntityId(row['id'] as String),
            label: label,
            factor: factor,
            alias: alias,
            barcode: code,
            price: price == null
                ? null
                : Money.fromStoredMinor(price, currency, scale),
            active: flag(row, 'active'),
            purchase: purchase,
            sale: sale,
          );
        })(),
    ];
  }

  Future<List<ProductUnitInput>> _catalogUnitsOn(
    DatabaseExecutor db,
    List<ProductUnitInput> contents,
    String? skuId,
    CurrencyPolicy currency,
    String? sku,
    String? baseCode, {
    Set<CatalogField>? flatFields,
    String? legacyLabel,
  }) async {
    if (contents.isEmpty) return const [];
    final old = skuId == null
        ? const <Map<String, Object?>>[]
        : await db.query(
            'product_units',
            where: 'product_id=? AND legacy=0',
            whereArgs: [skuId],
          );
    final edits = <ProductUnitInput>[];
    final claimed = <String>{};
    for (var unit in contents) {
      final requestedId = unit.id?.value;
      final barcode = unit.barcode;
      final matches = old
          .where(
            (row) =>
                row['id'] == requestedId ||
                (barcode != null && row['barcode'] == barcode) ||
                normalizeName(row['label'] as String) ==
                    normalizeName(unit.label),
          )
          .toList();
      if (matches.length > 1) throw const AppError('m59Conflict');
      final match = matches.firstOrNull;
      if (flatFields != null && match != null) {
        unit = ProductUnitInput(
          label: unit.label,
          factor: unit.factor,
          alias: match['alias'] as String?,
          active: match['active'] == 1,
          barcode: barcode ?? match['barcode'] as String?,
          price:
              unit.price ??
              (match['price_minor'] == null
                  ? null
                  : Money.fromStoredMinor(
                      match['price_minor'] as int,
                      currency.code,
                      currency.scale,
                    )),
          purchase: flatFields.contains(CatalogField.unitPurchase)
              ? unit.purchase
              : match['purchase_enabled'] == 1,
          sale: flatFields.contains(CatalogField.unitSale)
              ? unit.sale
              : match['sale_enabled'] == 1,
        );
      }
      if (flatFields != null &&
          ((!unit.purchase && !unit.sale) ||
              (unit.barcode?.length ?? 0) > 256 ||
              (legacyLabel != null &&
                  normalizeName(legacyLabel) == normalizeName(unit.label)))) {
        throw const AppError('m511UnitInvalid');
      }
      final assignedCode = unit.barcode;
      final id = match?['id'] as String?;
      if (id != null && !claimed.add(id)) {
        throw const AppError('m59FileDuplicate');
      }
      if (barcode != null) {
        if (barcode == sku ||
            barcode == baseCode ||
            RecoveryMnemonic.isRecoveryQr(barcode) ||
            SaleReceiptCode.isSaleQr(barcode) ||
            ProductLabelCode.productId(barcode) != null) {
          throw const AppError('m59Conflict');
        }
        final collision = await db.rawQuery(
          '''SELECT 1 FROM products WHERE sku=? OR barcode=?
          UNION ALL SELECT 1 FROM product_units WHERE barcode=? AND id<>? LIMIT 1''',
          [barcode, barcode, barcode, id ?? ''],
        );
        if (collision.isNotEmpty) throw const AppError('m59Conflict');
      }
      if (match != null &&
          match['label'] == unit.label &&
          match['alias'] == unit.alias &&
          match['factor'] == unit.factor &&
          match['barcode'] == assignedCode &&
          match['price_minor'] == unit.price?.amountMinor &&
          match['active'] == (unit.active ? 1 : 0) &&
          match['purchase_enabled'] == (unit.purchase ? 1 : 0) &&
          match['sale_enabled'] == (unit.sale ? 1 : 0)) {
        continue;
      }
      edits.add(
        ProductUnitInput(
          id: id == null ? null : EntityId(id),
          label: unit.label,
          alias: unit.alias,
          factor: unit.factor,
          barcode: assignedCode,
          price: unit.price,
          active: unit.active,
          purchase: unit.purchase,
          sale: unit.sale,
        ),
      );
    }
    return edits;
  }

  int? _catalogQuantity(String? value) =>
      value == null ? null : parseWholeQuantity(value);

  Money? _catalogMoney(
    String? value,
    CatalogField field,
    _CatalogRequest request,
    _CatalogSource source,
    _CatalogContext setup,
  ) => value == null
      ? null
      : Money(
          _catalogAmount(value, field, request, source, setup, 0),
          setup.currency.code,
          setup.currency.scale,
        );

  CostAmount? _catalogCost(
    CatalogField field,
    _CatalogRequest request,
    _CatalogSource source,
    _CatalogContext setup,
  ) {
    final value = source.values[field];
    return value == null
        ? null
        : CostAmount(
            _catalogAmount(value, field, request, source, setup, 6),
            currencyCode: setup.currency.code,
            currencyScale: setup.currency.scale,
          );
  }

  int _catalogAmount(
    String value,
    CatalogField field,
    _CatalogRequest request,
    _CatalogSource source,
    _CatalogContext setup,
    int extras,
  ) {
    final amount = CatalogValues.currencyAmount(value, setup.currency);
    return checkedNonNegative(
      CatalogValues.decimal(
        amount,
        setup.currency.scale + extras,
        request.options.numbers,
        invariant: request.invariant || source.numericCells.contains(field),
      ),
    );
  }
}
