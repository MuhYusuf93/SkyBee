import '../../settings/presentation/settings_focus.dart';
import '../domain/backup_mode.dart';
import 'dart:convert';
import '../../../core/security/recovery_mnemonic.dart';
import '../../../core/domain/app_error.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:flutter/material.dart';
import '../../../core/presentation/screen_privacy.dart';
import 'package:provider/provider.dart';
import '../../../app/app_services.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/management_session_provider.dart';
import '../../management/presentation/managed_text_field.dart';
import '../../management/presentation/fresh_authentication.dart';
import '../../management/presentation/protected_dialog.dart';
import '../application/recovery_sheet_service.dart';
import 'backup_settings_provider.dart';
import 'backup_export_name_dialog.dart';
import '../domain/backup_export_name.dart';
import 'backup_retention_screen.dart';
import 'backup_recovery_scan.dart';
import '../domain/backup_retention.dart';

part 'backup_settings_layout.dart';

enum _DriveSearchTarget {
  schedule('backup.schedule', 'settingsBackupScheduleNeedsDrive'),
  automatic('backup.drive.automatic', 'settingsBackupNeedsDrive'),
  archives('backup.drive.restore', 'settingsBackupNeedsDrive');

  const _DriveSearchTarget(this.id, this.prerequisite);
  final String id, prerequisite;
}

class BackupSettingsScreen extends StatefulWidget {
  const BackupSettingsScreen({super.key});
  @override
  State<BackupSettingsScreen> createState() => _BackupSettingsScreenState();
}

class _BackupSettingsScreenState extends State<BackupSettingsScreen> {
  Future<void> _editSchedule(BackupSettingsProvider settings) async {
    final minute = settings.overview['daily_minute'] as int? ?? 1260;
    final hours = settings.overview['snooze_hours'] as int? ?? 3;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
      helpText: tr(context, 'scheduledBackupDailyTime'),
    );
    if (picked == null || !mounted) return;
    final limit = await showDialog<int>(
      context: context,
      builder: (dialog) {
        final l = AppLocalizations.of(dialog)!;
        return SimpleDialog(
          title: Text(l.scheduledBackupHours),
          children: [
            for (final amount in [1, 2, 3])
              SimpleDialogOption(
                onPressed: () => Navigator.pop(dialog, amount),
                child: Text(
                  '${l.scheduledBackupHourCount(amount)}${amount == hours ? ' ✓' : ''}',
                ),
              ),
          ],
        );
      },
    );
    if (limit != null && mounted) {
      await settings.configureSchedule(picked.hour * 60 + picked.minute, limit);
    }
  }

  String _numberedRecovery(String value) {
    try {
      final words = RecoveryMnemonic.entropyToMnemonic(
        RecoveryMnemonic.normalize(value),
      ).split(' ');
      return words
          .asMap()
          .entries
          .map((entry) => '${entry.key + 1}. ${entry.value}')
          .join('\n');
    } on FormatException {
      return tr(context, 'm54RecoveryWordInvalid');
    }
  }

  Widget protection(BackupSettingsProvider s, String id, {bool drive = false}) {
    final value =
        (drive ? s.remoteProtection : s.localProtection)[id] ??
        const RetentionProtection();
    return CheckboxListTile(
      visualDensity: VisualDensity.standard,
      contentPadding: EdgeInsets.zero,
      value: value.pinned || !value.canChange,
      title: Text(tr(context, 'm53RetentionPin')),
      subtitle: value.canChange
          ? null
          : Text(tr(context, 'm53RetentionAutoProtected')),
      onChanged: s.busy || !value.canChange
          ? null
          : (checked) =>
                drive ? s.pinRemote(id, checked!) : s.pinLocal(id, checked!),
    );
  }

  // Explicit user request for the isolated acceptance build only. This flag is
  // also guarded by APK identity checks before installation; ordinary stays
  // masked. ManagementGate still hides both inputs whenever the session locks.
  static const showFixtureRecovery = bool.fromEnvironment(
    'KASIR_INTEGRATION_TEST',
  );
  BackupSettingsProvider? state;
  (int, int)? _attemptedLoadScope;

  bool _needsLoad(BackupSettingsProvider provider) {
    final focus = SettingsFocus.of(context);
    final driveSearch =
        focus == 'backup.drive' ||
        _DriveSearchTarget.values.any((e) => e.id == focus);
    // A Drive search must resolve against the current grant. Ordinary backup
    // forms keep their loaded state and pending dialogs on reauthentication.
    return !provider.hasCurrentStoreSettings ||
        (driveSearch && !provider.hasCurrentDriveSettings);
  }

  bool _loadFailed(BackupSettingsProvider provider) =>
      _needsLoad(provider) &&
      !provider.busy &&
      _attemptedLoadScope == provider.scope;

  void _load(BackupSettingsProvider provider) {
    if (provider.busy || !provider.app.management.isUnlocked) return;
    _attemptedLoadScope = provider.scope;
    provider.load();
  }

  final confirmation = TextEditingController(), code = TextEditingController();
  bool codeSaved = false, replaceConfirmed = false, printedCopyStored = false;
  bool _paperFlow = false;
  Object? _selectedArchive;
  final _formScroll = ScrollController();
  final _restoreFields = GlobalKey();
  List<Map<String, Object?>>? _localRows;
  Map<String, Object?>? _latestLocal;
  bool _readingOlderLocalPage = false;

  Future<void> _localPage(BackupSettingsProvider s, {bool next = false}) async {
    _readingOlderLocalPage = next;
    try {
      await s.localPage(next: next);
    } finally {
      _readingOlderLocalPage = false;
    }
  }

  void _selectionChanged() {
    // The list is paged in the provider. Keep the first-page summary visible
    // while browsing older pages, updating it on reload or successful creation.
    final rows = state!.local;
    if (!identical(_localRows, rows)) {
      _localRows = rows;
      if (!_readingOlderLocalPage) _latestLocal = rows.firstOrNull;
    }
    if (identical(_selectedArchive, state!.selected)) return;
    _selectedArchive = state!.selected;
    code.clear();
    replaceConfirmed = false;
    if (_selectedArchive != null && _formScroll.hasClients) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final fields = _restoreFields.currentContext;
        if (fields != null) {
          Scrollable.ensureVisible(
            fields,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  String? _sheetMessage;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    state ??= BackupSettingsProvider(context.read<AppServices>())
      ..addListener(_selectionChanged);
  }

  @override
  void dispose() {
    state?.removeListener(_selectionChanged);
    state?.dispose();
    _formScroll.dispose();
    confirmation.dispose();
    code.dispose();
    super.dispose();
  }

  Future<bool> confirm(String key) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(tr(context, key)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr(context, 'cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr(context, 'm5Confirm')),
            ),
          ],
        ),
      ) ??
      false;
  Widget _info(String title, List<String> paragraphs) => IconButton(
    icon: const Icon(Icons.info_outline),
    style: IconButton.styleFrom(
      minimumSize: const Size.square(48),
      tapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
    ),
    tooltip: tr(context, title),
    onPressed: () => showManagedDialog<void>(
      context: context,
      builder: (context) => ProtectedDialog(
        child: AlertDialog(
          title: Text(tr(context, title)),
          content: SingleChildScrollView(
            child: Text(paragraphs.map((key) => tr(context, key)).join('\n\n')),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr(context, 'close')),
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _setMode(BackupMode value) async {
    if (value == state!.mode && !state!.needsSimpleAcknowledgment) return;
    if (value == BackupMode.simple) {
      var acknowledged = false;
      final accepted = await showManagedDialog<bool>(
        context: context,
        builder: (context) => ProtectedDialog(
          child: StatefulBuilder(
            builder: (context, update) => AlertDialog(
              title: Text(tr(context, 'm57SimpleConfirmTitle')),
              scrollable: true,
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(tr(context, 'm57SimpleConfirmBody')),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(tr(context, 'm572PortableSimpleAccept')),
                    value: acknowledged,
                    onChanged: (value) =>
                        update(() => acknowledged = value ?? false),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  autofocus: true,
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(tr(context, 'cancel')),
                ),
                FilledButton(
                  onPressed: acknowledged
                      ? () => Navigator.pop(context, true)
                      : null,
                  child: Text(tr(context, 'm57ChooseSimple')),
                ),
              ],
            ),
          ),
        ),
      );
      if (!mounted || accepted != true) return;
    }
    await state!.selectMode(value, acknowledged: value == BackupMode.simple);
  }

  Future<void> _inspect(BackupSettingsProvider s, String value) async {
    setState(() => replaceConfirmed = false);
    await s.inspect(value);
    if (mounted && s.inspection != null) code.clear();
  }

  Future<void> exportBackup(String id, String suggestedName) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => BackupExportNameDialog(initialName: suggestedName),
    );
    if (mounted && name != null) {
      await state!.export(id, displayName: name);
    }
  }

  Future<void> printRecovery() async {
    if (_paperFlow) return;
    setState(() => _paperFlow = true);
    try {
      final s = state!;
      if (!await freshAuthentication(context, 'recoveryPrint')) return;
      final target = await s.recoveryTarget();
      if (!mounted || target == null) {
        s.app.management.clearFresh('recoveryPrint');
        return;
      }
      final accepted =
          await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(tr(context, 'm51PrintRecovery')),
              content: SingleChildScrollView(
                child: Text(
                  '${tr(context, 'm51RecoveryPrintWarning')}\n\n${target.name}\n${target.deviceId}',
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(tr(context, 'cancel')),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(tr(context, 'm51PrintRecovery')),
                ),
              ],
            ),
          ) ??
          false;
      if (!mounted || !accepted) {
        s.app.management.clearFresh('recoveryPrint');
        return;
      }
      setState(() => printedCopyStored = false);
      await s.printRecovery(
        target,
        Localizations.localeOf(context).languageCode,
      );
    } finally {
      state!.app.management.clearFresh('recoveryPrint');
      if (mounted) setState(() => _paperFlow = false);
    }
  }

  Future<void> _recoverySheet({required bool share}) async {
    if (_paperFlow) return;
    final app = state!.app;
    final service = app.recoverySheets;
    final route = ModalRoute.of(context);
    final generation = app.database.generation;
    final language = Localizations.localeOf(context).languageCode;
    final action = share ? 'm54RecoverySheetShare' : 'm54RecoverySheetSave';
    RecoverySheetDestination? target;
    var handedOff = false;
    void requireIntent() {
      if (!mounted ||
          route?.isCurrent != true ||
          app.database.generation != generation) {
        throw const AppError('m53CameraStoreChanged');
      }
    }

    setState(() {
      _paperFlow = true;
      _sheetMessage = null;
    });
    try {
      final accepted = await showManagedDialog<bool>(
        context: context,
        builder: (dialog) => ProtectedDialog(
          child: AlertDialog(
            scrollable: true,
            title: Text(tr(dialog, action)),
            content: Text(tr(dialog, 'm54RecoverySheetExportWarning')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: Text(tr(dialog, 'cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(tr(dialog, 'continueAction')),
              ),
            ],
          ),
        ),
      );
      if (!mounted || accepted != true) return;
      requireIntent();
      if (!share) {
        target = await service.choose();
        if (!mounted) return;
        if (target == null) {
          setState(() => _sheetMessage = 'm5Cancelled');
          return;
        }
      }
      requireIntent();
      if (!await freshAuthentication(
        context,
        RecoverySheetService.ownerPurpose,
        pinOnly: true,
        waitForExit: true,
      )) {
        return;
      }
      requireIntent();
      final proof = app.management.claimFresh(
        RecoverySheetService.ownerPurpose,
      );
      handedOff = true;
      await service.output(
        proof,
        language,
        target: target,
        requireIntent: requireIntent,
      );
      if (mounted) {
        setState(
          () => _sheetMessage = share
              ? 'm54RecoverySheetChooserOpened'
              : 'm54RecoverySheetSaved',
        );
      }
    } on Object catch (error) {
      if (mounted) {
        setState(
          () => _sheetMessage = error is AppError
              ? error.message
              : 'm54RecoverySheetFailed',
        );
      }
    } finally {
      app.management.clearFresh(RecoverySheetService.ownerPurpose);
      if (target != null && !handedOff) {
        try {
          await service.cancel(target);
        } on Object {
          // The native picker also expires uncommitted targets independently.
        }
      }
      if (mounted) setState(() => _paperFlow = false);
    }
  }

  Future<void> _scanRecovery() async {
    final app = state!.app;
    final generation = app.database.generation;
    final selected = state!.selected;
    final result = await scanBackupRecovery(context);
    if (!mounted ||
        result == null ||
        app.database.generation != generation ||
        !identical(state!.selected, selected) ||
        !app.management.isUnlocked) {
      return;
    }
    await _inspect(state!, result);
  }

  String shopTime(BackupSettingsProvider s, int? value) => value == null
      ? tr(context, 'm5NotScheduled')
      : s.app.management.clock.displayTime(
          value,
          s.overview['time_zone'] as String? ?? 'Asia/Jakarta',
        );
  @override
  Widget build(BuildContext context) {
    if (!context.watch<ManagementSessionProvider>().service.isUnlocked ||
        (state!.generatedCode != null &&
            !state!.app.management.hasFresh('recovery'))) {
      state!.hideCode(notify: false);
      confirmation.clear();
      code.clear();
      codeSaved = false;
    }
    final provider = state!;
    final session = context.watch<ManagementSessionProvider>();
    if (session.unlocked &&
        _needsLoad(provider) &&
        !provider.busy &&
        _attemptedLoadScope != provider.scope) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _attemptedLoadScope != provider.scope) _load(provider);
      });
    }
    return ChangeNotifierProvider.value(
      value: state!,
      child: ManagementGate(
        child: Consumer<BackupSettingsProvider>(
          builder: (context, s, _) => SensitiveInputPrivacy(
            controllers: [code, confirmation],
            sensitive:
                s.generatedCode != null ||
                s.selectedEnvelope?.mode == BackupMode.safe,
            child: PopScope(
              canPop: !s.restoring,
              child: Scaffold(
                appBar: _backupHeader(context, s.activeCreationMode),
                body: SafeArea(
                  child: LayoutBuilder(
                    builder: (context, bounds) => Column(
                      children: [
                        if (s.busy)
                          LinearProgressIndicator(
                            semanticsLabel: tr(context, 'loading'),
                          ),
                        // Outcomes stay visible while the long form scrolls. Keep
                        // this inside ManagementGate, including after SAF returns.
                        // Bound large-text notices so the form remains reachable.
                        if (s.message != null || _loadFailed(s))
                          Semantics(
                            liveRegion: true,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxHeight: bounds.maxHeight * .35,
                              ),
                              child: SingleChildScrollView(
                                primary: false,
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  8,
                                  16,
                                  8,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (_loadFailed(s)) ...[
                                      Text(
                                        tr(context, 'settingsBackupDriveRetry'),
                                        key: const ValueKey(
                                          'backup-operation-status',
                                        ),
                                      ),
                                      Align(
                                        alignment:
                                            AlignmentDirectional.centerStart,
                                        child: TextButton(
                                          onPressed: () => _load(s),
                                          child: Text(tr(context, 'tryAgain')),
                                        ),
                                      ),
                                    ] else if (s.message case final message?)
                                      Text(
                                        tr(context, message),
                                        key: const ValueKey(
                                          'backup-operation-status',
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        Expanded(
                          key: const ValueKey('backup-form-area'),
                          child: _backupButtonTheme(
                            context,
                            ListView(
                              key: const PageStorageKey('backup-settings-form'),
                              controller: _formScroll,
                              padding: const EdgeInsets.all(16),
                              children: [
                                Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 760,
                                    ),
                                    child: FocusTraversalGroup(
                                      policy: WidgetOrderTraversalPolicy(),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          SettingsAnchor(
                                            id: 'backup.safe',
                                            child: SettingsAnchor(
                                              id: 'backup.simple',
                                              child: _modeSelector(context, s),
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          _statusSummary(context, s),
                                          const SizedBox(height: 16),
                                          SettingsAnchor(
                                            id: 'backup.local',
                                            child: _localPanel(context, s),
                                          ),
                                          const SizedBox(height: 16),
                                          _drivePanel(context, s),
                                          if (s.mode == BackupMode.safe ||
                                              s.recoveryConfigured) ...[
                                            const SizedBox(height: 16),
                                            SettingsAnchor(
                                              id: 'backup.recoveryCode',
                                              child: _recoveryPanel(context, s),
                                            ),
                                          ],
                                          if (s.mode != BackupMode.safe &&
                                              !s.recoveryConfigured &&
                                              SettingsFocus.of(context) ==
                                                  'backup.recoveryCode')
                                            SettingsAnchor(
                                              id: 'backup.recoveryCode',
                                              child: Text(
                                                tr(
                                                  context,
                                                  'm57BackupModesHelp',
                                                ),
                                              ),
                                            ),
                                          const SizedBox(height: 16),
                                          _maintenancePanel(context, s),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  AppBar _backupHeader(BuildContext context, BackupMode? mode) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return AppBar(
      title: Text(tr(context, 'm5Backup')),
      backgroundColor: mode == BackupMode.simple
          ? _simpleBackupSurface(
              colors,
              theme.appBarTheme.backgroundColor ?? colors.surface,
            )
          : null,
    );
  }

  Widget _activeModeStatus(BuildContext context, BackupMode mode) {
    final simple = mode == BackupMode.simple;
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Semantics(
        label: tr(context, 'm572ActiveBackupMode'),
        liveRegion: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Icon(
              simple ? Icons.privacy_tip_outlined : Icons.shield_outlined,
              color: theme.colorScheme.onSurface,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    tr(context, simple ? 'm57BackupSimple' : 'm57BackupSafe'),
                    style: theme.textTheme.titleMedium,
                  ),
                  Text(
                    tr(
                      context,
                      simple
                          ? 'm572ActiveSimpleBackup'
                          : 'm572ActiveSafeBackup',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modeSelector(BuildContext context, BackupSettingsProvider s) {
    final colors = Theme.of(context).colorScheme;
    final active = s.activeCreationMode;
    return _backupPanel(
      context,
      [
        if (active != null) _activeModeStatus(context, active),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final mode in BackupMode.values)
                    ChoiceChip(
                      label: Text(
                        tr(
                          context,
                          mode == BackupMode.safe
                              ? 'm57BackupSafe'
                              : 'm57BackupSimple',
                        ),
                      ),
                      visualDensity: VisualDensity.standard,
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      selected: s.mode == mode,
                      onSelected: s.busy || !s.loaded
                          ? null
                          : (selected) {
                              if (selected) _setMode(mode);
                            },
                    ),
                ],
              ),
            ),
            _info('m57BackupMode', ['m57BackupModesHelp', 'm5BackupHelp']),
          ],
        ),
        if (s.needsSimpleAcknowledgment) ...[
          Text(tr(context, 'm572PortableSimpleNotice')),
          OutlinedButton(
            onPressed: s.busy || !s.loaded
                ? null
                : () => _setMode(BackupMode.simple),
            child: Text(tr(context, 'm572ReviewPortableSimple')),
          ),
        ],
        if (active == BackupMode.simple)
          Text(tr(context, 'backupSimpleFileAccess')),
      ],
      key: const ValueKey('backup-active-mode-card'),
      background: active == BackupMode.simple
          ? _simpleBackupSurface(colors, colors.surfaceContainerLow)
          : null,
    );
  }

  Widget _statusSummary(BuildContext context, BackupSettingsProvider s) {
    final local = _latestLocal;
    final manifest = local == null
        ? null
        : jsonDecode(local['manifest_json'] as String) as Map<String, dynamic>;
    final connected = s.policy?.connected == true;
    final lastSuccess = s.overview['last_success'] as int?;
    final nextTarget = s.overview['next_target'] as int?;
    final schedule = nextTarget != null && s.policy?.enabled == true;
    return _BackupActionPair(
      children: [
        _backupPanel(context, [
          _sectionHeading(context, tr(context, 'm57BackupLocalSummary')),
          if (!s.loaded)
            Text(tr(context, 'loading'))
          else if (local == null)
            Text(tr(context, 'm57BackupLocalEmpty'))
          else ...[
            _numericText(shopTime(s, local['created_at'] as int)),
            _numericText(
              '${tr(context, 'm57BackupSchema')} ${manifest!['schema']}',
            ),
          ],
        ], key: const ValueKey('backup-local-summary')),
        _backupPanel(context, [
          _sectionHeading(context, tr(context, 'm57BackupDriveSummary')),
          Text(
            tr(
              context,
              !s.loaded
                  ? 'loading'
                  : connected
                  ? 'm57DriveConnected'
                  : 'm57DriveNotConnected',
            ),
          ),
          if (s.loaded)
            if (lastSuccess != null)
              _numericText(
                '${tr(context, 'm57BackupLastSuccessful')}: ${shopTime(s, lastSuccess)}',
              )
            else if (schedule)
              _numericText(
                '${tr(context, 'm57BackupScheduledFor')}: ${shopTime(s, nextTarget)}',
              )
            else
              Text(tr(context, 'm5NotScheduled')),
        ], key: const ValueKey('backup-drive-summary')),
      ],
    );
  }

  Widget _photoBackupOption(BuildContext context, BackupSettingsProvider s) =>
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(tr(context, 'productPhotoBackupInclude')),
        subtitle: Text(tr(context, 'productPhotoBackupManual')),
        value: s.includeProductPhotos,
        onChanged: s.busy
            ? null
            : (value) => s.setIncludeProductPhotos(value ?? false),
      );

  Widget _localPanel(
    BuildContext context,
    BackupSettingsProvider s,
  ) => _backupPanel(context, [
    _sectionHeading(context, tr(context, 'm57BackupLocalRestore')),
    if (s.app.productPhotos != null) _photoBackupOption(context, s),
    FilledButton(
      onPressed: s.busy || !s.canCreate ? null : s.createLocal,
      child: Text(tr(context, 'm57BackupCreateNow')),
    ),
    _BackupActionPair(
      children: [
        OutlinedButton(
          onPressed: s.busy ? null : s.chooseFile,
          child: SettingsAnchor(
            id: 'backup.restore',
            child: Text(tr(context, 'm57BackupRestoreFile')),
          ),
        ),
        OutlinedButton(
          key: const ValueKey('backup-retention-open'),
          onPressed: s.busy
              ? null
              : () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const BackupRetentionScreen(),
                  ),
                ),
          child: SettingsAnchor(
            id: 'backup.retention',
            child: Text(tr(context, 'm53RetentionTitle')),
          ),
        ),
      ],
    ),
    if (BackupSettingsProvider.bundledTransferAvailable)
      OutlinedButton(
        onPressed: s.busy ? null : s.selectBundledTransfer,
        child: Text(tr(context, 'm56BundledTransfer')),
      ),
    if (s.selectedEnvelope != null) ...[
      Text(tr(context, 'm5ArchiveSelected'), key: _restoreFields),
      if (s.selectedEnvelope!.mode == BackupMode.safe) ...[
        OutlinedButton.icon(
          key: const ValueKey('scan-recovery-sheet'),
          onPressed: s.busy ? null : _scanRecovery,
          icon: const Icon(Icons.qr_code_scanner),
          label: Text(tr(context, 'm57ScanQr')),
        ),
        ManagedTextField(
          key: const ValueKey('backup-recovery-entry'),
          controller: code,
          enabled: !s.busy,
          obscureText: !showFixtureRecovery,
          decoration: InputDecoration(labelText: tr(context, 'm5RecoveryCode')),
        ),
      ] else
        Text(tr(context, s.selectedEnvelope!.restoreHint)),
      OutlinedButton(
        onPressed: s.busy ? null : () => _inspect(s, code.text),
        child: Text(tr(context, 'm5ValidateArchive')),
      ),
    ],
    if (s.inspection != null) ...[
      _sectionHeading(context, tr(context, 'm5RestoreContents')),
      Text('${tr(context, 'storeName')}: ${s.inspection!.summary['name']}'),
      _numericText(
        '${tr(context, 'products')}: ${s.inspection!.summary['products']} · ${tr(context, 'm3SaleHistory')}: ${s.inspection!.summary['sale_transactions']}',
      ),
      Text(
        '${tr(context, 'm5RestoreCurrent')}: ${s.overview['name']} · ${s.overview['storeId']}',
      ),
      _numericText(
        '${s.inspection!.manifest.id}\n${tr(context, 'm57BackupSchema')} ${s.inspection!.manifest.schema} · ${s.inspection!.manifest.values['currency']} · ${s.inspection!.manifest.values['timeZone']}',
      ),
      Text(
        tr(
          context,
          s.inspection!.manifest.includesProductPhotos
              ? 'productPhotoArchiveIncluded'
              : 'productPhotoArchiveExcluded',
        ),
      ),
      Text(tr(context, 'm5RestoreWarning')),
      CheckboxListTile(
        value: replaceConfirmed,
        onChanged: s.busy
            ? null
            : (value) => setState(() => replaceConfirmed = value ?? false),
        title: Text(tr(context, 'm5ReplaceAndDrafts')),
      ),
      FilledButton(
        onPressed: s.busy || !replaceConfirmed
            ? null
            : () async {
                if (!await freshAuthentication(context, 'restore') ||
                    !mounted) {
                  return;
                }
                if (await confirm('m5RestoreFinalConfirmation')) {
                  await s.restore();
                } else {
                  s.app.management.clearFresh('restore');
                }
              },
        child: Text(tr(context, 'm5Restore')),
      ),
    ],
    const Divider(),
    ExpansionTile(
      key: const PageStorageKey('m57-local-archives'),
      title: Text(tr(context, 'm5LocalBackups')),
      tilePadding: EdgeInsets.zero,
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final row in s.local) _localArchive(context, s, row),
        _BackupActionPair(
          children: [
            TextButton(
              onPressed: s.busy ? null : () => _localPage(s),
              child: Text(tr(context, 'm5FirstPage')),
            ),
            if (s.local.length == 30)
              TextButton(
                onPressed: s.busy ? null : () => _localPage(s, next: true),
                child: Text(tr(context, 'm5NextPage')),
              ),
          ],
        ),
      ],
    ),
  ], key: const ValueKey('backup-local-panel'));

  Widget _drivePanel(BuildContext context, BackupSettingsProvider s) {
    final focus = SettingsFocus.of(context);
    final target = _DriveSearchTarget.values
        .where((e) => e.id == focus)
        .firstOrNull;
    final connected = s.policy?.connected == true;
    final ready = !_needsLoad(s);
    final prerequisite = target != null && ready && !connected ? target : null;
    return _backupPanel(context, [
      SettingsAnchor(
        id: prerequisite?.id ?? 'backup.drive',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sectionHeading(
              context,
              tr(context, 'm5GoogleDrive'),
              info: _info('m5GoogleDrive', [
                'm5DriveHelp',
                'm5AutomaticBackupHelp',
              ]),
            ),
            if (prerequisite != null)
              Text(tr(context, prerequisite.prerequisite)),
          ],
        ),
      ),
      if (!ready && !_loadFailed(s)) Text(tr(context, 'loading')),
      if (ready) ..._driveControls(context, s),
    ], key: const ValueKey('backup-drive-panel'));
  }

  List<Widget> _driveControls(BuildContext context, BackupSettingsProvider s) {
    final connected = s.policy?.connected == true;
    return [
      if (s.policy?.email != null)
        Text('${tr(context, 'm5TargetAccount')}: ${s.policy!.email}'),
      _BackupActionPair(
        children: [
          OutlinedButton(
            onPressed: s.busy ? null : s.chooseAccount,
            child: Text(tr(context, 'm5ChooseAccount')),
          ),
          if (s.policy?.connected == true)
            TextButton(
              onPressed: s.busy ? null : s.disconnect,
              child: Text(tr(context, 'm5Disconnect')),
            ),
        ],
      ),
      if (s.pendingAccount != null) ...[
        Text('${tr(context, 'm5PendingAccount')}: ${s.pendingAccount!.email}'),
        FilledButton(
          onPressed: s.busy ? null : s.acceptAccount,
          child: Text(tr(context, 'm5UseAccount')),
        ),
        TextButton(
          onPressed: s.busy ? null : s.discardAccount,
          child: Text(tr(context, 'cancel')),
        ),
      ],
      if (connected)
        SettingsAnchor(
          id: _DriveSearchTarget.automatic.id,
          child: SwitchListTile(
            title: Text(tr(context, 'm5AutomaticBackup')),
            contentPadding: EdgeInsets.zero,
            visualDensity: VisualDensity.standard,
            value: s.policy!.enabled,
            onChanged: s.busy
                ? null
                : (value) async {
                    if (!value || await confirm('m5AutomaticConsent')) {
                      await s.automatic(value);
                    }
                  },
          ),
        ),
      if (connected)
        SettingsAnchor(
          id: _DriveSearchTarget.schedule.id,
          child: ListTile(
            title: Text(tr(context, 'scheduledBackupSettings')),
            subtitle: Text(
              MaterialLocalizations.of(context).formatTimeOfDay(
                TimeOfDay(
                  hour: (s.overview['daily_minute'] as int? ?? 1260) ~/ 60,
                  minute: (s.overview['daily_minute'] as int? ?? 1260) % 60,
                ),
              ),
            ),
            onTap: s.busy ? null : () => _editSchedule(s),
          ),
        ),
      _sectionHeading(
        context,
        tr(context, 'm57BackupBattery'),
        subheading: true,
        info: _info('m52AppSettings', [
          'm52BatteryHelp',
          'm51MaintenancePolicy',
        ]),
      ),
      OutlinedButton.icon(
        onPressed: s.busy
            ? null
            : () async {
                try {
                  s.app.management.requireAccess();
                  await const KasirPlatform().channelCall('openAppSettings');
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(tr(context, 'm3OperationFailed'))),
                    );
                  }
                }
              },
        icon: const Icon(Icons.settings),
        label: Text(tr(context, 'm52AppSettings')),
      ),
      for (final pair in [
        ('m5LastAttempt', 'last_attempt'),
        ('m5LastSuccess', 'last_success'),
        ('m5NextTarget', 'next_target'),
      ])
        _numericText(
          '${tr(context, pair.$1)}: ${shopTime(s, s.overview[pair.$2] as int?)}',
        ),
      if (s.automaticFailureMessage case final String message)
        Padding(
          key: const ValueKey('drive-automatic-failure'),
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(context, 'm5LastAutomaticFailure'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Text(tr(context, message)),
              Text(tr(context, 'm5AutomaticFailureHistoryHelp')),
            ],
          ),
        ),
      if (s.policy?.connected == true) ...[
        if (s.app.productPhotos != null) _photoBackupOption(context, s),
        _BackupActionPair(
          children: [
            FilledButton(
              onPressed: s.busy || !s.canCreate ? null : () => s.upload(),
              child: Text(tr(context, 'm5UploadNow')),
            ),
            OutlinedButton(
              onPressed: s.busy ? null : () => s.versions(),
              child: Text(tr(context, 'm5DriveVersions')),
            ),
          ],
        ),
        SettingsAnchor(
          id: _DriveSearchTarget.archives.id,
          child: _sectionHeading(context, tr(context, 'm5DriveArchiveList')),
        ),
        if (s.remoteLoaded && s.remote.isEmpty)
          Text(
            tr(context, 'm5DriveArchiveEmpty'),
            key: const ValueKey('drive-archive-empty'),
          ),
        for (final row in s.remote)
          _backupItem(context, [
            Text(row['name'] as String? ?? ''),
            _numericText('${row['createdTime']} · ${row['size']} bytes'),
            protection(s, row['id'] as String, drive: true),
            OutlinedButton(
              onPressed: s.busy ? null : () => s.download(row['id'] as String),
              child: Text(tr(context, 'm5SelectRestore')),
            ),
          ]),
        if (s.nextRemote != null)
          TextButton(
            onPressed: s.busy ? null : () => s.versions(next: true),
            child: Text(tr(context, 'm5NextPage')),
          ),
      ],
      const Divider(),
      _sectionHeading(
        context,
        tr(context, 'm5RunHistoryTitle'),
        key: const ValueKey('backup-run-history-heading'),
      ),
      Text(tr(context, 'm5RunHistoryHelp')),
      for (final row in s.runs)
        _backupItem(context, [
          _numericText(
            '${tr(context, switch (row['status']) {
              'running' => 'm5RunRunning',
              'success' => 'm5RunCompleted',
              'failed' => 'm5RunFailed',
              _ => 'm5RunUnknown',
            })} · ${shopTime(s, row['started_at'] as int)}',
          ),
          // History survives account changes and exposes no stored account identifiers.
          Text(
            [
              tr(context, switch (row['account_id']) {
                null || '' => 'm5RunUnknownAccount',
                final id
                    when s.policy?.connected == true &&
                        id == s.policy?.permissionId =>
                  'm5RunCurrentAccount',
                _ => 'm5RunOtherAccount',
              }),
              if (row['error_code'] != null) tr(context, 'm5DriveFailed'),
            ].join('\n'),
          ),
          if (row['status'] == 'failed' &&
              row['error_code'] != 'driveSnapshotInvalid')
            TextButton(
              onPressed: s.busy
                  ? null
                  : () => s.upload(retryKey: row['operation_key'] as String),
              child: Text(tr(context, 'tryAgain')),
            ),
        ], key: ValueKey('backup-run-${row['id']}')),
      _BackupActionPair(
        children: [
          TextButton(
            onPressed: s.busy ? null : () => s.runPage(),
            child: Text(tr(context, 'm5FirstPage')),
          ),
          TextButton(
            onPressed: s.busy ? null : s.load,
            child: Text(tr(context, 'm5Refresh')),
          ),
        ],
      ),
      if (s.runs.length == 30)
        TextButton(
          onPressed: s.busy ? null : () => s.runPage(next: true),
          child: Text(tr(context, 'm5NextPage')),
        ),
    ];
  }

  Widget _recoveryPanel(
    BuildContext context,
    BackupSettingsProvider s,
  ) => _backupPanel(context, [
    _sectionHeading(
      context,
      tr(context, 'm57BackupRecoveryTitle'),
      info: _info('m51PrintRecovery', ['m51RecoveryPrintStoredOnly']),
    ),
    Align(
      alignment: AlignmentDirectional.centerStart,
      child: _statusBadge(
        context,
        tr(
          context,
          s.recoveryConfigured
              ? 'm57BackupRecoveryReady'
              : 'm57BackupRecoveryPending',
        ),
      ),
    ),
    if (!s.recoveryConfigured) Text(tr(context, 'm5RecoveryRequired')),
    _BackupActionPair(
      children: [
        if (s.recoveryConfigured)
          TextButton(
            onPressed: s.busy
                ? null
                : () async {
                    if (await freshAuthentication(context, 'recovery')) {
                      await s.reveal();
                    }
                  },
            child: Text(tr(context, 'm5ShowCode')),
          ),
        OutlinedButton(
          onPressed: s.busy
              ? null
              : () async {
                  if (!s.recoveryConfigured ||
                      await confirm('m5CodeRotationWarning')) {
                    if (context.mounted &&
                        await freshAuthentication(context, 'recovery')) {
                      await s.generate();
                    }
                  }
                },
          child: Text(tr(context, 'm5GenerateCode')),
        ),
      ],
    ),
    _BackupActionPair(
      children: [
        OutlinedButton(
          key: const ValueKey('print-backup-recovery'),
          onPressed:
              s.busy ||
                  _paperFlow ||
                  !s.recoveryConfigured ||
                  s.generatedUnsaved
              ? null
              : printRecovery,
          child: Text(tr(context, 'm51PrintRecovery')),
        ),
        Column(
          spacing: 8,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton(
              key: const ValueKey('save-recovery-sheet'),
              onPressed: s.busy || _paperFlow || !s.recoveryConfigured
                  ? null
                  : () => _recoverySheet(share: false),
              child: Text(tr(context, 'm54RecoverySheetSave')),
            ),
            OutlinedButton(
              key: const ValueKey('share-recovery-sheet'),
              onPressed: s.busy || _paperFlow || !s.recoveryConfigured
                  ? null
                  : () => _recoverySheet(share: true),
              child: Text(tr(context, 'm54RecoverySheetShare')),
            ),
          ],
        ),
      ],
    ),
    if (_sheetMessage case final notice?)
      Semantics(liveRegion: true, child: Text(tr(context, notice))),
    if (s.recoveryPrinted) ...[
      CheckboxListTile(
        value: printedCopyStored,
        title: Text(tr(context, 'm51RecoveryPaperStored')),
        onChanged: s.busy
            ? null
            : (v) => setState(() => printedCopyStored = v ?? false),
      ),
      OutlinedButton(
        onPressed: s.busy || !printedCopyStored ? null : s.confirmPrintedCopy,
        child: Text(tr(context, 'm51ConfirmPaperStored')),
      ),
    ],
    if (s.generatedCode != null) ...[
      _BackupActionPair(
        children: [
          OutlinedButton.icon(
            key: const ValueKey('copy-backup-recovery-code'),
            onPressed: s.busy
                ? null
                : () async {
                    // A queued tap from the now-hidden
                    // protected page must not start a
                    // new auth route after it locks.
                    if (!s.app.management.isUnlocked ||
                        !(ModalRoute.of(context)?.isCurrent ?? false)) {
                      return;
                    }
                    if (!s.app.management.hasFresh('recovery') &&
                        !await freshAuthentication(context, 'recovery')) {
                      return;
                    }
                    await s.copyCode();
                  },
            icon: const Icon(Icons.copy),
            label: Text(tr(context, 'm5CopyCode')),
          ),
          TextButton(
            onPressed: s.busy
                ? null
                : () {
                    s.hideCode();
                    confirmation.clear();
                    setState(() => codeSaved = false);
                  },
            child: Text(tr(context, 'm5HideCode')),
          ),
        ],
      ),
      SelectableText(
        _numberedRecovery(s.generatedCode!),
        key: const ValueKey('backup-recovery-code'),
        style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
      ),
      Text(tr(context, 'm5RecoveryCodeHelp')),
      ManagedTextField(
        key: const ValueKey('backup-recovery-confirmation'),
        controller: confirmation,
        enabled: !s.busy,
        obscureText: !showFixtureRecovery,
        decoration: InputDecoration(
          labelText: tr(context, 'm5ConfirmRecoveryCode'),
        ),
      ),
      CheckboxListTile(
        value: codeSaved,
        onChanged: s.busy
            ? null
            : (value) => setState(() => codeSaved = value ?? false),
        title: Text(tr(context, 'm5CodeStored')),
      ),
      FilledButton(
        onPressed: s.busy || !codeSaved
            ? null
            : () async {
                if (!s.app.management.hasFresh('recovery') &&
                    !await freshAuthentication(context, 'recovery')) {
                  return;
                }
                await s.confirm(confirmation.text);
                if (mounted && s.generatedCode == null) {
                  confirmation.clear();
                  setState(() => codeSaved = false);
                }
              },
        child: Text(tr(context, 'm5SaveRecoveryCode')),
      ),
    ],
  ], key: const ValueKey('backup-recovery-panel'));

  Widget _maintenancePanel(BuildContext context, BackupSettingsProvider s) {
    final maintenance = s.overview['maintenance'] as Map?;
    final status = maintenance?['status'];
    return _backupPanel(context, [
      ExpansionTile(
        key: const PageStorageKey('backup-maintenance'),
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 8),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        title: _sectionHeading(
          context,
          tr(context, 'm51MaintenanceStatus'),
          info: _info('m51MaintenanceStatus', ['m51MaintenancePolicy']),
        ),
        subtitle: Text(
          tr(context, status == null ? 'm5NotScheduled' : 'm51Space_$status'),
        ),
        children: [
          if (maintenance?['reason'] case final String reason)
            Text(tr(context, 'm51Space_$reason')),
          if (maintenance?['last_attempt'] case final int at)
            _numericText(
              '${tr(context, 'm51MaintenanceAttempt')}: ${shopTime(s, at)}',
            ),
          if (maintenance?['last_success'] case final int at)
            _numericText(
              '${tr(context, 'm51MaintenanceSuccess')}: ${shopTime(s, at)}',
            ),
        ],
      ),
    ]);
  }

  Widget _localArchive(
    BuildContext context,
    BackupSettingsProvider s,
    Map<String, Object?> row,
  ) {
    final manifest =
        jsonDecode(row['manifest_json'] as String) as Map<String, dynamic>;
    final id = row['id'] as String;
    return _backupItem(context, [
      _numericText('${manifest['id']}'),
      _numericText(
        '${shopTime(s, row['created_at'] as int)} · ${tr(context, 'm57BackupSchema')} ${manifest['schema']} · ${manifest['currency']}',
      ),
      protection(s, id),
      _BackupActionPair(
        children: [
          OutlinedButton(
            onPressed: s.busy
                ? null
                : () => exportBackup(
                    id,
                    BackupExportName.defaultName(
                      createdAt:
                          manifest['createdAt'] as int? ??
                          row['created_at'] as int,
                      timeZone: manifest['timeZone'] as String?,
                    ),
                  ),
            child: Text(tr(context, 'm5Export')),
          ),
          OutlinedButton(
            onPressed: s.busy ? null : () => s.selectLocal(id),
            child: Text(tr(context, 'm5SelectRestore')),
          ),
        ],
      ),
    ]);
  }
}
