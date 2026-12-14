import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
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
  static int _nextLease = 0;
  late final String _id = (++_nextLease).toString();
  final bool _android = !kIsWeb && Platform.isAndroid;
  late final AppLifecycleListener _lifecycle;
  bool _requested = false;
  bool _confirmed = false;
  int _revision = 0;

  Future<void> _acquire() async {
    final revision = ++_revision;
    _requested = true;
    try {
      await const KasirPlatform().channelCall('protectedScreen', {
        'id': _id,
        'active': true,
      });
      if (mounted && revision == _revision) {
        setState(() => _confirmed = true);
      }
    } catch (_) {
      // Keep the sensitive content hidden if the native window is unavailable.
      // Resume retries when a window was temporarily detached.
    }
  }

  Future<void> _release() async {
    if (!_requested) return;
    _requested = false;
    try {
      await const KasirPlatform().channelCall('protectedScreen', {
        'id': _id,
        'active': false,
      });
    } catch (_) {
      // Android retains protection if the release could not be delivered.
    }
  }

  void _releaseAfterFrame(int revision) {
    final binding = WidgetsBinding.instance;
    binding.addPostFrameCallback((_) {
      final replacement = binding.platformDispatcher.frameData.frameNumber;
      void onRasterized(List<FrameTiming> frames) {
        if (!frames.any((frame) => frame.frameNumber >= replacement)) return;
        binding.removeTimingsCallback(onRasterized);
        if (revision == _revision) unawaited(_release());
      }

      binding.addTimingsCallback(onRasterized);
      // A later, measured frame also covers an outgoing frame that the engine
      // may have dropped, or already rasterized before the callback registered.
      binding.scheduleFrame();
    });
  }

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        if (!widget.sensitive) return;
        if (_android && state == AppLifecycleState.resumed && !_confirmed) {
          unawaited(_acquire());
        }
        setState(() {});
      },
    );
    if (_android && widget.sensitive) unawaited(_acquire());
  }

  @override
  void didUpdateWidget(ScreenPrivacy oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_android || oldWidget.sensitive == widget.sensitive) return;
    _confirmed = false;
    if (widget.sensitive) {
      unawaited(_acquire());
    } else {
      _releaseAfterFrame(++_revision);
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    if (_requested) _releaseAfterFrame(++_revision);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    final background =
        widget.sensitive &&
        lifecycle != null &&
        lifecycle != AppLifecycleState.resumed;
    final awaitingWindow = widget.sensitive && _android && !_confirmed;
    // A foreground editor may acquire protection on its first input. Offstage
    // hides the new frame without dropping that editor's active IME session.
    return ExcludeFocus(
      excluding: background,
      child: Offstage(
        offstage: background || awaitingWindow,
        child: widget.child,
      ),
    );
  }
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
