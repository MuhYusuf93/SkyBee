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
  String? _retryKey;
  (String, AttendanceAction, bool)? _intent;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _pin.clear();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _identity.dispose();
    _pin.dispose();
    _pinFocus.dispose();
    super.dispose();
  }

  Future<void> _submit(AttendanceAction action) async {
    if (_busy) return;
    final service = context.read<AppServices>().attendance;
    final identity = _identity.text.trim();
    final intent = (identity, action, _asOwner);
    if (intent != _intent) {
      _intent = intent;
      _retryKey = const IdGenerator().next().value;
    }
    final key = _retryKey!;
    final pin = _pin.text;
    _pin.clear();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = _asOwner
          ? await service.recordOwner(action: action, operationKey: key)
          : await service.recordSelf(
              identity: identity,
              pin: pin,
              action: action,
              operationKey: key,
            );
      if (!mounted) return;
      setState(() {
        _result = result;
        _intent = null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = safeError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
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
      _identity.text = accepted!;
      _result = null;
      _pin.clear();
    });
    _pinFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final actions = switch (result?.state) {
      AttendanceState.working => [
        AttendanceAction.breakStart,
        AttendanceAction.leave,
      ],
      AttendanceState.resting => [AttendanceAction.breakEnd],
      AttendanceState.closed ||
      AttendanceState.reversed => [AttendanceAction.arrive],
      null => AttendanceAction.values,
    };
    return ScreenPrivacy(
      child: Scaffold(
        appBar: AppBar(title: Text(tr(context, 'attendanceTitle'))),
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
                              _result = null;
                              _pin.clear();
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
                      onChanged: (_) {
                        if (_result != null) setState(() => _result = null);
                      },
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
                      decoration: InputDecoration(
                        labelText: tr(context, 'attendancePin'),
                      ),
                    ),
                  ],
                  if (_busy) const LinearProgressIndicator(),
                  if (_error != null) Text(tr(context, _error!)),
                  if (result != null) ...[
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        tr(context, 'attendanceState_${result.state.name}'),
                      ),
                    ),
                    if (result.cashierOpen)
                      Text(tr(context, 'attendanceCashierOpen')),
                    if (result.conflict)
                      Text(tr(context, 'attendanceOwnerReview')),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() => _result = null),
                      child: Text(tr(context, 'attendanceShowActions')),
                    ),
                  ],
                  for (final action in actions)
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
