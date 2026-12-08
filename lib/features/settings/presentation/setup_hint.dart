import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../l10n/localization.dart';
import '../application/settings_service.dart';

class SetupHintCard extends StatefulWidget {
  const SetupHintCard({super.key, required this.hint, required this.message});

  final SetupHint hint;
  final String message;

  @override
  State<SetupHintCard> createState() => _SetupHintCardState();
}

class _SetupHintCardState extends State<SetupHintCard> {
  bool visible = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final show = await context.read<AppServices>().settings.setupHintVisible(
        widget.hint,
      );
      if (mounted && show) setState(() => visible = true);
    } on Object {
      // Help remains optional if settings storage is temporarily unavailable.
    }
  }

  Future<void> _dismiss() async {
    final settings = context.read<AppServices>().settings;
    setState(() => visible = false);
    try {
      await settings.setupHintVisible(widget.hint, dismiss: true);
    } on Object {
      // The local dismissal still applies for this visit.
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    return Card(
      child: ListTile(
        leading: const Icon(Icons.info_outline),
        title: Text(tr(context, widget.message)),
        trailing: IconButton(
          tooltip: tr(context, 'storeProfileDismissGuide'),
          icon: const Icon(Icons.close),
          onPressed: _dismiss,
        ),
      ),
    );
  }
}
