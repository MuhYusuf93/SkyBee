import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/presentation/form_exit_guard.dart';
import '../../../core/presentation/native_feature_notice.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/management_gate.dart';
import 'printer_settings_provider.dart';

/// The store asset is edited independently of a printer's output preferences.
class StoreLogoScreen extends StatelessWidget {
  const StoreLogoScreen({super.key});

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: kIsWeb
        ? const NativeFeatureNotice('settingsStoreLogo')
        : ChangeNotifierProvider(
            create: (context) =>
                PrinterSettingsProvider(context.read<AppServices>().printers)
                  ..loadLogo(),
            child: const _StoreLogoForm(),
          ),
  );
}

class _StoreLogoForm extends StatelessWidget {
  const _StoreLogoForm();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PrinterSettingsProvider>();
    final preview = state.pendingLogoPreview ?? state.currentLogo;
    return FormExitGuard(
      dirty: state.pendingLogo != null,
      dirtyCheck: () => state.pendingLogo != null,
      busy: state.busy,
      child: Scaffold(
        appBar: AppBar(title: Text(tr(context, 'settingsStoreLogo'))),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (state.busy) const LinearProgressIndicator(),
            if (state.message != null) Text(tr(context, state.message!)),
            if (preview != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Image.memory(preview, height: 144, fit: BoxFit.contain),
              ),
            OutlinedButton(
              onPressed: state.busy ? null : state.chooseLogo,
              child: Text(tr(context, 'm5ChooseLogo')),
            ),
            if (state.pendingLogo != null)
              FilledButton(
                onPressed: state.busy ? null : state.applyLogo,
                child: Text(tr(context, 'm5ApplyLogo')),
              ),
            if (state.currentLogo != null && state.pendingLogo == null)
              TextButton(
                onPressed: state.busy ? null : state.removeLogo,
                child: Text(tr(context, 'm5RemoveLogo')),
              ),
          ],
        ),
      ),
    );
  }
}
