import 'settings_focus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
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
  const StoreUiPreferencesScreen({
    super.key,
    this.productForm = false,
    this.memberPolicy = false,
  });

  final bool productForm, memberPolicy;

  @override
  State<StoreUiPreferencesScreen> createState() =>
      _StoreUiPreferencesScreenState();
}

class _StoreUiPreferencesScreenState extends State<StoreUiPreferencesScreen> {
  StoreUiPreferences? _saved;
  int? _revision;
  var _draft = const StoreUiPreferences();
  bool _busy = false;
  bool _cashAudit = false;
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
      final cashAudit =
          !widget.productForm &&
          !widget.memberPolicy &&
          await app.settings.cashRecordingShortcutRequired();
      if (mounted) {
        setState(() {
          _saved = _draft = value;
          _revision = profile?.revision;
          _cashAudit = cashAudit;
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
      () => _draft = _draft.copyWith(
        favorites: favorites,
        debts: debts,
        returns: returns,
        detailedProductForm: detailed,
        requirePurchaseCost: requireCost,
        requireInitialStock: requireStock,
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
        checkoutOnly: !widget.productForm,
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
    final dirty =
        ready &&
        (_saved!.flags != _draft.flags ||
            _saved!.checkoutFlags != _draft.checkoutFlags);
    return ManagementGate(
      child: FormExitGuard(
        busy: _busy,
        dirty: dirty,
        child: Scaffold(
          appBar: AppBar(
            title: Text(
              tr(
                context,
                widget.memberPolicy
                    ? 'm571RequireMember'
                    : widget.productForm
                    ? 'm56FormPreference'
                    : 'm56Shortcuts',
              ),
            ),
          ),
          body: SafeArea(
            child: ListView(
              scrollCacheExtent: SettingsFocus.of(context) == null
                  ? null
                  : const ScrollCacheExtent.pixels(1400),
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
                else if (widget.memberPolicy)
                  SwitchListTile(
                    title: Text(tr(context, 'm571RequireMember')),
                    value: _draft.mandatoryMember,
                    onChanged: _busy
                        ? null
                        : (value) => setState(
                            () => _draft = _draft.copyWith(
                              mandatoryMember: value,
                            ),
                          ),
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
                    title: SettingsAnchor(
                      id: 'catalog.form.cost',
                      child: Text(tr(context, 'm56RequireCost')),
                    ),
                    value: _draft.requirePurchaseCost,
                    onChanged: _busy
                        ? null
                        : (value) => _update(requireCost: value),
                  ),
                  SwitchListTile(
                    title: SettingsAnchor(
                      id: 'catalog.form.stock',
                      child: Text(tr(context, 'm56RequireStock')),
                    ),
                    value: _draft.requireInitialStock,
                    onChanged: _busy
                        ? null
                        : (value) => _update(requireStock: value),
                  ),
                ] else ...[
                  SwitchListTile(
                    title: SettingsAnchor(
                      id: 'payments.shortcuts.favorites',
                      child: Text(tr(context, 'm54CashierFavorites')),
                    ),
                    value: _draft.favorites,
                    onChanged: _busy
                        ? null
                        : (value) => _update(favorites: value),
                  ),
                  SwitchListTile(
                    title: SettingsAnchor(
                      id: 'payments.shortcuts.debts',
                      child: Text(tr(context, 'm572ModeCreditShortcut')),
                    ),
                    subtitle: Text(tr(context, 'm572PrimaryShortcutHelp')),
                    value: _draft.debts,
                    onChanged: _busy ? null : (value) => _update(debts: value),
                  ),
                  SwitchListTile(
                    title: SettingsAnchor(
                      id: 'payments.shortcuts.returns',
                      child: Text(tr(context, 'm572ModeReturnsShortcut')),
                    ),
                    value: _draft.returns,
                    onChanged: _busy
                        ? null
                        : (value) => _update(returns: value),
                  ),
                  if (context.read<AppServices>().database.schemaVersion >=
                      62) ...[
                    SwitchListTile(
                      title: SettingsAnchor(
                        id: 'payments.shortcuts.qris',
                        child: Text(tr(context, 'm54PayQris')),
                      ),
                      value: _draft.qris,
                      onChanged: _busy
                          ? null
                          : (value) => setState(
                              () => _draft = _draft.copyWith(qris: value),
                            ),
                    ),
                    SwitchListTile(
                      title: SettingsAnchor(
                        id: 'payments.shortcuts.credit',
                        child: Text(tr(context, 'm571CreditOption')),
                      ),
                      value: _draft.credit,
                      onChanged: _busy
                          ? null
                          : (value) => setState(
                              () => _draft = _draft.copyWith(credit: value),
                            ),
                    ),
                    SwitchListTile(
                      title: SettingsAnchor(
                        id: 'payments.shortcuts.member',
                        child: Text(tr(context, 'm53UseMember')),
                      ),
                      subtitle: _draft.mandatoryMember
                          ? Text(tr(context, 'm571MemberLocked'))
                          : null,
                      value: _draft.member,
                      onChanged: _busy || _draft.mandatoryMember
                          ? null
                          : (value) => setState(
                              () => _draft = _draft.copyWith(member: value),
                            ),
                    ),
                    SwitchListTile(
                      title: SettingsAnchor(
                        id: 'payments.shortcuts.cash',
                        child: Text(tr(context, 'm571CashRecording')),
                      ),
                      subtitle: _cashAudit
                          ? Text(tr(context, 'm571CashLocked'))
                          : null,
                      value: _cashAudit || _draft.cashRecording,
                      onChanged: _busy || _cashAudit
                          ? null
                          : (value) => setState(
                              () => _draft = _draft.copyWith(
                                cashRecording: value,
                              ),
                            ),
                    ),
                  ],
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
