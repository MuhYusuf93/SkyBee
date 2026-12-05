import 'package:flutter/foundation.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:kasir_platform/kasir_platform.dart';

/// A window-level lease. Each sensitive overlay owns its own lease so closing
/// it restores ordinary browsing instead of leaving FLAG_SECURE stuck behind.
class ScreenPrivacy extends StatefulWidget {
  const ScreenPrivacy({super.key, required this.child, this.sensitive = true});
  final Widget child;
  final bool sensitive;
  @override
  State<ScreenPrivacy> createState() => _ScreenPrivacyState();
}

class _ScreenPrivacyState extends State<ScreenPrivacy> {
  late final id = identityHashCode(this).toString();
  Future<void> _set(bool active) async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await const KasirPlatform().channelCall('protectedScreen', {
        'id': id,
        'active': active,
        'scope': widget.sensitive ? 'sensitive' : 'browsing',
      });
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    unawaited(_set(true));
  }

  @override
  void didUpdateWidget(ScreenPrivacy oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sensitive != widget.sensitive) unawaited(_set(true));
  }

  @override
  void dispose() {
    unawaited(_set(false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Empty recovery fields may be documented; entering any real text acquires
/// the sensitive lease without making field contents part of provider state.
class SensitiveInputPrivacy extends StatelessWidget {
  const SensitiveInputPrivacy({
    super.key,
    required this.controllers,
    required this.child,
    this.sensitive = false,
  });
  final List<TextEditingController> controllers;
  final Widget child;
  final bool sensitive;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge(controllers),
    builder: (context, _) => ScreenPrivacy(
      sensitive: sensitive || controllers.any((c) => c.text.isNotEmpty),
      child: child,
    ),
  );
}
