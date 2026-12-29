import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/presentation/screen_privacy.dart';
import '../../../l10n/localization.dart';
import '../application/attendance_service.dart';
import '../domain/work_attendance.dart';
import '../../barcode/domain/barcode_camera.dart';
import '../../barcode/presentation/barcode_scanner_screen.dart';

String attendanceActionKey(AttendanceAction action) => switch (action) {
  AttendanceAction.arrive => 'attendanceArrive',
  AttendanceAction.breakStart => 'attendanceBreakStart',
  AttendanceAction.breakEnd => 'attendanceBreakEnd',
  AttendanceAction.leave => 'attendanceLeave',
};

/// Scanner Enter only advances focus. A visible action explicitly commits one
/// attendance event and the route never transfers a PIN or role to the caller.
class AttendanceQuickScreen extends StatefulWidget {
  const AttendanceQuickScreen({super.key, this.owner = false});
  final bool owner;

  @override
  State<AttendanceQuickScreen> createState() => _AttendanceQuickScreenState();
}

class _AttendanceQuickScreenState extends State<AttendanceQuickScreen>
    with WidgetsBindingObserver {
  final _identity = TextEditingController();
  final _pin = TextEditingController();
  final _pinFocus = FocusNode();
  AttendanceResult? _result;
  AttendanceAction? _savedAction;
  String? _error;
  bool _busy = false;
  bool _asOwner = false;
  AttendanceQuickGrant? _grant;
  Timer? _expiry;
  Timer? _feedback;
  late final StreamSubscription<Object?> _databaseChanges;
  late final StreamSubscription<int> _ownerChanges;
  int _secondsLeft = 0;
  int _viewRevision = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final app = context.read<AppServices>();
    _databaseChanges = app.database.replacements.listen((_) => _invalidate());
    _ownerChanges = app.management.sessionChanges.listen((_) {
      if (_asOwner) _invalidate();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && mounted) {
      _invalidate();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _expiry?.cancel();
    _feedback?.cancel();
    unawaited(_databaseChanges.cancel());
    unawaited(_ownerChanges.cancel());
    _grant?.cancel();
    _identity.dispose();
    _pin.dispose();
    _pinFocus.dispose();
    super.dispose();
  }

  void _clearVerification() {
    _viewRevision++;
    _grant?.cancel();
    _expiry?.cancel();
    _feedback?.cancel();
    _grant = null;
    _result = null;
    _savedAction = null;
    _error = null;
    _pin.clear();
  }

  void _invalidate() {
    if (!mounted) return;
    setState(() {
      _clearVerification();
      _identity.clear();
    });
  }

  void _updateCountdown(AttendanceQuickGrant grant) {
    if (!mounted || !identical(_grant, grant)) return;
    final left = grant.remainingMilliseconds;
    if (left <= 0) {
      setState(() {
        _clearVerification();
        _error = 'attendanceVerificationExpired';
      });
      return;
    }
    final seconds = (left + 999) ~/ 1000;
    if (_secondsLeft != seconds) setState(() => _secondsLeft = seconds);
    _expiry = Timer(
      Duration(milliseconds: left - (seconds - 1) * 1000),
      () => _updateCountdown(grant),
    );
  }

  Future<void> _verify() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final service = context.read<AppServices>().attendance;
    final pin = _pin.text;
    setState(() {
      _clearVerification();
      _busy = true;
      _error = null;
    });
    final view = _viewRevision;
    try {
      final grant = await service.verifyQuick(
        identity: _identity.text,
        pin: pin,
        asOwner: _asOwner,
      );
      if (!mounted || view != _viewRevision) {
        grant.cancel();
        return;
      }
      setState(() => _grant = grant);
      _updateCountdown(grant);
    } catch (error) {
      if (mounted && view == _viewRevision) {
        setState(() => _error = safeError(error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit(AttendanceAction action) async {
    final grant = _grant;
    if (_busy || grant == null) return;
    if (grant.remainingMilliseconds <= 0) {
      _expiry?.cancel();
      _updateCountdown(grant);
      return;
    }
    FocusScope.of(context).unfocus();
    final service = context.read<AppServices>().attendance;
    final view = _viewRevision;
    _expiry?.cancel();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await service.commitQuick(
        grant,
        action,
        const IdGenerator().next().value,
      );
      if (mounted && view == _viewRevision) {
        setState(() {
          _identity.clear();
          _pin.clear();
          _result = result;
          _savedAction = action;
        });
        _feedback = Timer(const Duration(seconds: 5), () {
          if (mounted && view == _viewRevision) {
            setState(() => _savedAction = null);
          }
        });
      }
    } catch (error) {
      if (mounted && view == _viewRevision) {
        setState(() => _error = safeError(error));
      }
    } finally {
      if (mounted) {
        setState(() {
          if (_grant == grant) _grant = null;
          _busy = false;
        });
      }
    }
  }

  Future<void> _scan() async {
    final app = context.read<AppServices>();
    final generation = app.database.generation;
    String? accepted;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (scanner) => BarcodeScannerScreen(
          attendanceOnly: true,
          lookup: (code, confirm) async {
            confirm();
            if (!attendanceCardToken.hasMatch(code)) {
              return const BarcodeFeedback('attendanceCredentialInvalid');
            }
            accepted = code;
            return const BarcodeFeedback(
              'm53CameraSelectedCode',
              success: true,
            );
          },
          onAccepted: () => Navigator.of(scanner).pop(),
        ),
      ),
    );
    if (!mounted || accepted == null || generation != app.database.generation) {
      return;
    }
    setState(() {
      _clearVerification();
      _identity.text = accepted!;
    });
    _pinFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final savedAction = _savedAction;
    final warnings = [
      if (result?.cashierOpen == true) tr(context, 'attendanceCashierOpen'),
      if (result?.conflict == true) tr(context, 'attendanceOwnerReview'),
    ];
    final grant = _grant;
    final clock = context.read<AppServices>().management.clock;
    final theme = Theme.of(context);
    return ScreenPrivacy(
      child: Scaffold(
        appBar: AppBar(title: Text(tr(context, 'attendanceTitle'))),
        bottomNavigationBar: savedAction == null && warnings.isEmpty
            ? null
            : SafeArea(
                minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Semantics(
                      liveRegion: true,
                      child: Card(
                        color: theme.colorScheme.primaryContainer,
                        child: ListTile(
                          leading: Icon(
                            savedAction == null
                                ? Icons.info_outline
                                : Icons.check_circle_outline,
                          ),
                          iconColor: theme.colorScheme.onPrimaryContainer,
                          textColor: theme.colorScheme.onPrimaryContainer,
                          title: Text(
                            savedAction == null
                                ? warnings.first
                                : tr(context, switch (savedAction) {
                                    AttendanceAction.arrive =>
                                      'attendanceArrivalRecorded',
                                    AttendanceAction.leave =>
                                      'attendanceDepartureRecorded',
                                    AttendanceAction.breakStart =>
                                      'attendanceBreakStartRecorded',
                                    AttendanceAction.breakEnd =>
                                      'attendanceBreakEndRecorded',
                                  }),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: savedAction == null && warnings.length == 1
                              ? null
                              : Text(
                                  [
                                    if (savedAction != null && result != null)
                                      tr(
                                        context,
                                        'attendanceState_${result.state.name}',
                                      ),
                                    ...warnings.skip(
                                      savedAction == null ? 1 : 0,
                                    ),
                                  ].join('\n'),
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (widget.owner)
                    SwitchListTile(
                      value: _asOwner,
                      title: Text(tr(context, 'attendanceAsOwner')),
                      onChanged: _busy
                          ? null
                          : (value) => setState(() {
                              _asOwner = value;
                              _clearVerification();
                            }),
                    ),
                  if (!_asOwner) ...[
                    TextField(
                      autofocus: true,
                      enabled: !_busy,
                      controller: _identity,
                      autocorrect: false,
                      maxLength: 80,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: tr(context, 'attendanceCodeOrCard'),
                        prefixIcon: const Icon(Icons.badge_outlined),
                        suffixIcon:
                            !kIsWeb &&
                                defaultTargetPlatform == TargetPlatform.android
                            ? IconButton(
                                tooltip: tr(context, 'm53CameraScan'),
                                icon: const Icon(
                                  Icons.document_scanner_outlined,
                                ),
                                onPressed: _busy ? null : _scan,
                              )
                            : null,
                      ),
                      onChanged: (_) => setState(_clearVerification),
                      onEditingComplete: () {
                        final value = _identity.text.trim();
                        // An employee code is at most 32 characters. If Enter
                        // arrives before a longer card is complete, leave its
                        // remaining characters in the identity field.
                        if (value.length <= 32 ||
                            attendanceCardToken.hasMatch(value)) {
                          _pinFocus.requestFocus();
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _pin,
                      focusNode: _pinFocus,
                      enabled: !_busy,
                      obscureText: true,
                      enableSuggestions: false,
                      autocorrect: false,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      maxLength: 10,
                      onSubmitted: (pin) {
                        if (pin.isNotEmpty) _verify();
                      },
                      decoration: InputDecoration(
                        labelText: tr(context, 'attendancePin'),
                      ),
                    ),
                  ],
                  if (_busy) const LinearProgressIndicator(),
                  if (_error != null)
                    Semantics(
                      liveRegion: true,
                      child: Text(tr(context, _error!)),
                    ),
                  if (grant == null)
                    FilledButton(
                      onPressed: _busy ? null : _verify,
                      child: Text(tr(context, 'attendanceVerify')),
                    ),
                  if (grant != null) ...[
                    Semantics(
                      liveRegion: true,
                      child: Row(
                        children: [
                          const Icon(Icons.verified_outlined),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              tr(context, 'attendanceVerificationSucceeded'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(grant.name),
                    if (!_busy)
                      Text(
                        AppLocalizations.of(
                          context,
                        )!.attendanceVerificationRemaining(_secondsLeft),
                      ),
                    Text(
                      '${clock.displayTime(grant.at, grant.zone)} (${grant.zone})',
                    ),
                    if (grant.state != null)
                      Text(tr(context, 'attendanceState_${grant.state!.name}')),
                    for (final shift in grant.schedule)
                      Text(
                        '${shift.shift.label} · ${clock.displayTime(shift.start, grant.zone)} – ${clock.displayTime(shift.end, grant.zone)}',
                      ),
                  ],
                  for (final action
                      in grant?.actions ?? const <AttendanceAction>[])
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: FilledButton(
                        onPressed: _busy ? null : () => _submit(action),
                        child: Text(tr(context, attendanceActionKey(action))),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AttendanceShortcut extends StatelessWidget {
  const AttendanceShortcut({
    super.key,
    this.owner = false,
    this.compact = false,
  });
  final bool owner, compact;

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppServices>();
    return FutureBuilder(
      future: app.attendance.shortcutVisible(),
      builder: (context, visible) {
        if (visible.data != true) return const SizedBox.shrink();
        void open() => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => AttendanceQuickScreen(owner: owner),
          ),
        );
        return compact
            ? IconButton(
                tooltip: tr(context, 'attendanceTitle'),
                onPressed: open,
                icon: const Icon(Icons.punch_clock_outlined),
              )
            : ListTile(
                leading: const Icon(Icons.punch_clock_outlined),
                title: Text(tr(context, 'attendanceTitle')),
                onTap: open,
              );
      },
    );
  }
}
