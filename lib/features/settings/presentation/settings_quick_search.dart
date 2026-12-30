import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../data/database/database_coordinator.dart';
import '../../../l10n/localization.dart';
import '../../management/domain/management_role.dart';
import '../../management/presentation/managed_text_field.dart';
import '../application/settings_search_history.dart';
import '../application/settings_search_index.dart';
import '../domain/settings_registry.dart';

/// One search session inside the Settings route. The normal scrollable is
/// retained offstage while results are visible, and field targets use a local
/// back-stack entry without duplicating the guarded identity form.
class SettingsQuickSearch extends StatefulWidget {
  const SettingsQuickSearch({
    super.key,
    required this.hierarchy,
    required this.available,
    required this.open,
    required this.inlineChanged,
    required this.enabled,
  });

  final Widget hierarchy;
  final bool Function(SettingEntry) available;
  final Future<bool> Function(SettingEntry) open;
  final ValueChanged<bool> inlineChanged;
  final bool enabled;

  @override
  State<SettingsQuickSearch> createState() => _SettingsQuickSearchState();
}

class _SettingsQuickSearchState extends State<SettingsQuickSearch> {
  final _index = SettingsSearchIndex();
  final _input = TextEditingController();
  final _focus = FocusNode();
  final _historyFocus = FocusNode(skipTraversal: true, canRequestFocus: false);
  final _resultsScroll = ScrollController();
  late final AppServices _app;
  late final StreamSubscription<int> _authorization;
  late final StreamSubscription<DatabaseReplacement> _replacement;
  SettingsSearchHistory? _storage;
  Future<void> _writes = Future.value();
  List<String> _history = const [];
  List<SettingEntry> _results = const [];
  LocalHistoryEntry? _inline;
  bool _disposing = false, _opening = false;
  int _epoch = 0, _openingAttempt = 0, _historyMutation = 0;
  int? _loadingHistoryEpoch;

  bool get _owner =>
      _app.management.isUnlocked &&
      _app.management.role == ManagementRole.owner;

  @override
  void initState() {
    super.initState();
    _app = context.read<AppServices>();
    _focus.addListener(_focusChanged);
    _historyFocus.addListener(_focusChanged);
    _authorization = _app.management.sessionChanges.listen((_) {
      if (!_owner) {
        _clearSession();
      } else if (_storage == null) {
        unawaited(_loadHistory());
      }
    });
    _replacement = _app.database.replacements.listen((_) {
      _clearSession();
      if (_owner) unawaited(_loadHistory());
    });
    unawaited(_loadHistory());
  }

  @override
  void didUpdateWidget(SettingsQuickSearch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_input.text.isNotEmpty) _results = _match(_input.text);
  }

  void _focusChanged() {
    if (!_disposing && mounted) setState(() {});
  }

  List<SettingEntry> _match(String text) => _owner && widget.enabled
      ? _index.search(text, widget.available)
      : const [];

  Future<void> _loadHistory() async {
    final epoch = _epoch, generation = _app.database.generation;
    if (_loadingHistoryEpoch == epoch) return;
    _loadingHistoryEpoch = epoch;
    final before = _historyMutation;
    try {
      final scope = await _app.settings.settingsSearchScope();
      final storage = SettingsSearchHistory(
        scope,
        platform: _app.backupPlatform,
      );
      final values = await storage.read();
      if (mounted &&
          _owner &&
          _epoch == epoch &&
          generation == _app.database.generation) {
        _storage = storage;
        if (_historyMutation == before) {
          setState(() => _history = values);
        } else {
          // A completed query may arrive before local preferences are read.
          _setHistory(
            _history.reversed.fold(values, SettingsSearchHistory.remember),
          );
        }
      }
    } on Object {
      // Unavailable preference storage leaves local search usable.
    } finally {
      if (_loadingHistoryEpoch == epoch) _loadingHistoryEpoch = null;
    }
  }

  void _clearSession() {
    if (!mounted || _disposing) return;
    _epoch++;
    _focus.unfocus();
    _input.clear();
    _inline?.remove();
    setState(() {
      _storage = null;
      _history = const [];
      _results = const [];
    });
  }

  @override
  void dispose() {
    _disposing = true;
    _authorization.cancel();
    _replacement.cancel();
    _focus.removeListener(_focusChanged);
    _inline?.remove();
    _input.dispose();
    _focus.dispose();
    _historyFocus.dispose();
    _resultsScroll.dispose();
    super.dispose();
  }

  void _update(String text) {
    final matches = _match(text);
    if (_resultsScroll.hasClients) _resultsScroll.jumpTo(0);
    setState(() => _results = matches);
  }

  void _setHistory(List<String> next) {
    _historyMutation++;
    setState(() => _history = next);
    final storage = _storage, epoch = _epoch;
    if (storage == null) return;
    _writes = _writes
        .then((_) async {
          if (_epoch != epoch || !_owner) return;
          await storage.write(next);
        })
        .catchError((Object _) {});
  }

  Future<void> _submit(String text) async {
    final epoch = _epoch;
    if (_match(text).isEmpty) return;
    try {
      await _app.management.authorizeCurrent();
    } catch (_) {
      return;
    }
    if (mounted && _epoch == epoch) {
      _setHistory(SettingsSearchHistory.remember(_history, text));
    }
  }

  Future<void> _select(SettingEntry entry) async {
    if (_opening || !_owner || !widget.enabled || !widget.available(entry)) {
      return;
    }
    final text = _input.text, epoch = _epoch;
    _focus.unfocus();
    _opening = true;
    final attempt = ++_openingAttempt;
    try {
      if (entry.target == SettingsTarget.identity) {
        _inline = LocalHistoryEntry(
          onRemove: () {
            _inline = null;
            _opening = false;
            if (mounted && !_disposing) {
              widget.inlineChanged(false);
              setState(() {});
            }
          },
        );
        ModalRoute.of(context)?.addLocalHistoryEntry(_inline!);
        widget.inlineChanged(true);
        setState(() {});
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted || _epoch != epoch) return;
      }
      final opened = await widget.open(entry);
      if (!mounted || _epoch != epoch) return;
      if (opened && settingsHistoryText(text) != null) {
        _setHistory(SettingsSearchHistory.remember(_history, text));
      } else if (!opened) {
        _inline?.remove();
      }
    } finally {
      if (attempt == _openingAttempt) _opening = false;
    }
  }

  Widget _suggestions() => Column(
    children: [
      for (final value in _history)
        ListTile(
          key: ValueKey('settings-recent-${_history.indexOf(value)}'),
          leading: const Icon(Icons.history),
          title: Text(value),
          onTap: () {
            _input.value = TextEditingValue(
              text: value,
              selection: TextSelection.collapsed(offset: value.length),
            );
            _update(value);
            _focus.requestFocus();
          },
        ),
      Align(
        alignment: AlignmentDirectional.centerEnd,
        child: TextButton(
          onPressed: () => _setHistory(const []),
          child: Text(tr(context, 'settingsClearHistory')),
        ),
      ),
    ],
  );

  Widget _resultsList() => ListView(
    key: const ValueKey('settings-search-results'),
    controller: _resultsScroll,
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    children: [
      if (_results.isEmpty)
        Padding(
          padding: const EdgeInsets.all(20),
          child: Semantics(
            liveRegion: true,
            child: Text(tr(context, 'settingsNoMatches')),
          ),
        ),
      for (final entry in _results)
        ListTile(
          key: ValueKey('settings-result-${entry.id}'),
          title: Text(tr(context, entry.label)),
          subtitle: entry.group == null
              ? null
              : Text(
                  [
                    tr(context, entry.group!.label),
                    for (final parent in settingParents(entry))
                      tr(context, parent.label),
                  ].join(' › '),
                ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _select(entry),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final query = normalizeSettingsQuery(_input.text);
    final resultsVisible = query.isNotEmpty && _inline == null;
    final showHistory =
        _owner &&
        widget.enabled &&
        _inline == null &&
        _input.text.isEmpty &&
        (_focus.hasFocus || _historyFocus.hasFocus) &&
        _history.isNotEmpty;
    return Column(
      children: [
        if (_inline != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => _inline?.remove(),
              icon: const Icon(Icons.arrow_back),
              label: Text(tr(context, 'settingsReturnResults')),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: ManagedTextField(
              key: const ValueKey('settings-search'),
              controller: _input,
              focusNode: _focus,
              enabled: widget.enabled,
              autocorrect: false,
              retainFocusOnSubmit: true,
              textInputAction: TextInputAction.search,
              inputFormatters: [
                LengthLimitingTextInputFormatter(settingsQueryLimit),
              ],
              decoration: InputDecoration(
                hintText: tr(context, 'settingsSearch'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _input.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: tr(context, 'clear'),
                        onPressed: () {
                          _input.clear();
                          _update('');
                          _focus.requestFocus();
                        },
                        icon: const Icon(Icons.clear),
                      ),
              ),
              onChanged: _update,
              onSubmitted: _submit,
            ),
          ),
        Expanded(
          child: IndexedStack(
            index: resultsVisible ? 1 : 0,
            sizing: StackFit.expand,
            children: [
              ExcludeFocus(
                excluding: resultsVisible,
                child: Column(
                  children: [
                    if (showHistory)
                      Flexible(
                        flex: 2,
                        fit: FlexFit.loose,
                        // The TextField's outside-tap handler fires on pointer
                        // down. History must stay in its tap group until release.
                        child: TextFieldTapRegion(
                          child: Focus(
                            focusNode: _historyFocus,
                            child: SingleChildScrollView(child: _suggestions()),
                          ),
                        ),
                      ),
                    Expanded(child: widget.hierarchy),
                  ],
                ),
              ),
              ExcludeFocus(excluding: !resultsVisible, child: _resultsList()),
            ],
          ),
        ),
      ],
    );
  }
}
