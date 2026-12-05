import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kasir_platform/kasir_platform.dart';

import '../../../core/domain/app_error.dart';
import '../../../l10n/localization.dart';
import '../application/wifi_direct.dart';

/// Android discovery and approval precede the separate SkyBee invitation.
Future<WifiDirectSession?> openWifiDirect(
  BuildContext context, {
  required KasirPlatform platform,
  required bool host,
}) => Navigator.of(context).push<WifiDirectSession>(
  MaterialPageRoute(
    builder: (_) => _WifiDirectScreen(platform: platform, host: host),
  ),
);

class _WifiDirectScreen extends StatefulWidget {
  const _WifiDirectScreen({required this.platform, required this.host});
  final KasirPlatform platform;
  final bool host;

  @override
  State<_WifiDirectScreen> createState() => _WifiDirectScreenState();
}

class _WifiDirectScreenState extends State<_WifiDirectScreen> {
  late final session = WifiDirectSession(widget.platform, host: widget.host);
  List<({String id, String name})> peers = [];
  String state = 'm55DirectPreparing';
  bool transferred = false;
  bool failed = false;
  bool waiting = false;
  final timeout = const Duration(seconds: 90);

  @override
  void initState() {
    super.initState();
    unawaited(_begin());
  }

  Future<void> _begin() async {
    try {
      await session.begin();
      if (!mounted) return;
      if (widget.host) {
        await _waitForPath();
        return;
      }
      setState(() => state = 'm55DirectDiscovering');
      final clock = Stopwatch()..start();
      while (mounted && !waiting && clock.elapsed < timeout) {
        final found = await session.peers();
        if (!mounted || waiting) return;
        setState(() => peers = found);
        await Future<void>.delayed(const Duration(seconds: 1));
      }
      if (mounted && !waiting) {
        await _failure(const AppError('m55DirectTimeout'));
      }
    } catch (error) {
      await _failure(error);
    }
  }

  Future<void> _connect(String peer) async {
    if (waiting) return;
    setState(() {
      waiting = true;
      state = 'm55DirectApproval';
    });
    try {
      await session.connect(peer);
      await _waitForPath();
    } catch (error) {
      await _failure(error);
    }
  }

  Future<void> _waitForPath() async {
    final clock = Stopwatch()..start();
    while (mounted && clock.elapsed < timeout) {
      final path = await session.path();
      if (!mounted) return;
      if (path != null) {
        transferred = true;
        Navigator.pop(context, session);
        return;
      }
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    if (mounted) throw const AppError('m55DirectTimeout');
  }

  Future<void> _failure(Object error) async {
    await _release();
    if (!mounted) return;
    setState(() {
      failed = true;
      state = error is AppError ? error.message : 'm55DirectFailed';
    });
  }

  Future<void> _release() async {
    try {
      await session.close();
    } catch (_) {
      // Native best-effort teardown is independent of the shop workspace.
    }
  }

  @override
  void dispose() {
    if (!transferred) unawaited(_release());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(context, 'm55Direct'))),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(tr(context, 'm55DirectHelp')),
        const SizedBox(height: 12),
        Semantics(liveRegion: true, child: Text(tr(context, state))),
        if (!failed) const LinearProgressIndicator(),
        if (!failed && !waiting)
          for (final peer in peers)
            ListTile(
              title: Text(peer.name.isEmpty ? peer.id : peer.name),
              subtitle: peer.name.isEmpty ? null : Text(peer.id),
              onTap: () => _connect(peer.id),
            ),
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr(context, failed ? 'm55DirectBack' : 'cancel')),
        ),
      ],
    ),
  );
}
