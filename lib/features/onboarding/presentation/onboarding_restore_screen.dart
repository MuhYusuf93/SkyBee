import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/presentation/screen_privacy.dart';
import '../../../l10n/localization.dart';
import '../../backup/application/drive_rest.dart';
import '../../backup/application/setup_drive_restore.dart';

/// Imports an opaque archive into private staging. The backup service owns
/// decryption, the pre-setup claim and recovery of the original encrypted file.
class OnboardingRestoreScreen extends StatefulWidget {
  const OnboardingRestoreScreen({
    super.key,
    required this.onRestored,
    required this.fromDrive,
  });
  final VoidCallback onRestored;
  final bool fromDrive;

  @override
  State<OnboardingRestoreScreen> createState() =>
      _OnboardingRestoreScreenState();
}

class _OnboardingRestoreScreenState extends State<OnboardingRestoreScreen> {
  final recovery = TextEditingController();
  bool busy = false, failed = false;
  SetupDriveRestore? drive;
  final archives = <Map<String, dynamic>>[];
  String? nextPage, archiveId;

  String get title =>
      widget.fromDrive ? 'storeProfileRestoreDrive' : 'storeProfileRestoreFile';

  Future<void> listVersions({bool more = false}) async {
    final app = context.read<AppServices>();
    setState(() {
      busy = true;
      failed = false;
      if (!more) {
        archives.clear();
        nextPage = null;
        archiveId = null;
      }
    });
    try {
      if (!more) {
        drive?.close();
        drive = null;
        final opened = await SetupDriveRestore.open(
          app.database,
          isMounted: () => mounted,
        );
        if (!mounted) {
          opened.close();
          return;
        }
        drive = opened;
      }
      final DrivePage page = await drive!.versions(
        pageToken: more ? nextPage : null,
      );
      if (!mounted) return;
      setState(() {
        archives.addAll(page.files);
        nextPage = page.next;
      });
    } on Object {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> restore() async {
    final id = archiveId;
    if (busy ||
        recovery.text.trim().isEmpty ||
        (widget.fromDrive && id == null)) {
      return;
    }
    final app = context.read<AppServices>();
    final candidate = File(
      p.join(
        p.dirname(app.database.databasePath),
        'm5_import_${const IdGenerator().next().value}.kasirbackup',
      ),
    );
    final code = recovery.text.trim();
    recovery.clear();
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      if (id != null) {
        await drive!.download(id, candidate);
      } else {
        final chosen = await app.backups.platform.callNullable<String>(
          'pickImport',
          {'path': candidate.path},
        );
        if (chosen == null) return;
        if (chosen != candidate.path) throw StateError('backupImportPath');
      }
      if (!mounted) return;
      final inspection = await app.backups.inspectBeforeSetup(candidate, code);
      try {
        if (!mounted) return;
        final accepted = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(tr(context, 'm56WebBackupRestore')),
            content: Text(inspection.summary['name'] as String? ?? ''),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(tr(context, 'cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(tr(context, 'm56WebBackupRestore')),
              ),
            ],
          ),
        );
        if (accepted != true || !mounted) return;
        await app.backups.restoreBeforeSetup(inspection, confirmed: true);
        if (!mounted) return;
        final onRestored = widget.onRestored;
        Navigator.pop(context);
        onRestored();
      } finally {
        await inspection.dispose();
      }
    } on Object {
      if (mounted) setState(() => failed = true);
    } finally {
      try {
        if (await candidate.exists()) await candidate.delete();
      } finally {
        if (mounted) setState(() => busy = false);
      }
    }
  }

  @override
  void dispose() {
    drive?.close();
    recovery.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScreenPrivacy(
    sensitive: true,
    child: Scaffold(
      appBar: AppBar(title: Text(tr(context, title))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.fromDrive) ...[
            OutlinedButton(
              onPressed: busy ? null : listVersions,
              child: Text(tr(context, 'm5ChooseAccount')),
            ),
            if (drive != null && !busy && !failed && archives.isEmpty)
              Text(tr(context, 'm5DriveArchiveEmpty')),
            RadioGroup<String>(
              groupValue: archiveId,
              onChanged: busy
                  ? (_) {}
                  : (value) => setState(() => archiveId = value),
              child: Column(
                children: [
                  for (final archive in archives)
                    RadioListTile<String>(
                      enabled: !busy,
                      value: archive['id'] as String,
                      title: Text(archive['name'] as String? ?? ''),
                      subtitle: Text(archive['createdTime'] as String? ?? ''),
                    ),
                ],
              ),
            ),
            if (nextPage != null)
              OutlinedButton(
                onPressed: busy ? null : () => listVersions(more: true),
                child: Text(tr(context, 'storeProfileMoreArchives')),
              ),
          ],
          TextField(
            controller: recovery,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            maxLength: 1024,
            decoration: InputDecoration(labelText: tr(context, 'recoveryCode')),
          ),
          if (busy) const LinearProgressIndicator(),
          if (failed) Text(tr(context, 'archiveCannotBeValidated')),
          FilledButton(
            onPressed: busy || (widget.fromDrive && archiveId == null)
                ? null
                : restore,
            child: Text(tr(context, title)),
          ),
        ],
      ),
    ),
  );
}
