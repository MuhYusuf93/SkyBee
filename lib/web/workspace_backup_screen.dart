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
  final _phrase = TextEditingController();
  bool _busy = false;
  String? _message;

  Future<void> _run({required bool restore}) async {
    if (_busy) return;
    final service = context.read<WorkspaceBackup>();
    final phrase = _phrase.text;
    if (phrase.length < 12 || phrase.length > 256) {
      setState(() => _message = 'm56WebPassphrase');
      return;
    }
    _phrase.clear();
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      Uint8List? chosen;
      if (restore) {
        chosen = await pickBrowserFile(
          WorkspaceBackup.suffix,
          WorkspaceBackup.maxBytes,
        );
        if (!mounted || chosen == null) return;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            content: Text(tr(dialog, 'm56WebBackupReplace')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: Text(tr(dialog, 'cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(tr(dialog, 'm56WebBackupRestore')),
              ),
            ],
          ),
        );
        if (!mounted || confirmed != true) return;
        if (widget.beforeSetup) {
          await service.restoreBeforeSetup(chosen, phrase);
        } else {
          final proof = await freshAuthentication(
            context,
            'restore',
            pinOnly: true,
          );
          if (!mounted || !proof) return;
          await service.restore(chosen, phrase);
        }
      } else {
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
      }
    } on Object {
      _message = 'm56WebBackupFailed';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _phrase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screen = ScreenPrivacy(
      child: Scaffold(
        appBar: AppBar(title: Text(tr(context, 'm56WebBackupTitle'))),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(tr(context, 'm56WebBackupHelp')),
            const SizedBox(height: 16),
            TextField(
              controller: _phrase,
              enabled: !_busy,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              maxLength: 256,
              decoration: InputDecoration(
                labelText: tr(context, 'm56WebPassphrase'),
              ),
            ),
            if (_busy) const LinearProgressIndicator(),
            if (_message case final message?)
              Semantics(liveRegion: true, child: Text(tr(context, message))),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (!widget.beforeSetup)
                  FilledButton(
                    onPressed: _busy ? null : () => _run(restore: false),
                    child: Text(tr(context, 'm5CreateBackup')),
                  ),
                OutlinedButton(
                  onPressed: _busy ? null : () => _run(restore: true),
                  child: Text(tr(context, 'm56WebBackupRestore')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    return widget.beforeSetup ? screen : ManagementGate(child: screen);
  }
}
