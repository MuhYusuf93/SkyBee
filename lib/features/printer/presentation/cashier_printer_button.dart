import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../app/skybee_colors.dart';
import '../../../l10n/localization.dart';
import '../application/printer_settings_service.dart';
import 'printer_settings_screen.dart';

/// Observes active Android printer links for the cashier route.
class CashierPrinterButton extends StatefulWidget {
  const CashierPrinterButton({super.key, this.style});

  final ButtonStyle? style;

  @override
  State<CashierPrinterButton> createState() => _CashierPrinterButtonState();
}

class _CashierPrinterButtonState extends State<CashierPrinterButton>
    with WidgetsBindingObserver {
  bool get _native =>
      !kIsWeb &&
      (Platform.isAndroid ||
          (kDebugMode &&
              debugDefaultTargetPlatformOverride == TargetPlatform.android));
  StreamSubscription<void>? _changes;
  PrinterConnectionState _state = PrinterConnectionState.unknown;
  String? _transport;
  int _revision = 0;
  bool _current = false;
  bool get _foreground {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    return lifecycle == null || lifecycle == AppLifecycleState.resumed;
  }

  @override
  void initState() {
    super.initState();
    if (!_native) return;
    WidgetsBinding.instance.addObserver(this);
    _changes = context
        .read<AppServices>()
        .cashierPrinters
        .connectionChanges
        .listen((_) => _invalidate(), onError: (Object _) => _invalidate());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_native) return;
    final current = ModalRoute.isCurrentOf(context) ?? true;
    if (current == _current) return;
    _current = current;
    _revision++;
    _state = PrinterConnectionState.unknown;
    unawaited(_refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _invalidate();

  void _invalidate() {
    _revision++;
    if (_state != PrinterConnectionState.unknown) {
      setState(() => _state = PrinterConnectionState.unknown);
    }
    unawaited(_refresh());
  }

  Future<void> _refresh() async {
    if (!_current || !_foreground) return;
    final revision = _revision;
    try {
      final snapshot = await context
          .read<AppServices>()
          .cashierPrinters
          .selectedConnection();
      if (!mounted || revision != _revision) return;
      setState(() {
        _state = snapshot.state;
        _transport = snapshot.transport;
      });
    } on Object {
      // The indicator starts unknown if the database is closing or unreadable.
    }
  }

  @override
  void dispose() {
    if (_native) WidgetsBinding.instance.removeObserver(this);
    unawaited(_changes?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const printer = Icon(Icons.print_outlined);
    final colors = Theme.of(context).colorScheme;
    final roles = SkyBeeColors.of(context);
    final status = switch (_state) {
      PrinterConnectionState.unregistered => 'm572PrinterUnregistered',
      PrinterConnectionState.unselected => 'm572PrinterUnselected',
      PrinterConnectionState.disconnected => 'm56PrinterDisconnected',
      PrinterConnectionState.bluetoothDisabled => 'm5BluetoothDisabled',
      PrinterConnectionState.connecting => 'm5Connecting',
      PrinterConnectionState.connected => 'm5Connected',
      PrinterConnectionState.unknown => 'm572PrinterUnknown',
    };
    final icon = switch (_state) {
      PrinterConnectionState.unregistered => Badge(
        backgroundColor: colors.primary,
        label: Icon(Icons.add, color: colors.onPrimary, size: 12),
        child: printer,
      ),
      PrinterConnectionState.unselected => Badge(
        backgroundColor: roles.neutral.surface,
        label: Icon(Icons.remove, color: roles.neutral.ink, size: 12),
        child: printer,
      ),
      PrinterConnectionState.disconnected ||
      PrinterConnectionState.bluetoothDisabled => Badge(
        backgroundColor: roles.warning.surface,
        label: Icon(Icons.priority_high, color: roles.warning.ink, size: 12),
        child: printer,
      ),
      PrinterConnectionState.connected => Badge(
        backgroundColor: roles.success.surface,
        label: Icon(Icons.check, color: roles.success.ink, size: 12),
        child: printer,
      ),
      PrinterConnectionState.connecting => const Badge(
        backgroundColor: Colors.transparent,
        label: SizedBox.square(
          dimension: 12,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        child: printer,
      ),
      PrinterConnectionState.unknown => printer,
    };
    return IconButton.outlined(
      style: widget.style,
      tooltip:
          '${tr(context, 'm51PrinterTitle')} · '
          '${tr(context, _native ? status : 'm56WebNativeOnly')}',
      onPressed: () => Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => PrinterSettingsScreen(
            publicAccess: true,
            initialTransport: _transport ?? 'bluetooth',
          ),
        ),
      ),
      icon: ExcludeSemantics(child: icon),
    );
  }
}
