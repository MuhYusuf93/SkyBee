import '../../../core/presentation/delayed_operation_status.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../l10n/localization.dart';
import '../../inventory/application/inventory_service.dart';
import '../../management/presentation/management_gate.dart';
import '../../settings/presentation/language_button.dart';
import '../application/catalog_document.dart';
import '../application/catalog_export.dart';
import '../application/catalog_mapping.dart';
import '../application/catalog_transfer_io.dart';

class CatalogTransferScreen extends StatefulWidget {
  const CatalogTransferScreen({super.key});

  @override
  State<CatalogTransferScreen> createState() => _CatalogTransferScreenState();
}

class _CatalogTransferScreenState extends State<CatalogTransferScreen> {
  final _headerNumber = TextEditingController();
  final _scroll = ScrollController();
  StreamSubscription<int>? _session;
  StreamSubscription<Object?>? _replacement;
  late final AppServices _app;
  Timer? _selectionExpiry;
  Uint8List? _picked;
  CatalogExportTarget? _target;
  CatalogWorkbook? _book;
  Uint8List? _bytes;
  CatalogRow? _header;
  CatalogImportPlan? _plan;
  final _previewSource = CatalogPreviewSession();
  var _suggestions = <int, CatalogField>{};
  var _mapping = <int, CatalogField>{};
  var _data = CatalogData.products;
  var _format = CatalogFileFormat.xlsx;
  var _numbers = CatalogNumberStyle.review;
  var _dates = CatalogDateOrder.review;
  var _language = 'id';
  var _delimiter = '';
  var _sheetIndex = 0, _columnPage = 0;
  var _workLabel = 'loading';
  CatalogPostingProgress? _posting;
  bool _busy = false, _cancel = false, _problems = false, _pagePosted = false;
  bool _pickerActive = false, _exportVerified = false, _pageNeedsReview = false;
  bool _opening = false,
      _zero = false,
      _free = false,
      _cached = false,
      _updates = false;
  String? _error;

  CatalogSheet? get _sheet => _book?.sheets[_sheetIndex];
  bool get _open =>
      mounted && !_cancel && ModalRoute.of(context)?.isCurrent != false;

  @override
  void initState() {
    super.initState();
    _app = context.read<AppServices>();
    _session = _app.management.sessionChanges.listen((_) {
      if (!_app.management.isUnlocked) {
        _clearStage(
          pickerSuspended:
              _pickerActive && _app.management.hasSystemInteraction,
        );
      }
    });
    _replacement = _app.database.replacements.listen((_) => _clearStage());
  }

  void _clearStage({bool pickerSuspended = false}) {
    if (!mounted) return;
    setState(() {
      if (!pickerSuspended) _cancel = true;
      _discardSelection();
      _bytes = null;
      _book = null;
      _selectHeader(null);
      _error = null;
      _exportVerified = false;
    });
  }

  void _discardSelection() {
    _selectionExpiry?.cancel();
    _selectionExpiry = null;
    _picked = null;
    final target = _target;
    _target = null;
    if (target != null) {
      unawaited(
        _app.catalogTransferIo
            .cancel(target)
            .onError<PlatformException>((_, _) {}),
      );
    }
  }

  void _expireSelection() {
    _selectionExpiry = Timer(const Duration(minutes: 2), () {
      if (mounted) setState(_discardSelection);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_book == null) _language = Localizations.localeOf(context).languageCode;
  }

  @override
  void dispose() {
    _discardSelection();
    unawaited(_session?.cancel());
    unawaited(_replacement?.cancel());
    _headerNumber.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _run(
    Future<void> Function() action, {
    String? platformError,
    String label = 'loading',
  }) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _cancel = false;
      _error = null;
      _workLabel = label;
      _exportVerified = false;
    });
    try {
      await action();
    } on AppError catch (error) {
      if (mounted && !_cancel) setState(() => _error = error.message);
    } on PlatformException {
      if (mounted && !_cancel) {
        setState(() => _error = platformError ?? 'm59FileReadFailed');
      }
    } on Object catch (error) {
      if (mounted && !_cancel) setState(() => _error = safeError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pick() => _run(() async {
    final bytes = await _selectWithPicker(
      () => _app.catalogTransferIo.pick(stillOpen: _acceptPicker),
    );
    if (bytes == null || !_acceptPicker()) return;
    if (_app.management.isUnlocked && _open) {
      await _decodePicked(bytes);
    } else {
      setState(() {
        _picked = bytes;
        _expireSelection();
      });
    }
  });

  bool _acceptPicker() => mounted && !_cancel;

  Future<T> _selectWithPicker<T>(Future<T> Function() select) async {
    _pickerActive = true;
    try {
      return await select();
    } finally {
      _pickerActive = false;
    }
  }

  Future<void> _decodePicked(Uint8List bytes) async {
    await _app.management.authorizeCurrent();
    if (!_open) return;
    final book = await compute(_decode, (bytes, ''));
    if (!_open) return;
    await _app.management.authorizeCurrent();
    if (!_open) return;
    setState(() {
      _bytes = book.delimiter == null ? null : bytes;
      _book = book;
      _delimiter = '';
      _sheetIndex = _suggestSheet(book);
      _resetHeader();
    });
  }

  Future<void> _openSelection() => _run(() async {
    final bytes = _picked!;
    setState(_discardSelection);
    await _decodePicked(bytes);
  });

  static CatalogWorkbook _decode((Uint8List, String) args) =>
      CatalogMapping.decode(
        args.$1,
        delimiter: args.$2.isEmpty ? null : args.$2,
      );

  int _suggestSheet(CatalogWorkbook book) {
    final matching = book.sheets.indexWhere((sheet) {
      final header = CatalogMapping.header(_data, sheet);
      return header != null && CatalogMapping.official(_data, header);
    });
    if (matching >= 0) return matching;
    final generic = book.sheets.indexWhere(
      (sheet) =>
          !RegExp(
            r'(summary|report|ringkasan|laporan)',
            caseSensitive: false,
          ).hasMatch(sheet.name) &&
          CatalogMapping.header(_data, sheet) != null,
    );
    return generic < 0 ? 0 : generic;
  }

  Future<void> _changeDelimiter(String value) => _run(() async {
    final bytes = _bytes;
    if (bytes == null) return;
    final book = await compute(_decode, (bytes, value));
    if (!_open) return;
    setState(() {
      _book = book;
      _delimiter = value;
      _resetHeader();
    });
  });

  void _resetHeader() {
    final sheet = _sheet;
    _selectHeader(
      sheet == null
          ? null
          : CatalogMapping.header(_data, sheet) ?? sheet.rows.firstOrNull,
    );
  }

  void _selectHeader(CatalogRow? selected) {
    _previewSource.clear();
    _header = selected;
    _headerNumber.text = selected?.number.toString() ?? '';
    _columnPage = 0;
    _suggestions = selected == null
        ? {}
        : CatalogMapping.suggest(
            _data,
            selected,
            _sheet!.rows.where((row) => row.number > selected.number),
          );
    _mapping = Map.of(_suggestions);
    _plan = null;
    _posting = null;
    _pagePosted = false;
    _pageNeedsReview = false;
  }

  Future<void> _mappingProfile(bool load) => _run(() async {
    final header = _header;
    if (header == null) return;
    final io = _app.catalogTransferIo;
    if (!load) {
      await io.storeMapping(_data, header, _mapping);
      return;
    }
    final mapping = await io.loadMapping(_data, header);
    if (mapping == null) throw const AppError('m59ProfileMissing');
    if (_open) setState(() => _mapping = mapping);
  });

  Future<void> _preview([int offset = 0]) => _run(() async {
    final sheet = _sheet, header = _header;
    if (sheet == null || header == null) throw const AppError('m59Missing');
    final plan = await _app.inventory.previewCatalog(
      data: _data,
      sheet: sheet,
      header: header,
      mapping: _mapping,
      options: CatalogImportOptions(
        numbers: _numbers,
        dates: _dates,
        openingStock: _opening,
        confirmEmptyStock: _zero,
        confirmFree: _free,
        allowCached: _cached,
        updateExisting: _updates,
      ),
      delimited: _book!.delimiter != null,
      offset: offset,
      session: _previewSource,
      stillOpen: () => _open,
    );
    if (!_open) return;
    setState(() {
      _plan = plan;
      _posting = null;
      _pagePosted = false;
      _pageNeedsReview = false;
      _problems = false;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }, label: 'm59PreparingReview');

  Future<void> _post(CatalogImportPlan plan) async {
    final updates = plan.count(CatalogDisposition.update);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: Text(tr(dialog, 'm59Commit')),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tr(dialog, 'm59ConfirmImport')),
            Text(tr(dialog, 'm59CommitGroups')),
            if (updates > 0) Text(tr(dialog, 'm59ConfirmBackup')),
            for (final state in CatalogDisposition.values)
              if (state != CatalogDisposition.skip)
                Text('${tr(dialog, _status(state))} · ${plan.count(state)}'),
            if (plan.skippedInOpenGroups > 0)
              Text(
                '${tr(dialog, 'm59SkippedFromPosting')} · ${plan.skippedInOpenGroups}',
              ),
            Wrap(
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(dialog, false),
                  child: Text(tr(dialog, 'cancel')),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(dialog, true),
                  child: Text(tr(dialog, 'm59Commit')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (confirm != true || !mounted || !identical(plan, _plan)) return;
    await _run(
      () async {
        final app = _app;
        final grant = app.management.generation;
        final generation = app.database.generation;
        bool sameContext() =>
            mounted &&
            identical(_plan, plan) &&
            grant == app.management.generation &&
            generation == app.database.generation;
        try {
          final backup = updates == 0
              ? null
              : await app.inventory.backupCatalogUpdate(
                  plan,
                  app.backups,
                  stillOpen: () => _open,
                );
          await app.inventory.postCatalog(
            plan,
            backup: backup,
            stillOpen: () => _open,
            postingStatus: (status) {
              if (sameContext() && status != _posting) {
                setState(() {
                  _posting = status;
                  _workLabel = switch (status.phase) {
                    CatalogPostingPhase.waiting => 'm59WaitingToSave',
                    CatalogPostingPhase.validating => 'm59ValidatingGroup',
                    CatalogPostingPhase.writing => 'm59SavingGroup',
                    CatalogPostingPhase.stopped ||
                    CatalogPostingPhase.finished => _workLabel,
                  };
                });
              }
            },
          );
          if (sameContext()) {
            setState(() => _pagePosted = true);
          }
        } catch (_) {
          if (sameContext()) {
            setState(() => _pageNeedsReview = true);
          }
          rethrow;
        }
      },
      platformError: 'm59FailedRow',
      label: updates > 0 ? 'm59BackingUpChanges' : 'm59WaitingToSave',
    );
  }

  Future<void> _export(bool template) => _run(() async {
    final app = _app;
    final artifact = await app.catalogExport.create(
      _data,
      _format,
      _language,
      template: template,
      stillOpen: () => _open,
    );
    if (_open) await _save(artifact);
  }, label: 'm59PreparingFile');

  Future<void> _issues(CatalogImportPlan plan) => _run(() async {
    final day = _app.management.clock.now
        .toLocal()
        .toIso8601String()
        .replaceAll(RegExp(r'[-:]'), '')
        .replaceFirst('T', '-')
        .substring(0, 15);
    final rows = <List<String?>>[
      [tr(context, 'm59Row'), tr(context, 'm59Problem')],
      for (final row in plan.rows)
        if (row.disposition == CatalogDisposition.problem)
          [row.row.toString(), tr(context, row.message!)],
    ];
    final bytes = CatalogFileEncoder.encode([
      (name: 'Issues', rows: rows),
    ], CatalogFileFormat.csv);
    await _save(
      CatalogArtifact(
        'SkyBee-Impor-Masalah-$day.csv',
        CatalogFileFormat.csv,
        bytes,
      ),
    );
  });

  Future<void> _save(CatalogArtifact artifact) async {
    final io = _app.catalogTransferIo;
    if (kIsWeb) {
      await io.download(artifact, stillOpen: () => _open);
      return;
    }
    final target = await _selectWithPicker(
      () => io.chooseDestination(artifact, stillOpen: _acceptPicker),
    );
    if (target == null) return;
    if (!_acceptPicker()) {
      await io.cancel(target);
      return;
    }
    setState(() {
      _target = target;
      _expireSelection();
    });
  }

  Future<void> _writeSelection() => _run(
    () async {
      final target = _target!;
      try {
        await _app.catalogTransferIo.write(target, stillOpen: () => _open);
        if (_open) setState(() => _exportVerified = true);
      } finally {
        if (mounted) setState(_discardSelection);
      }
    },
    platformError: 'm59FileWriteFailed',
    label: 'm59VerifyingFile',
  );

  String _status(CatalogDisposition status) => switch (status) {
    CatalogDisposition.add => 'm59NewRow',
    CatalogDisposition.update => 'm59Updated',
    CatalogDisposition.skip => 'm59Existing',
    CatalogDisposition.problem => 'm59Problem',
  };

  Widget _select<T extends Object>(
    String label,
    T value,
    List<T> items,
    String Function(T) display,
    ValueChanged<T> change,
  ) => DropdownButtonFormField<T>(
    key: ValueKey((label, value)),
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: tr(context, label)),
    items: [
      for (final item in items)
        DropdownMenuItem(
          value: item,
          child: Text(
            display(item),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
    ],
    onChanged: _busy
        ? null
        : (next) {
            if (next != null) change(next);
          },
  );

  Widget _choice(String label, bool value, ValueChanged<bool> change) =>
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        value: value,
        title: Text(tr(context, label)),
        onChanged: _busy
            ? null
            : (next) => setState(() => change(next ?? false)),
      );

  List<Widget> _sourceControls() {
    final lang = Localizations.localeOf(context).languageCode;
    final book = _book;
    final sheet = _sheet;
    final header = _header;
    final sample = header == null
        ? const <CatalogRow>[]
        : sheet!.rows
              .where((row) => row.number > header.number)
              .take(3)
              .toList();
    final columns = [
      header?.cells.length ?? 0,
      for (final row in sample) row.cells.length,
    ].reduce((a, b) => a > b ? a : b);
    return [
      _select(
        'm59DataType',
        _data,
        CatalogData.values,
        (item) => tr(context, item.label),
        (value) => setState(() {
          _data = value;
          if (book != null) _sheetIndex = _suggestSheet(book);
          _resetHeader();
        }),
      ),
      const SizedBox(height: 12),
      FilledButton.icon(
        key: const ValueKey('m59-pick'),
        onPressed: _busy ? null : _pick,
        icon: const Icon(Icons.file_open_outlined),
        label: Text(tr(context, 'm59PickFile')),
      ),
      if (book == null) Text(tr(context, 'm59Formats')),
      if (book?.delimiter != null)
        _select(
          'm59Delimiter',
          _delimiter,
          ['', ...CatalogDelimited.delimiters],
          (value) => tr(context, switch (value) {
            ',' => 'm59Comma',
            ';' => 'm59Semicolon',
            '\t' => 'm59Tab',
            _ => 'm59AutoDelimiter',
          }),
          _changeDelimiter,
        ),
      if (book != null) ...[
        _select(
          'm59Worksheet',
          _sheetIndex,
          List.generate(book.sheets.length, (i) => i),
          (i) => book.sheets[i].name,
          (value) => setState(() {
            _sheetIndex = value;
            _resetHeader();
          }),
        ),
        TextField(
          controller: _headerNumber,
          enabled: !_busy,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: tr(context, 'm59Header')),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: _busy
                ? null
                : () => setState(
                    () => _selectHeader(
                      sheet?.rows
                          .where(
                            (row) =>
                                row.number == int.tryParse(_headerNumber.text),
                          )
                          .firstOrNull,
                    ),
                  ),
            child: Text(tr(context, 'm59ApplyHeader')),
          ),
        ),
        if (header == null) Text(tr(context, 'm59Missing')),
      ],
      if (header != null) ...[
        Text(
          tr(context, 'm59Mapping'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Text(tr(context, 'm59ManualMapping')),
        for (
          var col = _columnPage * 10;
          col < columns && col < (_columnPage + 1) * 10;
          col++
        ) ...[
          const Divider(),
          Text(
            '${col + 1} · ${header.at(col)?.value ?? '—'}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          for (final row in sample)
            Text(
              row.at(col)?.value ?? '—',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          if (_mapping[col] != null && _mapping[col] == _suggestions[col])
            Text(
              tr(context, 'm59Suggested'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          _select(
            'm59Mapping',
            _mapping[col]?.index ?? -1,
            [-1, ..._data.mappingFields.map((field) => field.index)],
            (value) => value < 0
                ? tr(context, 'm59Ignore')
                : CatalogField.values[value].label(lang),
            (value) => setState(() {
              if (value < 0) {
                _mapping.remove(col);
              } else {
                final field = CatalogField.values[value];
                _mapping.removeWhere((_, current) => field == current);
                _mapping[col] = field;
              }
            }),
          ),
        ],
        Wrap(
          spacing: 8,
          children: [
            if (_columnPage > 0)
              TextButton(
                onPressed: _busy ? null : () => setState(() => _columnPage--),
                child: Text(tr(context, 'm59PagePrevious')),
              ),
            if (columns > (_columnPage + 1) * 10)
              TextButton(
                onPressed: _busy ? null : () => setState(() => _columnPage++),
                child: Text(tr(context, 'm59PageNext')),
              ),
            TextButton(
              onPressed: _busy ? null : () => _mappingProfile(false),
              child: Text(tr(context, 'm59ProfileSave')),
            ),
            TextButton(
              onPressed: _busy ? null : () => _mappingProfile(true),
              child: Text(tr(context, 'm59ProfileLoad')),
            ),
          ],
        ),
        if (_data == CatalogData.products) ...[
          _select(
            'm59NumberFormat',
            _numbers,
            CatalogNumberStyle.values,
            (number) => tr(context, switch (number) {
              CatalogNumberStyle.review => 'm59Neutral',
              CatalogNumberStyle.indonesian => 'm59Indonesian',
              CatalogNumberStyle.english => 'm59English',
            }),
            (value) => setState(() => _numbers = value),
          ),
          _select(
            'm59DateOrder',
            _dates,
            CatalogDateOrder.values,
            (date) => tr(context, switch (date) {
              CatalogDateOrder.review => 'm59Neutral',
              CatalogDateOrder.dayFirst => 'm59DayFirst',
              CatalogDateOrder.monthFirst => 'm59MonthFirst',
            }),
            (value) => setState(() => _dates = value),
          ),
          _choice('m59OpeningStock', _opening, (value) => _opening = value),
          _choice('m59EmptyStock', _zero, (value) => _zero = value),
          _choice('m59ConfirmZero', _free, (value) => _free = value),
          if (!kIsWeb)
            _choice('m59UpdateExisting', _updates, (value) => _updates = value),
        ],
        _choice('m59CacheFormula', _cached, (value) => _cached = value),
        FilledButton(
          key: const ValueKey('m59-preview'),
          onPressed: _busy ? null : _preview,
          child: Text(tr(context, 'm59ReviewMapping')),
        ),
      ],
      const Divider(),
      Text(tr(context, 'm59ExportScope')),
      _select(
        'm59FileFormat',
        _format,
        CatalogFileFormat.values,
        (item) => item.name.toUpperCase(),
        (value) => setState(() => _format = value),
      ),
      _select(
        'language',
        _language,
        ['id', 'en'],
        (item) => tr(context, item == 'id' ? 'm59IdHeader' : 'm59EnHeader'),
        (value) => setState(() => _language = value),
      ),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          OutlinedButton(
            onPressed: _busy ? null : () => _export(true),
            child: Text(tr(context, 'm59Template')),
          ),
          OutlinedButton(
            onPressed: _busy ? null : () => _export(false),
            child: Text(tr(context, 'm59Export')),
          ),
        ],
      ),
    ];
  }

  List<Widget> _previewControls(CatalogImportPlan plan) {
    final problems = plan.count(CatalogDisposition.problem);
    final writes = plan.approvedWrites;
    final posting = _posting;
    final lang = Localizations.localeOf(context).languageCode;
    return [
      Text(
        tr(context, 'm59Preview'),
        style: Theme.of(context).textTheme.titleLarge,
      ),
      Text(tr(context, 'm59SelectedPage')),
      Text(
        '${plan.nextOffset - plan.rows.length + 1}–${plan.nextOffset} / ${plan.total}',
      ),
      for (final status in CatalogDisposition.values)
        if (status != CatalogDisposition.skip)
          Text('${tr(context, _status(status))} · ${plan.count(status)}'),
      if (plan.alreadyPosted > 0)
        Text('${tr(context, 'm59PreviouslyStored')} · ${plan.alreadyPosted}'),
      if (plan.skippedInOpenGroups > 0)
        Text(
          '${tr(context, 'm59SkippedFromPosting')} · ${plan.skippedInOpenGroups}',
        ),
      if (posting != null) ...[
        Text(
          '${tr(context, 'm59StoredOnPage')} · ${posting.stored} / ${posting.approved}',
        ),
        if (posting.failed > 0)
          Text('${tr(context, 'm59FailedOnPage')} · ${posting.failed}'),
        if (posting.failedRow case final row?)
          Text('${tr(context, 'm59Row')} $row'),
        if (posting.remaining > 0)
          Text('${tr(context, 'm59PendingOnPage')} · ${posting.remaining}'),
      ],
      if (_pageNeedsReview) Text(tr(context, 'm59PostingInterrupted')),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          OutlinedButton(
            onPressed: _busy ? null : () => setState(() => _plan = null),
            child: Text(tr(context, 'm59Mapping')),
          ),
          if (_pageNeedsReview)
            FilledButton(
              onPressed: _busy
                  ? null
                  : () => _preview(plan.nextOffset - plan.rows.length),
              child: Text(tr(context, 'm59ReviewMapping')),
            )
          else if (!_pagePosted && writes > 0)
            FilledButton(
              key: const ValueKey('m59-post'),
              onPressed: _busy ? null : () => _post(plan),
              child: Text(tr(context, 'm59Commit')),
            ),
          if (!_pageNeedsReview && plan.nextOffset < plan.total)
            TextButton(
              onPressed: _busy ? null : () => _preview(plan.nextOffset),
              child: Text(tr(context, 'm59NextRows')),
            ),
          if (problems > 0)
            TextButton(
              onPressed: _busy ? null : () => _issues(plan),
              child: Text(tr(context, 'm59ReportIssues')),
            ),
        ],
      ),
      if (problems > 0)
        _choice('m59ShowProblems', _problems, (value) => _problems = value),
      for (final row in plan.rows.where(
        (row) => !_problems || row.disposition == CatalogDisposition.problem,
      ))
        Card(
          child: ExpansionTile(
            title: Text(
              '${tr(context, 'm59Row')} ${row.row} · ${row.name ?? '—'}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              tr(context, row.message ?? _status(row.disposition)),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              if (row.before.isNotEmpty)
                Text(
                  tr(context, 'm59Before'),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              for (final field in row.before.entries)
                Text('${field.key.label(lang)} · ${field.value}'),
              if (row.after.isNotEmpty)
                Text(
                  tr(context, 'm59After'),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              for (final field in row.after.entries)
                if (field.value.isNotEmpty)
                  Text('${field.key.label(lang)} · ${field.value}'),
            ],
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'm59CatalogTransfer')),
        actions: const [LanguageButton()],
      ),
      body: SafeArea(
        child: ListView(
          controller: _scroll,
          padding: const EdgeInsets.all(16),
          children: [
            DelayedOperationStatus(
              active: _busy,
              label: tr(context, _workLabel),
            ),
            if (_busy)
              TextButton(
                onPressed: _cancel
                    ? null
                    : () => setState(() => _cancel = true),
                child: Text(tr(context, 'm59CancelJob')),
              ),
            if (_error case final message?)
              Text(
                tr(context, message),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (_exportVerified) Text(tr(context, 'm59FileVerified')),
            if (_picked != null || _target != null) ...[
              Text(
                tr(
                  context,
                  _picked != null ? 'm59SelectedInput' : 'm51ExportSelected',
                ),
              ),
              FilledButton(
                onPressed: _busy
                    ? null
                    : _picked != null
                    ? _openSelection
                    : _writeSelection,
                child: Text(
                  tr(
                    context,
                    _picked != null ? 'm59OpenSelection' : 'm51ExportWrite',
                  ),
                ),
              ),
              TextButton(
                onPressed: _busy ? null : () => setState(_discardSelection),
                child: Text(tr(context, 'cancel')),
              ),
            ] else if (_plan case final plan?)
              ..._previewControls(plan)
            else
              ..._sourceControls(),
          ],
        ),
      ),
    ),
  );
}
