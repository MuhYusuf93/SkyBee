import 'dart:async';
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
import '../../backup/domain/backup_mode.dart';
import '../../backup/presentation/backup_recovery_scan.dart';

/// Both sources stage the archive and use its header to choose the input UI.
/// The service authenticates the header before exposing a preview.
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
  final archives = <Map<String, dynamic>>[];
  SetupDriveRestore? drive;
  String? nextPage, archiveId, error;
  File? archive;
  BackupEnvelope? envelope;
  Future<void>? _operation;

  bool get busy => _operation != null;
  bool get needsCode => envelope?.requiresCodeA ?? false;
  String get title =>
      widget.fromDrive ? 'storeProfileRestoreDrive' : 'storeProfileRestoreFile';

  Future<void> _run(Future<void> Function() action) async {
    if (busy) return;
    final task = Future<void>.microtask(action);
    setState(() {
      error = null;
      _operation = task;
    });
    try {
      await task;
    } on Object catch (failure) {
      if (mounted) {
        error = switch (failure) {
          FormatException(message: 'm57SimpleKeyUnavailable') =>
            'm57SimpleKeyUnavailable',
          FormatException(message: 'backupCodeInvalid') =>
            'm572BackupCodeInvalid',
          FormatException(message: 'backupEmployeeHistoryInvalid') =>
            'backupEmployeeHistoryInvalid',
          FormatException(message: 'storeSchemaLineageMismatch') =>
            'storeSchemaLineageMismatch',
          FormatException(message: 'backupAttendanceHistoryInvalid') =>
            'backupAttendanceHistoryInvalid',
          _ => 'archiveCannotBeValidated',
        };
      }
    } finally {
      if (mounted) setState(() => _operation = null);
    }
  }

  Future<void> _clearArchive() async {
    final previous = archive;
    archive = null;
    envelope = null;
    if (mounted) recovery.clear();
    await _deleteTemporary(previous);
  }

  Future<void> _deleteTemporary(File? file) async {
    if (file != null && await file.exists()) await file.delete();
  }

  Future<void> _listVersions({bool more = false}) {
    final app = context.read<AppServices>();
    return _run(() async {
      if (!more) {
        await _clearArchive();
        archives.clear();
        nextPage = null;
        archiveId = null;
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
      archives.addAll(page.files);
      nextPage = page.next;
    });
  }

  Future<void> _choose() {
    final app = context.read<AppServices>();
    final id = archiveId;
    return _run(() async {
      if (widget.fromDrive && id == null) return;
      final candidate = File(
        p.join(
          p.dirname(app.database.databasePath),
          'm5_import_${const IdGenerator().next().value}.kasirbackup',
        ),
      );
      try {
        if (id != null) {
          await drive!.download(id, candidate);
        } else {
          final chosen = await app.backups.platform.callNullable<String>(
            'pickImport',
            {'path': candidate.path},
          );
          if (chosen == null) return;
          // SAF returns the canonical Android path, which may use /data/data
          // where the database plugin supplied /data/user/0 (or vice versa).
          if (!await FileSystemEntity.identical(chosen, candidate.path)) {
            throw StateError('backupImportPath');
          }
        }
        await _clearArchive();
        if (!mounted) return;
        final marker = await app.backups.identifyBeforeSetup(candidate);
        if (!mounted) return;
        archive = candidate;
        envelope = marker;
      } finally {
        if (!identical(archive, candidate)) await _deleteTemporary(candidate);
      }
    });
  }

  Future<void> _scanRecovery() async {
    final selected = archive;
    final database = context.read<AppServices>().database;
    final generation = database.generation;
    final scanned = await scanBackupRecovery(context, beforeSetup: true);
    if (!mounted ||
        scanned == null ||
        !identical(selected, archive) ||
        database.generation != generation) {
      return;
    }
    await _restore(scanned);
  }

  Future<void> _restore([String? scanned]) {
    final app = context.read<AppServices>();
    final candidate = archive;
    if (candidate == null) return Future.value();
    return _run(() async {
      final code = needsCode ? scanned ?? recovery.text : '';
      recovery.clear();
      final inspection = await app.backups.inspectBeforeSetup(candidate, code);
      try {
        if (!mounted) return;
        final accepted = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            title: Text(tr(dialog, title)),
            content: Text(
              [
                '${tr(dialog, 'storeName')}: ${inspection.summary['name']}',
                '${tr(dialog, 'products')}: ${inspection.summary['products']}',
                '${tr(dialog, 'm3SaleHistory')}: ${inspection.summary['sale_transactions']}',
                tr(
                  dialog,
                  inspection.manifest.includesProductPhotos
                      ? 'productPhotoArchiveIncluded'
                      : 'productPhotoArchiveExcluded',
                ),
              ].join('\n'),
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
        );
        if (accepted != true || !mounted) return;
        await app.backups.restoreBeforeSetup(inspection, confirmed: true);
      } finally {
        await inspection.dispose();
      }
      if (!mounted) return;
      final onRestored = widget.onRestored;
      Navigator.pop(context);
      onRestored();
    });
  }

  @override
  void dispose() {
    drive?.close();
    recovery.dispose();
    final pending = _operation;
    unawaited(() async {
      try {
        await pending;
      } on Object {
        // The operation owns error presentation while the route is active.
      }
      try {
        await _deleteTemporary(archive);
      } on FileSystemException {
        // A failed cleanup must not surface after the route is closed.
      }
    }());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScreenPrivacy(
    sensitive: needsCode,
    child: PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: Text(tr(context, title))),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.fromDrive) ...[
              OutlinedButton(
                onPressed: busy ? null : _listVersions,
                child: Text(tr(context, 'm5ChooseAccount')),
              ),
              if (drive != null && !busy && error == null && archives.isEmpty)
                Text(tr(context, 'm5DriveArchiveEmpty')),
              RadioGroup<String>(
                groupValue: archiveId,
                onChanged: (value) {
                  if (busy || value == archiveId) return;
                  unawaited(
                    _run(() async {
                      archiveId = value;
                      await _clearArchive();
                    }),
                  );
                },
                child: Column(
                  children: [
                    for (final version in archives)
                      RadioListTile<String>(
                        enabled: !busy,
                        value: version['id'] as String,
                        title: Text(version['name'] as String? ?? ''),
                        subtitle: Text(version['createdTime'] as String? ?? ''),
                      ),
                  ],
                ),
              ),
              if (nextPage != null)
                OutlinedButton(
                  onPressed: busy ? null : () => _listVersions(more: true),
                  child: Text(tr(context, 'storeProfileMoreArchives')),
                ),
            ],
            OutlinedButton(
              onPressed: busy || (widget.fromDrive && archiveId == null)
                  ? null
                  : _choose,
              child: Text(
                tr(
                  context,
                  widget.fromDrive
                      ? 'm572LoadSelectedArchive'
                      : 'm5ChooseArchive',
                ),
              ),
            ),
            if (envelope != null)
              Text(
                tr(context, needsCode ? 'm57BackupSafe' : 'm57BackupSimple'),
              ),
            if (needsCode) ...[
              OutlinedButton.icon(
                onPressed: busy ? null : _scanRecovery,
                icon: const Icon(Icons.qr_code_scanner),
                label: Text(tr(context, 'm57ScanQr')),
              ),
              TextField(
                controller: recovery,
                enabled: !busy,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                maxLength: 1024,
                decoration: InputDecoration(
                  labelText: tr(context, 'm572SafeBackupCode'),
                ),
              ),
            ] else if (envelope case final format?)
              Text(tr(context, format.restoreHint)),
            if (busy) const LinearProgressIndicator(),
            if (error case final message?)
              Semantics(liveRegion: true, child: Text(tr(context, message))),
            if (envelope != null)
              ListenableBuilder(
                listenable: recovery,
                builder: (context, _) => FilledButton(
                  onPressed: busy || (needsCode && recovery.text.trim().isEmpty)
                      ? null
                      : _restore,
                  child: Text(tr(context, 'm572PreviewRestore')),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
