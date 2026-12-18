import 'settings_focus.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/management_gate.dart';

class OperationalFeedbackScreen extends StatefulWidget {
  const OperationalFeedbackScreen({super.key});

  @override
  State<OperationalFeedbackScreen> createState() =>
      _OperationalFeedbackScreenState();
}

class _OperationalFeedbackScreenState extends State<OperationalFeedbackScreen> {
  bool busy = true;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(
      context.read<AppServices>().feedback.load().then((_) {
        if (mounted) setState(() => busy = false);
      }),
    );
  }

  Future<void> _save({bool? sound, bool? vibration}) async {
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      await context.read<AppServices>().feedback.save(
        sound: sound,
        vibration: vibration,
      );
    } on Object {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final preferences = context.read<AppServices>().feedback;
    return ManagementGate(
      child: Scaffold(
        appBar: AppBar(title: Text(tr(context, 'm571Feedback'))),
        body: SafeArea(
          child: ListView(
            children: [
              SwitchListTile(
                title: SettingsAnchor(
                  id: 'devices.feedback.sound',
                  child: Text(tr(context, 'm571OperationSound')),
                ),
                value: preferences.sound,
                onChanged: busy ? null : (value) => _save(sound: value),
              ),
              SwitchListTile(
                title: SettingsAnchor(
                  id: 'devices.feedback.vibration',
                  child: Text(tr(context, 'm571Vibration')),
                ),
                value: preferences.vibration,
                onChanged: busy ? null : (value) => _save(vibration: value),
              ),
              if (failed)
                ListTile(title: Text(tr(context, 'm3OperationFailed'))),
            ],
          ),
        ),
      ),
    );
  }
}
