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
  String? _error;
  bool _busy = false;
  bool _asOwner = false;
  AttendanceQuickGrant? _grant;
  Timer? _expiry;
  int _viewRevision = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && mounted) {
      setState(_clearVerification);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _expiry?.cancel();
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
    _grant = null;
    _result = null;
    _pin.clear();
  }

  Future<void> _verify() async {
    if (_busy) return;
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
      _expiry = Timer(const Duration(seconds: 30), () {
        if (mounted && _grant == grant) setState(_clearVerification);
      });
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
      if (mounted && view == _viewRevision) setState(() => _result = result);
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
    final grant = _grant;
    final clock = context.read<AppServices>().management.clock;
    final theme = Theme.of(context);
    return ScreenPrivacy(
      child: Scaffold(
        appBar: AppBar(title: Text(tr(context, 'attendanceTitle'))),
        bottomNavigationBar: result == null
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
                          leading: const Icon(Icons.check_circle_outline),
                          iconColor: theme.colorScheme.onPrimaryContainer,
                          textColor: theme.colorScheme.onPrimaryContainer,
                          title: Text(
                            tr(context, 'attendanceRecorded'),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            [
                              tr(
                                context,
                                'attendanceState_${result.state.name}',
                              ),
                              if (result.cashierOpen)
                                tr(context, 'attendanceCashierOpen'),
                              if (result.conflict)
                                tr(context, 'attendanceOwnerReview'),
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
                      onSubmitted: (_) => _pinFocus.requestFocus(),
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
                      onSubmitted: (_) => _verify(),
                      decoration: InputDecoration(
                        labelText: tr(context, 'attendancePin'),
                      ),
                    ),
                  ],
                  if (_busy) const LinearProgressIndicator(),
                  if (_error != null) Text(tr(context, _error!)),
                  if (grant == null)
                    FilledButton(
                      onPressed: _busy ? null : _verify,
                      child: Text(tr(context, 'attendanceVerify')),
                    ),
                  if (grant != null) ...[
                    Text(grant.name),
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
