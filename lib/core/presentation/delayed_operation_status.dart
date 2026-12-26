import 'dart:async';

import 'package:flutter/material.dart';

/// Keeps the action guard immediate while giving quick operations time to
/// finish before showing an indeterminate progress indicator.
class DelayedOperationStatus extends StatefulWidget {
  const DelayedOperationStatus({
    super.key,
    required this.active,
    required this.label,
    this.detail,
  });

  final bool active;
  final String label;
  final Widget? detail;

  @override
  State<DelayedOperationStatus> createState() => _DelayedOperationStatusState();
}

class _DelayedOperationStatusState extends State<DelayedOperationStatus> {
  Timer? _delay;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    if (widget.active) _start();
  }

  @override
  void didUpdateWidget(DelayedOperationStatus oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active == widget.active) return;
    _delay?.cancel();
    _visible = false;
    if (widget.active) _start();
  }

  void _start() {
    _delay = Timer(const Duration(milliseconds: 400), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _delay?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible || ModalRoute.isCurrentOf(context) == false) {
      return const SizedBox.shrink();
    }
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(semanticsLabel: widget.label),
          ?widget.detail,
        ],
      ),
    );
  }
}
