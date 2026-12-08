import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/presentation/bottom_action_bar.dart';
import '../../../core/presentation/form_exit_guard.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/management_gate.dart';
import '../domain/store_ui_preferences.dart';
import '../application/settings_service.dart';

class StoreUiPreferencesScreen extends StatefulWidget {
  const StoreUiPreferencesScreen({super.key, this.productForm = false});

  final bool productForm;

  @override
  State<StoreUiPreferencesScreen> createState() =>
      _StoreUiPreferencesScreenState();
}

class _StoreUiPreferencesScreenState extends State<StoreUiPreferencesScreen> {
  StoreUiPreferences? _saved;
  int? _revision;
  var _draft = const StoreUiPreferences();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final app = context.read<AppServices>();
      final profile = app.database.schemaVersion >= 59
          ? await app.settings.storeProfile()
          : null;
      final value =
          profile?.values.ui ?? await app.settings.storeUiPreferences();
      if (mounted) {
        setState(() {
          _saved = _draft = value;
          _revision = profile?.revision;
          _error = null;
        });
      }
    } on Object catch (error) {
      if (mounted) setState(() => _error = safeError(error));
    }
  }

  void _update({
    bool? favorites,
    bool? debts,
    bool? returns,
    bool? detailed,
    bool? requireCost,
    bool? requireStock,
  }) {
    setState(
      () => _draft = StoreUiPreferences(
        favorites: favorites ?? _draft.favorites,
        debts: debts ?? _draft.debts,
        returns: returns ?? _draft.returns,
        detailedProductForm: detailed ?? _draft.detailedProductForm,
        requirePurchaseCost: requireCost ?? _draft.requirePurchaseCost,
        requireInitialStock: requireStock ?? _draft.requireInitialStock,
      ),
    );
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final settings = context.read<AppServices>().settings;
      await settings.saveStoreUiPreferences(
        _draft,
        expectedRevision: _revision,
      );
      await _load();
      if (!mounted) return;
      FocusScope.of(context).unfocus();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr(context, 'settingsSaved'))));
      setState(() => _saved = _draft);
    } on Object catch (error) {
      if (mounted) setState(() => _error = safeError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = _saved != null;
    final dirty = ready && _saved!.flags != _draft.flags;
    return ManagementGate(
      child: FormExitGuard(
        busy: _busy,
        dirty: dirty,
        child: Scaffold(
          appBar: AppBar(
            title: Text(
              tr(
                context,
                widget.productForm ? 'm56FormPreference' : 'm56Shortcuts',
              ),
            ),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_error case final error?) Text(tr(context, error)),
                if (!ready)
                  if (_error == null)
                    const LinearProgressIndicator()
                  else
                    TextButton(
                      onPressed: _load,
                      child: Text(tr(context, 'tryAgain')),
                    )
                else if (widget.productForm) ...[
                  DropdownButtonFormField<bool>(
                    initialValue: _draft.detailedProductForm,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: tr(context, 'm56FormPreference'),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: false,
                        child: Text(tr(context, 'm56Compact')),
                      ),
                      DropdownMenuItem(
                        value: true,
                        child: Text(tr(context, 'm56Detailed')),
                      ),
                    ],
                    onChanged: _busy
                        ? null
                        : (value) => _update(detailed: value),
                  ),
                  SwitchListTile(
                    title: Text(tr(context, 'm56RequireCost')),
                    value: _draft.requirePurchaseCost,
                    onChanged: _busy
                        ? null
                        : (value) => _update(requireCost: value),
                  ),
                  SwitchListTile(
                    title: Text(tr(context, 'm56RequireStock')),
                    value: _draft.requireInitialStock,
                    onChanged: _busy
                        ? null
                        : (value) => _update(requireStock: value),
                  ),
                ] else ...[
                  SwitchListTile(
                    title: Text(tr(context, 'm54CashierFavorites')),
                    value: _draft.favorites,
                    onChanged: _busy
                        ? null
                        : (value) => _update(favorites: value),
                  ),
                  SwitchListTile(
                    title: Text(tr(context, 'debts')),
                    value: _draft.debts,
                    onChanged: _busy ? null : (value) => _update(debts: value),
                  ),
                  SwitchListTile(
                    title: Text(tr(context, 'm54SaleReturnStock')),
                    value: _draft.returns,
                    onChanged: _busy
                        ? null
                        : (value) => _update(returns: value),
                  ),
                ],
              ],
            ),
          ),
          bottomNavigationBar: BottomActionBar(
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: dirty && !_busy ? _save : null,
                child: Text(tr(context, 'saveSettings')),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
