import 'dart:async';

import 'package:flutter/material.dart';
import '../../../core/presentation/screen_privacy.dart';
import 'package:provider/provider.dart';
import 'package:qr/qr.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/management_gate.dart';
import '../application/lan_host.dart';
import 'wifi_direct_screen.dart';

class LanHostScreen extends StatelessWidget {
  const LanHostScreen({super.key, this.host});
  final LanHost? host;

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: _HostPanel(host: host ?? context.read<AppServices>().lanHost),
  );
}

class _HostPanel extends StatefulWidget {
  const _HostPanel({required this.host});
  final LanHost host;

  @override
  State<_HostPanel> createState() => _HostPanelState();
}

class _HostPanelState extends State<_HostPanel> {
  late final host = widget.host;
  final operation = TextEditingController();
  List<String> addresses = [];
  String? selected, error, lookup, notice;
  bool busy = false;
  Timer? directStatus;

  @override
  void initState() {
    super.initState();
    unawaited(
      _run(() async {
        addresses = await LanHost.addresses();
        selected = addresses.firstOrNull;
      }),
    );
  }

  Future<void> _run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
      notice = null;
    });
    try {
      await action();
    } catch (e) {
      error = safeError(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _startDirect() => _run(() async {
    final generation = host.access.generation;
    await host.access.authorizeCurrent();
    if (!mounted || generation != host.access.generation) return;
    final title = tr(context, 'm55Direct');
    final notification = tr(context, 'm55DirectHostReady');
    final session = await openWifiDirect(
      context,
      platform: host.platform,
      host: true,
    );
    if (session == null) return;
    var adopted = false;
    try {
      if (!mounted || generation != host.access.generation) return;
      final path = await session.requirePath();
      await host.start(
        path.owner.address,
        direct: session,
        notificationTitle: title,
        notificationText: notification,
      );
      adopted = true;
      directStatus?.cancel();
      directStatus = Timer.periodic(const Duration(seconds: 2), (timer) {
        if (!host.isDirect) {
          timer.cancel();
          if (mounted && host.endpoint == null) {
            setState(() => notice = 'm55DirectDisconnected');
          }
        }
      });
    } finally {
      if (!adopted) await session.close();
    }
  });

  Future<void> _showInvitation() async {
    final invitation = await host.invite();
    if (!mounted || !host.access.isUnlocked) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ManagementGate(child: _InvitationScreen(invitation)),
      ),
    );
  }

  @override
  void dispose() {
    directStatus?.cancel();
    operation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final binding = host.endpoint;
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'm55Host'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(tr(context, 'm55HostHelp')),
          if (busy) const LinearProgressIndicator(),
          if (error != null) Text(tr(context, error!)),
          if (notice != null)
            Semantics(liveRegion: true, child: Text(tr(context, notice!))),
          if (binding == null) ...[
            OutlinedButton(
              onPressed: busy ? null : _startDirect,
              child: Text(tr(context, 'm55DirectHost')),
            ),
            DropdownButtonFormField<String>(
              key: ValueKey(selected),
              initialValue: selected,
              decoration: InputDecoration(labelText: tr(context, 'm55Address')),
              items: [
                for (final address in addresses)
                  DropdownMenuItem(value: address, child: Text(address)),
              ],
              onChanged: busy
                  ? null
                  : (value) => setState(() => selected = value),
            ),
            OutlinedButton(
              onPressed: busy
                  ? null
                  : () => _run(() async {
                      addresses = await LanHost.addresses();
                      selected = addresses.firstOrNull;
                    }),
              child: Text(tr(context, 'm55Refresh')),
            ),
            FilledButton(
              onPressed: busy || selected == null
                  ? null
                  : () => _run(
                      () => host.start(
                        selected!,
                        notificationTitle: tr(
                          context,
                          'm55HostNotificationTitle',
                        ),
                        notificationText: tr(
                          context,
                          'm55HostNotificationText',
                        ),
                      ),
                    ),
              child: Text(tr(context, 'm55Enable')),
            ),
          ] else ...[
            Text(
              '${tr(context, host.isDirect ? 'm55DirectHostReady' : 'm55Online')} · ${binding.address}:${binding.port}',
            ),
            if (host.directOwnerName case final String name
                when name.isNotEmpty)
              Text('${tr(context, 'm55DirectPeerName')} · $name'),
            FilledButton(
              onPressed: busy ? null : () => _run(_showInvitation),
              child: Text(tr(context, 'm55Invite')),
            ),
            OutlinedButton(
              onPressed: busy
                  ? null
                  : () => _run(() async {
                      await host.revoke();
                      notice = 'm55DeviceRevoked';
                    }),
              child: Text(tr(context, 'm55Revoke')),
            ),
            OutlinedButton(
              onPressed: busy
                  ? null
                  : () => _run(() async {
                      directStatus?.cancel();
                      await host.stop();
                    }),
              child: Text(tr(context, 'm55Stop')),
            ),
          ],
          const Divider(),
          TextField(
            controller: operation,
            decoration: InputDecoration(
              labelText: tr(context, 'm55OperationId'),
            ),
          ),
          OutlinedButton(
            onPressed: busy
                ? null
                : () => _run(() async {
                    lookup = await host.reconcile(operation.text.trim()) ?? '';
                  }),
            child: Text(tr(context, 'm55Lookup')),
          ),
          if (lookup != null)
            SelectableText(
              lookup!.isEmpty
                  ? tr(context, 'm55Unknown')
                  : tr(context, lookup!),
            ),
        ],
      ),
    );
  }
}

class _InvitationScreen extends StatelessWidget {
  const _InvitationScreen(this.invitation);
  final String invitation;

  @override
  Widget build(BuildContext context) => ScreenPrivacy(
    child: Scaffold(
      appBar: AppBar(title: Text(tr(context, 'm55Invite'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(tr(context, 'm55InviteHelp')),
          Center(
            child: CustomPaint(
              size: const Size.square(240),
              painter: _InvitationPainter(
                QrImage(
                  QrCode(
                    payload: QrPayload.fromString(invitation),
                    errorCorrectLevel: QrErrorCorrectLevel.medium,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _InvitationPainter extends CustomPainter {
  const _InvitationPainter(this.qr);
  final QrImage qr;

  @override
  void paint(Canvas canvas, Size size) {
    final module = (size.shortestSide / (qr.moduleCount + 8)).floorToDouble();
    final offset = (size.shortestSide - module * qr.moduleCount) / 2;
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final ink = Paint()..color = Colors.black;
    for (var row = 0; row < qr.moduleCount; row++) {
      for (var column = 0; column < qr.moduleCount; column++) {
        if (qr.isDark(row, column)) {
          canvas.drawRect(
            Rect.fromLTWH(
              offset + column * module,
              offset + row * module,
              module,
              module,
            ),
            ink,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_InvitationPainter oldDelegate) => oldDelegate.qr != qr;
}
