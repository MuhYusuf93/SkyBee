import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/presentation/bottom_action_bar.dart';
import '../../../core/presentation/form_exit_guard.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/managed_text_field.dart';
import '../../settings/presentation/settings_focus.dart';
import '../../settings/presentation/language_button.dart';
import '../application/receipt_content_service.dart';
import '../domain/receipt_content.dart';
import 'receipt_preview.dart';

class ReceiptContentScreen extends StatefulWidget {
  const ReceiptContentScreen({super.key});

  @override
  State<ReceiptContentScreen> createState() => _ReceiptContentScreenState();
}

class _ReceiptContentScreenState extends State<ReceiptContentScreen> {
  ReceiptContentConfiguration? _configuration;
  ReceiptContentPreferences _choice = ReceiptContentPreferences.defaults;
  int? _savedMask;
  String? _error;
  bool _busy = true;
  final _footer = TextEditingController();
  String? _savedFooter;
  bool get _dirty =>
      _savedMask != null &&
      (_choice.mask != _savedMask || _footer.text != (_savedFooter ?? ''));

  @override
  void dispose() {
    _footer.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final config = await context.read<AppServices>().receiptContent.load();
      if (!mounted) return;
      setState(() {
        _configuration = config;
        _choice = config.preferences;
        _savedMask = _choice.mask;
        _savedFooter = config.footer;
        _footer.text = config.footer ?? '';
      });
    } catch (error) {
      if (mounted) setState(() => _error = safeError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final configuration = _configuration;
    final mask = _savedMask;
    if (_busy || !_dirty || configuration == null || mask == null) return;
    final choice = _choice;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AppServices>().receiptContent.save(
        choice,
        expectedMask: mask,
        expectedGeneration: configuration.generation,
        footerChange: _footer.text == (_savedFooter ?? '')
            ? null
            : (expected: _savedFooter, value: _footer.text),
      );
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr(context, 'settingsSaved'))));
    } catch (error) {
      if (mounted) setState(() => _error = safeError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _choices(ReceiptContentConfiguration configuration) {
    final postalPrerequisite =
        SettingsFocus.of(context) == 'receipts.visibility.postalCode' &&
        !_choice.includes(ReceiptContentOption.address);
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      children: [
        SettingsAnchor(
          id: 'receipts.footer',
          child: ManagedTextField(
            controller: _footer,
            enabled: !_busy,
            decoration: InputDecoration(
              labelText: tr(context, 'receiptFooterOptional'),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        for (final option in ReceiptContentOption.values)
          if (option != ReceiptContentOption.postalCode ||
              _choice.includes(ReceiptContentOption.address))
            SettingsAnchor(
              id: option == ReceiptContentOption.address && postalPrerequisite
                  ? 'receipts.visibility.postalCode'
                  : 'receipts.visibility.${option.name}',
              child: SwitchListTile(
                subtitle:
                    option == ReceiptContentOption.address && postalPrerequisite
                    ? Text(tr(context, 'settingsReceiptPostalNeedsAddress'))
                    : null,
                key: ValueKey('receipt-content-${option.name}'),
                title: Text(
                  tr(context, switch (option) {
                    ReceiptContentOption.address => 'm572ReceiptShowAddress',
                    ReceiptContentOption.postalCode => 'm572ReceiptShowPostal',
                    ReceiptContentOption.contact => 'm572ReceiptShowContact',
                    ReceiptContentOption.footer => 'm572ReceiptShowFooter',
                  }),
                ),
                value: _choice.includes(option),
                onChanged: _busy
                    ? null
                    : (visible) => setState(
                        () => _choice = _choice.withVisibility(option, visible),
                      ),
              ),
            ),
        if (configuration.keepsLegacyPostalText(_choice))
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Text(tr(context, 'm572ReceiptLegacyAddress')),
          ),
      ],
    );
  }

  Widget _preview(ReceiptContentConfiguration configuration) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        child: Text(
          tr(context, 'm572ReceiptLivePreview'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      Expanded(
        child: ReceiptPreview(
          layout: configuration.preview(
            _choice,
            language: Localizations.localeOf(context).languageCode,
            exampleNumber: tr(context, 'm572ReceiptExampleNumber'),
            exampleItem: tr(context, 'm572ReceiptExampleItem'),
            draftFooter: _footer.text,
          ),
          logo: configuration.logo,
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final configuration = _configuration;
    return ManagementGate(
      child: FormExitGuard(
        dirty: _dirty,
        dirtyCheck: () => _dirty,
        busy: _busy,
        child: Scaffold(
          appBar: AppBar(
            title: Text(tr(context, 'm572ReceiptContent')),
            actions: const [LanguageButton()],
          ),
          body: SafeArea(
            child: configuration == null
                ? Center(
                    child: _busy
                        ? const CircularProgressIndicator()
                        : Text(tr(context, _error!)),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 700;
                      return Flex(
                        direction: wide ? Axis.horizontal : Axis.vertical,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: _choices(configuration)),
                          if (wide)
                            const VerticalDivider(width: 1)
                          else
                            const Divider(height: 1),
                          Expanded(child: _preview(configuration)),
                        ],
                      );
                    },
                  ),
          ),
          bottomNavigationBar: configuration == null
              ? null
              : BottomActionBar(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_error != null)
                        BottomActionMessage(tr(context, _error!)),
                      FilledButton(
                        key: const ValueKey('receipt-content-save'),
                        onPressed: _busy || !_dirty ? null : _save,
                        child: Text(tr(context, 'save')),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
