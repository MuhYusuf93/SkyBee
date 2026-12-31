import '../features/settings/presentation/settings_focus.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/platform/browser_tools.dart';
import '../core/presentation/screen_privacy.dart';
import '../features/backup/domain/backup_export_name.dart';
import '../features/management/presentation/fresh_authentication.dart';
import '../features/management/presentation/management_gate.dart';
import '../l10n/localization.dart';
import 'workspace_backup.dart';

class WorkspaceBackupScreen extends StatefulWidget {
  const WorkspaceBackupScreen({super.key, this.beforeSetup = false});
  final bool beforeSetup;

  @override
  State<WorkspaceBackupScreen> createState() => _WorkspaceBackupScreenState();
}

class _WorkspaceBackupScreenState extends State<WorkspaceBackupScreen> {
  final _exportPhrase = TextEditingController();
  final _restorePhrase = TextEditingController();
  Uint8List? _archive;
  bool _busy = false;
  String? _message;

  Future<void> _run(String failure, Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await action();
    } on Object catch (error) {
      _message = switch (error) {
        FormatException(message: final String code)
            when code == 'backupEmployeeHistoryInvalid' ||
                code == 'backupAttendanceHistoryInvalid' ||
                code == 'storeSchemaLineageMismatch' =>
          code,
        _ => failure,
      };
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _choose() => _run('m56WebBackupFailed', () async {
    final chosen = await pickBrowserFile(
      WorkspaceBackup.suffix,
      WorkspaceBackup.maxBytes,
    );
    if (!mounted || chosen == null) return;
    _archive = null;
    _restorePhrase.clear();
    WorkspaceBackup.identify(chosen);
    _archive = chosen;
  });

  Future<bool> _confirm(String storeName) async {
    if (!mounted) return false;
    return await showDialog<bool>(
              context: context,
              builder: (dialog) => AlertDialog(
                title: Text(tr(dialog, 'm56WebBackupRestore')),
                content: Text(
                  '${tr(dialog, 'm56WebBackupReplace')}\n$storeName',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialog, false),
                    child: Text(tr(dialog, 'cancel')),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(dialog, true),
                    child: Text(tr(dialog, 'm5Confirm')),
                  ),
                ],
              ),
            ) ==
            true &&
        mounted;
  }

  Future<void> _restore() {
    final service = context.read<WorkspaceBackup>();
    return _run('m56WebBackupFailed', () async {
      final chosen = _archive;
      if (chosen == null) return;
      final phrase = _restorePhrase.text;
      if (!_validPhrase(phrase)) return;
      _restorePhrase.clear();
      if (widget.beforeSetup) {
        await service.restoreBeforeSetup(chosen, phrase, confirm: _confirm);
      } else {
        final proof = await freshAuthentication(
          context,
          'restore',
          pinOnly: true,
        );
        if (!mounted || !proof) return;
        await service.restore(chosen, phrase, confirm: _confirm);
      }
    });
  }

  Future<void> _export() {
    final service = context.read<WorkspaceBackup>();
    return _run('m56WebBackupFailed', () async {
      final phrase = _exportPhrase.text;
      if (!_validPhrase(phrase)) return;
      _exportPhrase.clear();
      final archive = await service.create(phrase);
      if (!mounted) return;
      downloadBrowserFile(
        BackupExportName.defaultName(
          createdAt: archive.createdAt,
          timeZone: archive.timeZone,
          suffix: WorkspaceBackup.suffix,
        ),
        'application/octet-stream',
        archive.bytes,
      );
      _message = 'm56WebDownloadStarted';
    });
  }

  bool _validPhrase(String phrase) {
    if (phrase.length >= 12 && phrase.length <= 256) return true;
    _message = 'm56WebPassphrase';
    return false;
  }

  Widget _phraseField(TextEditingController controller) => TextField(
    controller: controller,
    enabled: !_busy,
    obscureText: true,
    autocorrect: false,
    enableSuggestions: false,
    maxLength: 256,
    decoration: InputDecoration(labelText: tr(context, 'm56WebPassphrase')),
  );

  @override
  void dispose() {
    _exportPhrase.dispose();
    _restorePhrase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screen = ScreenPrivacy(
      child: PopScope(
        canPop: !_busy,
        child: Scaffold(
          appBar: AppBar(title: Text(tr(context, 'm56WebBackupTitle'))),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(tr(context, 'm56WebBackupHelp')),
              const SizedBox(height: 16),
              if (!widget.beforeSetup) ...[
                _phraseField(_exportPhrase),
                FilledButton(
                  onPressed: _busy ? null : _export,
                  child: Text(tr(context, 'm5CreateBackup')),
                ),
                const Divider(),
              ],
              OutlinedButton(
                onPressed: _busy ? null : _choose,
                child: SettingsAnchor(
                  id: 'backup.web.restore',
                  child: Text(tr(context, 'm5ChooseArchive')),
                ),
              ),
              if (_archive != null) ...[
                _phraseField(_restorePhrase),
                FilledButton(
                  onPressed: _busy ? null : _restore,
                  child: Text(tr(context, 'm572PreviewRestore')),
                ),
              ],
              if (_busy) const LinearProgressIndicator(),
              if (_message case final message?)
                Semantics(liveRegion: true, child: Text(tr(context, message))),
            ],
          ),
        ),
      ),
    );
    return widget.beforeSetup ? screen : ManagementGate(child: screen);
  }
}
