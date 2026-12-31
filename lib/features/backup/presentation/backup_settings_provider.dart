import '../domain/backup_mode.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../application/backup_scheduler.dart';
import '../application/backup_service.dart';
import '../application/drive_authorization.dart';
import '../application/drive_rest.dart';
import '../domain/backup_export_name.dart';
import '../../printer/application/recovery_print_service.dart';
import '../../settings/application/operational_feedback.dart';
import '../application/retention_metadata_store.dart';
import '../domain/backup_retention.dart';

/// Only route state and pending external selections live here. Account consent,
/// archive validation, SQL, encryption and uploads remain service-owned.
final class BackupSettingsProvider extends ChangeNotifier {
  BackupSettingsProvider(this.app) : scheduler = app.backupScheduler;
  final AppServices app;
  final BackupScheduler scheduler;
  static const bundledTransferAvailable = bool.fromEnvironment(
    'KASIR_SKYBEE_TRANSFER',
  );
  bool busy = false,
      restoring = false,
      loaded = false,
      remoteLoaded = false,
      recoveryConfigured = false,
      _disposed = false;
  bool _initialModeObserved = false;
  (int, int)? _loadedScope;

  (int, int) get scope => (app.management.generation, app.database.generation);

  /// Drive controls are only resolved against the current owner's loaded
  /// policy. A previous session's cached Drive account is never used.
  bool get hasCurrentDriveSettings => loaded && _loadedScope == scope;
  bool get hasCurrentStoreSettings => loaded && _loadedScope?.$2 == scope.$2;
  String? message, generatedCode, lastManualKey;
  bool generatedUnsaved = false, recoveryPrinted = false;
  DrivePolicy? policy, pendingAccount;
  int? _pendingAccountDatabase;
  BackupMode mode = BackupMode.safe;
  bool needsSimpleAcknowledgment = false;
  BackupMode? get activeCreationMode =>
      loaded && !needsSimpleAcknowledgment ? mode : null;
  BackupEnvelope? selectedEnvelope;
  bool get canCreate =>
      !needsSimpleAcknowledgment &&
      (mode == BackupMode.simple || recoveryConfigured);
  File? selected;
  bool selectedTemporary = false;
  BackupInspection? inspection;
  RetentionCandidate? selectedCandidate;
  List<Map<String, Object?>> local = [], runs = [];
  Map<String, Object?> overview = {};
  Future<void> configureSchedule(int minute, int hours) => task(() async {
    await scheduler.configure(
      app.management,
      dailyMinute: minute,
      snoozeHours: hours,
    );
    overview = await app.backups.overview();
    message = 'm5SettingsSaved';
  });
  Map<String, RetentionProtection> localProtection = {}, remoteProtection = {};

  /// Scheduler failures may precede creation of a backup_runs row. Keep this
  /// persisted device history visible across routes without attributing it to
  /// the currently selected account or exposing an internal error code.
  String? get automaticFailureMessage => switch (overview['error_code']) {
    final String code when code.isNotEmpty => _driveFailureMessage(code),
    _ => null,
  };
  static String _driveFailureMessage(String code) => switch (code) {
    'driveNeedsAuthorization' => 'm5DriveNeedsAuth',
    'driveConsentChanged' => 'm5DriveConsentChanged',
    'driveAccountMismatch' => 'm5DriveAccountMismatch',
    'driveQuotaExceeded' => 'm5DriveQuota',
    'driveApiNotEnabled' => 'm5DriveApiNotEnabled',
    'driveForbiddenOrNotConfigured' => 'm5DriveForbidden',
    'driveOffline' || 'driveNetworkTimeout' => 'm5DriveOffline',
    'backupRecoveryRequired' => 'm5RecoveryRequired',
    'm572PortableSimpleNotice' => 'm572PortableSimpleNotice',
    'driveSnapshotInvalid' => 'm53BackupResumeInvalid',
    _ => 'm5DriveFailed',
  };
  List<Map<String, dynamic>> remote = [];
  String? nextRemote;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> task(
    Future<void> Function() action, {
    bool preserveMessage = false,
  }) async {
    if (busy) return;
    busy = true;
    if (!preserveMessage) message = null;
    _notify();
    try {
      await action();
    } catch (error) {
      message = error is DriveFailure
          ? _driveFailureMessage(error.code)
          : error is DriveSelectionFailure
          ? error.message
          : error is AppError &&
                const {
                  'm572PortableSimpleNotice',
                  'productPhotoBackupSpace',
                  'productPhotoBackupFailed',
                }.contains(error.message)
          ? error.message
          : error is FormatException
          ? switch (error.message) {
              'm54RecoveryWordCount' => 'm54RecoveryWordCount',
              'm54RecoveryWordInvalid' => 'm54RecoveryWordInvalid',
              'm54RecoveryChecksumInvalid' => 'm54RecoveryChecksumInvalid',
              'm54RecoveryQrInvalid' => 'm54RecoveryQrInvalid',
              'm57SimpleKeyUnavailable' => 'm57SimpleKeyUnavailable',
              'm57SimpleArchiveRejected' => 'm57SimpleArchiveRejected',
              'm54RecoveryQrStoreMismatch' => 'm54RecoveryQrStoreMismatch',
              'backupEmployeeHistoryInvalid' => 'backupEmployeeHistoryInvalid',
              'storeSchemaLineageMismatch' => 'storeSchemaLineageMismatch',
              'backupAttendanceHistoryInvalid' =>
                'backupAttendanceHistoryInvalid',
              _ => 'm5ArchiveRejected',
            }
          : 'm5OperationFailed';
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> load() {
    final requestedScope = scope;
    // Keep the previous operation outcome visible after reauthorization for
    // this store, including a Drive picker canceled while the route locked.
    return task(() async {
      loaded = false;
      final drivePolicy = await app.drive.settings();
      final preference = await app.backups.modePreference();
      mode = preference.mode;
      needsSimpleAcknowledgment = preference.needsAcknowledgment;
      recoveryConfigured = await app.backups.hasRecoveryCode();
      await app.backups.recoverLocalCatalog();
      local = await app.backups.localHistory();
      await _localProtection();
      runs = await app.drive.history();
      overview = await app.backups.overview();
      if (_disposed || requestedScope != scope) return;
      app.management.requireAccess();
      policy = drivePolicy;
      _loadedScope = requestedScope;
      loaded = true;
      if (!_initialModeObserved) {
        _initialModeObserved = true;
        if (activeCreationMode == BackupMode.simple && !_disposed) {
          app.feedback.emit(OperationFeedback.backupSimple);
        }
      }
    }, preserveMessage: loaded && _loadedScope?.$2 == requestedScope.$2);
  }

  Future<void> selectMode(BackupMode value, {bool acknowledged = false}) =>
      task(() async {
        final enteringSimple =
            value == BackupMode.simple && activeCreationMode != value;
        await app.backups.selectMode(value, acknowledged: acknowledged);
        hideCode(notify: false);
        mode = value;
        needsSimpleAcknowledgment = false;
        message = 'm5SettingsSaved';
        if (enteringSimple && !_disposed) {
          app.feedback.emit(OperationFeedback.backupSimple);
        }
      });
  Future<void> generate() => task(() async {
    app.management.requireFresh('recovery');
    generatedCode = BackupService.newRecoveryCode();
    generatedUnsaved = true;
  });
  Future<void> confirm(String confirmation) => task(() async {
    await app.backups.confirmRecovery(generatedCode!, confirmation);
    generatedCode = null;
    generatedUnsaved = false;
    recoveryConfigured = true;
    message = 'm5CodeSaved';
  });
  Future<void> reveal() => task(() async {
    generatedCode = await app.backups.recoveryCode();
    generatedUnsaved = false;
  });
  Future<RecoveryPrintTarget?> recoveryTarget() async {
    RecoveryPrintTarget? target;
    await task(() async {
      try {
        target = await app.recoveryPrinting.target();
      } on AppError catch (error) {
        message = error.message;
      }
    });
    return target;
  }

  Future<void> printRecovery(RecoveryPrintTarget target, String language) =>
      task(() async {
        final outcome = await app.recoveryPrinting.print(
          target,
          confirmed: true,
          language: language,
        );
        recoveryPrinted = outcome == RecoveryPrintOutcome.submitted;
        message = switch (outcome) {
          RecoveryPrintOutcome.submitted => 'm51RecoveryPrintSubmitted',
          RecoveryPrintOutcome.notSent => 'm51RecoveryPrintNotSent',
          RecoveryPrintOutcome.unknown => 'm51RecoveryPrintUnknown',
        };
      });
  Future<void> confirmPrintedCopy() => task(() async {
    if (!recoveryPrinted) return;
    await app.recoveryPrinting.acknowledgeStoredCopy();
    recoveryPrinted = false;
    message = 'm51RecoveryCopyStored';
  });
  Future<void> copyCode() => task(() async {
    app.management.requireAccess();
    final shown = generatedCode;
    if (shown == null) {
      message = 'm5CodeCopyFailed';
      return;
    }
    try {
      await app.backups.copyRecoveryCode(shown);
      message = 'm5CodeCopied';
    } on PlatformException {
      message = 'm5CodeCopyFailed';
    } on FormatException {
      message = 'm5CodeCopyFailed';
    }
  });
  void hideCode({bool notify = true}) {
    generatedCode = null;
    generatedUnsaved = false;
    app.management.clearFresh('recovery');
    if (notify) _notify();
  }

  bool includeProductPhotos = false;
  void setIncludeProductPhotos(bool value) {
    includeProductPhotos = value;
    _notify();
  }

  Future<void> createLocal() => task(() async {
    await app.backups.create(includePhotos: includeProductPhotos);
    local = await app.backups.localHistory();
    await _localProtection();
    message = 'm5LocalBackupReady';
    overview = await app.backups.overview();
  });
  Future<void> export(String id, {String? displayName}) => task(() async {
    final name = displayName == null
        ? null
        : BackupExportName.normalize(displayName);
    final selection = await app.backups.selectLocal(id);
    try {
      final metadata = name == null ? selection.manifest!.values : null;
      final result = await app.management.systemInteraction(
        () => app.backups.platform.callNullable<bool>('pickExport', {
          'path': selection.file.path,
          'displayName':
              name ??
              BackupExportName.defaultName(
                createdAt: metadata!['createdAt'] as int,
                timeZone: metadata['timeZone'] as String?,
              ),
        }),
      );
      message = result == true ? 'm5ExportVerified' : 'm5Cancelled';
    } finally {
      await selection.candidate.release();
    }
  });
  Future<void> chooseFile() => task(() async {
    app.management.requireAccess();
    final location = p.join(
      p.dirname(app.database.databasePath),
      'm5_import_${const Uuid().v4()}.kasirbackup',
    );
    final result = await app.management.systemInteraction(
      () => app.backups.platform.callNullable<String>('pickImport', {
        'path': location,
      }),
      discard: (result) async {
        if (result == location && await File(location).exists()) {
          await File(location).delete();
        }
      },
    );
    if (result == null) {
      message = 'm5Cancelled';
      return;
    }
    if (_disposed) {
      await File(result).delete();
      return;
    }
    await _clearSelection();
    selected = File(result);
    selectedTemporary = true;
    selectedEnvelope = await BackupEnvelope.peek(selected!);
    message = 'm5ArchiveSelected';
  });
  Future<void> selectBundledTransfer() => task(() async {
    if (!bundledTransferAvailable) throw StateError('skybeeTransferDisabled');
    await app.management.authorizeCurrent();
    final path = await const MethodChannel(
      'kasir_app/skybee_demo',
    ).invokeMethod<String>('stageBundledTransfer');
    if (path == null) throw StateError('skybeeTransferArchiveUnavailable');
    final archive = File(path);
    var retained = false;
    try {
      await app.management.authorizeCurrent();
      if (_disposed) return;
      await _clearSelection();
      if (_disposed) return;
      selected = archive;
      selectedTemporary = true;
      retained = true;
      selectedEnvelope = await BackupEnvelope.peek(selected!);
      message = 'm5ArchiveSelected';
    } finally {
      if (!retained && await archive.exists()) await archive.delete();
    }
  });

  Future<void> selectLocal(String id) => task(() async {
    final selection = await app.backups.selectLocal(id);
    if (_disposed) {
      await selection.candidate.release();
      return;
    }
    await _clearSelection();
    selected = selection.file;
    selectedCandidate = selection.candidate;
    selectedTemporary = false;
    selectedEnvelope = await BackupEnvelope.peek(selected!);
    message = 'm5ArchiveSelected';
  });
  Future<void> inspect(String code) => task(() async {
    if (selected == null) throw const FormatException('archiveRequired');
    // A failed revalidation must not leave a disposed, previously valid preview
    // eligible for restore. Native streaming authentication may surface as an
    // IO error; report it in the archive context without claiming the key alone
    // is wrong or suggesting an unrelated Bluetooth/PIN recovery action.
    final previous = inspection;
    inspection = null;
    await previous?.dispose();
    late final BackupInspection inspected;
    try {
      inspected = await app.backups.inspect(selected!, code);
    } on PlatformException catch (error) {
      if (error.code != 'authentication_failed' &&
          error.code != 'platform_io_failed') {
        rethrow;
      }
      throw FormatException(
        selectedEnvelope?.isInstallationBound == true
            ? 'm57SimpleArchiveRejected'
            : 'archiveCannotBeValidated',
      );
    }
    if (_disposed) {
      await inspected.dispose();
      return;
    }
    inspection = inspected;
    message = 'm5ArchiveValidated';
  });
  Future<void> restore() => task(() async {
    if (inspection == null) {
      throw const FormatException('validatedArchiveRequired');
    }
    restoring = true;
    _notify();
    try {
      await app.backups.restore(inspection!, confirmReplaceAndDrafts: true);
      message = 'm5RestoreComplete';
    } finally {
      restoring = false;
      _notify();
    }
  });
  Future<void> chooseAccount() => task(() async {
    // Replace only the pending selection. Persisted consent changes on accept.
    pendingAccount = null;
    _pendingAccountDatabase = null;
    final generation = app.database.generation;
    final selected = await app.drive.chooseAccount();
    if (_disposed || generation != app.database.generation) return;
    pendingAccount = selected;
    _pendingAccountDatabase = generation;
    message = 'm5AccountPending';
  });
  Future<void> discardAccount() => task(() async {
    pendingAccount = null;
    _pendingAccountDatabase = null;
    message = 'm5Cancelled';
  });
  Future<void> acceptAccount() => task(() async {
    if (_pendingAccountDatabase != null &&
        _pendingAccountDatabase != app.database.generation) {
      pendingAccount = null;
      _pendingAccountDatabase = null;
      throw const DriveFailure('driveConsentChanged');
    }
    await app.drive.acceptAccount(pendingAccount!);
    pendingAccount = null;
    _pendingAccountDatabase = null;
    policy = await app.drive.settings();
    // Remote pages and their cursors belong to the confirmed account. Keeping
    // the old page beneath a different destination would mislabel its backups.
    remote = [];
    nextRemote = null;
    remoteLoaded = false;
    message = 'm5AccountConnected';
    await scheduler.refresh();
    overview = await app.backups.overview();
  });
  Future<void> automatic(bool value) => task(() async {
    await app.drive.automatic(value);
    policy = await app.drive.settings();
    await scheduler.refresh();
    // Scheduling writes its target through the service. Reload that projection
    // before publishing success so the route also reflects enable/disable now.
    overview = await app.backups.overview();
    message = 'm5SettingsSaved';
  });
  Future<void> disconnect() => task(() async {
    await app.drive.disconnect();
    policy = await app.drive.settings();
    remote = [];
    nextRemote = null;
    remoteLoaded = false;
    await scheduler.refresh();
    overview = await app.backups.overview();
    message = 'm5Disconnected';
  });
  Future<void> upload({String? retryKey}) => task(() async {
    final key =
        retryKey ??
        'manual:${includeProductPhotos ? 'photos:' : ''}${const Uuid().v4()}';
    lastManualKey = key;
    try {
      await app.drive.run(operationKey: key);
    } on DriveFailure catch (error) {
      if (error.code == 'driveSnapshotInvalid') {
        lastManualKey = null;
      }
      rethrow;
    }
    runs = await app.drive.history();
    message = 'm5DriveBackupReady';
  });
  Future<void> versions({bool next = false}) => task(() async {
    final page = await app.drive.versions(pageToken: next ? nextRemote : null);
    remote = page.files;
    remoteProtection = await app.drive.retentionProtections(
      remote.map((e) => e['id'] as String),
    );
    nextRemote = page.next;
    remoteLoaded = true;
  });
  Future<void> download(String id) => task(() async {
    final selection = await app.drive.download(id);
    final file = selection.file;
    if (_disposed) {
      await selection.candidate.release();
      await file.delete();
      return;
    }
    await _clearSelection();
    selected = file;
    selectedCandidate = selection.candidate;
    selectedTemporary = true;
    selectedEnvelope = await BackupEnvelope.peek(selected!);
    message = 'm5ArchiveSelected';
  });
  Future<void> localPage({bool next = false}) => task(() async {
    final last = next && local.isNotEmpty ? local.last : null;
    local = await app.backups.localHistory(
      before: last?['created_at'] as int?,
      beforeId: last?['id'] as String?,
    );
    await _localProtection();
  });
  Future<void> _localProtection() async {
    localProtection = await app.backups.retention.protectionLocal(
      local.map((e) => e['id'] as String),
    );
  }

  Future<void> pinLocal(String id, bool value) => task(() async {
    await app.backups.retention.pinLocal(id, value);
    await _localProtection();
    message = 'm5SettingsSaved';
  });
  Future<void> pinRemote(String id, bool value) => task(() async {
    await app.drive.pinRetention(id, value);
    remoteProtection = await app.drive.retentionProtections(
      remote.map((e) => e['id'] as String),
    );
    message = 'm5SettingsSaved';
  });
  Future<void> runPage({bool next = false}) => task(() async {
    final last = next && runs.isNotEmpty ? runs.last : null;
    runs = await app.drive.history(
      before: last?['started_at'] as int?,
      beforeId: last?['id'] as String?,
    );
  });
  Future<void> _clearSelection() async {
    await inspection?.dispose();
    inspection = null;
    await selectedCandidate?.release();
    selectedCandidate = null;
    if (selectedTemporary && selected != null && await selected!.exists()) {
      await selected!.delete();
    }
    selected = null;
    selectedEnvelope = null;
    selectedTemporary = false;
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_clearSelection().catchError((Object _) {}));
    super.dispose();
  }
}
