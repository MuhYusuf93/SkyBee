import 'package:flutter/foundation.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:async';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';
import 'management_session_provider.dart';
import '../../../core/presentation/screen_privacy.dart';
import 'pin_screen.dart';
import '../../settings/presentation/language_button.dart';
import '../domain/management_role.dart';
import 'management_navigation.dart';
import '../../cashier_lock/presentation/cashier_lock_navigator.dart';

/// Hides protected routes immediately on background/timeout. Service checks
/// still enforce authorization for pending/queued actions independently.
class ManagementGate extends StatefulWidget {
  const ManagementGate({
    super.key,
    required this.child,
    this.capability = ManagementCapability.owner,
  });
  final Widget child;
  final ManagementCapability capability;
  @override
  State<ManagementGate> createState() => _ManagementGateState();
}

class _ManagementGateState extends State<ManagementGate> {
  bool _opened = false;
  CashierLockNavigator? _cashierNavigator;
  ModalRoute<dynamic>? _route;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    final controller = context.read<CashierLockNavigator?>();
    if (_route == route && _cashierNavigator == controller) return;
    if (_route != null) {
      _cashierNavigator?.unregisterManagementRoute(_route!, this);
    }
    _route = route;
    _cashierNavigator = controller;
    if (route != null) controller?.registerManagementRoute(route, this);
  }

  late final String _privacyId = identityHashCode(this).toString();
  Future<void> _privacy(bool active) async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await const KasirPlatform().channelCall('protectedScreen', {
        'id': _privacyId,
        'active': active,
        'scope': 'browsing',
      });
    } catch (_) {
      /* Lifecycle redaction remains enforced if no native window exists. */
    }
  }

  @override
  void initState() {
    super.initState();
    unawaited(_privacy(true));
  }

  @override
  void dispose() {
    if (_route != null) {
      _cashierNavigator?.unregisterManagementRoute(_route!, this);
    }
    unawaited(_privacy(false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Selector<ManagementSessionProvider, (bool, bool)>(
        selector: (_, state) => (
          state.unlocked &&
              (widget.capability.permitsWarehouse ||
                  state.service.role == ManagementRole.owner),
          state.obscured,
        ),
        builder: (context, status, _) {
          final (unlocked, obscured) = status;
          if (unlocked) _opened = true;
          return ScreenPrivacy(
            sensitive: !unlocked,
            child: PopScope(
              canPop: unlocked,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop && !unlocked && !obscured) {
                  requestManagementExit(context);
                }
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_opened)
                    Offstage(
                      offstage: !unlocked,
                      child: TickerMode(
                        enabled: unlocked,
                        child: ExcludeSemantics(
                          excluding: !unlocked,
                          child: ExcludeFocus(
                            excluding: !unlocked,
                            child: AbsorbPointer(
                              absorbing: !unlocked,
                              child: Listener(
                                onPointerDown: (_) => context
                                    .read<ManagementSessionProvider>()
                                    .activity(),
                                child: Focus(
                                  onKeyEvent: (_, _) {
                                    context
                                        .read<ManagementSessionProvider>()
                                        .activity();
                                    return KeyEventResult.ignored;
                                  },
                                  child: widget.child,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (obscured)
                    ColoredBox(color: Theme.of(context).colorScheme.surface)
                  else if (!unlocked)
                    Scaffold(
                      key: const ValueKey('management-locked'),
                      appBar: AppBar(
                        actions: const [LanguageButton()],
                        title: Text(tr(context, 'managementLocked')),
                      ),
                      body: Center(
                        child: FilledButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute<bool>(
                              builder: (_) => PinScreen(
                                role: widget.capability.permitsWarehouse
                                    ? context
                                          .read<ManagementSessionProvider>()
                                          .service
                                          .lastRole
                                    : ManagementRole.owner,
                              ),
                            ),
                          ),
                          child: Text(tr(context, 'enterPinAgain')),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      );
}
