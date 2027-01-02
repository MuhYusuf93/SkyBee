import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_services.dart';
import '../../../data/database/schema.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/managed_text_field.dart';
import '../../management/presentation/management_session_provider.dart';

/// Page-sized derived data and local form state only; conditions and notification
/// identity live in AlertService. Denied permission never hides in-app warnings.
class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key, this.notificationsOnly});
  final bool? notificationsOnly;
  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  List<Map<String, Object?>> rows = [];
  bool busy = false, enabled = false, loaded = false, expiryVisible = false;
  String? status;
  final days = TextEditingController(text: '5');
  AppServices? app;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (app == null) {
      app = context.read<AppServices>();
      load();
    }
  }

  Future<void> action(Future<void> Function() work) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await work();
    } catch (_) {
      status = 'm5OperationFailed';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> load({int after = 0}) => action(() async {
    if (!loaded) {
      final config = await app!.alerts.settings();
      enabled = config['notifications_enabled'] == 1;
      days.text = '${config['expiry_warning_days']}';
      loaded = true;
    }
    if (widget.notificationsOnly == true) return;
    expiryVisible = (await app!.settings.featurePolicy()).expiry;
    await app!.alerts.evaluate();
    final result = await app!.alerts.page(after: after);
    if (mounted) rows = result;
  });
  @override
  void dispose() {
    days.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (context.watch<ManagementSessionProvider>().unlocked &&
        !loaded &&
        !busy) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !loaded && !busy) load();
      });
    }
    final legacyExpiryEditor =
        app!.database.schemaVersion < Schema.expiryHandlingVersion;
    return ManagementGate(
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            tr(context, switch (widget.notificationsOnly) {
              true => 'settingsNotifications',
              false => 'settingsInventoryAlerts',
              null => 'm5Alerts',
            }),
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (widget.notificationsOnly != true)
                Text(
                  tr(
                    context,
                    legacyExpiryEditor || expiryVisible
                        ? 'm5AlertsHelp'
                        : 'm574LowStockHelp',
                  ),
                ),
              if (busy)
                LinearProgressIndicator(semanticsLabel: tr(context, 'loading')),
              if (status != null) Text(tr(context, status!)),
              if (legacyExpiryEditor && widget.notificationsOnly != true)
                ManagedTextField(
                  controller: days,
                  enabled: !busy,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: tr(context, 'm5ExpiryDays'),
                  ),
                ),
              if (kIsWeb && widget.notificationsOnly != false)
                Text(tr(context, 'm56WebNativeOnly')),
              if (!kIsWeb && widget.notificationsOnly != false)
                SwitchListTile(
                  title: Text(tr(context, 'm5Notifications')),
                  value: enabled,
                  onChanged: busy
                      ? null
                      : (value) => setState(() => enabled = value),
                ),
              if ((!kIsWeb && widget.notificationsOnly != false) ||
                  (legacyExpiryEditor && widget.notificationsOnly != true))
                FilledButton(
                  onPressed: busy || !loaded
                      ? null
                      : () => action(() async {
                          // Save the user's preference before Android's permission UI locks the
                          // route. Denial leaves derived warnings available, without auto-unlock.
                          await app!.alerts.configure(
                            enabled: widget.notificationsOnly == false
                                ? null
                                : !kIsWeb && enabled,
                            days:
                                widget.notificationsOnly == true ||
                                    !legacyExpiryEditor
                                ? null
                                : int.parse(days.text),
                          );
                          final granted =
                              kIsWeb ||
                              !enabled ||
                              widget.notificationsOnly == false ||
                              await app!.management.systemInteraction(
                                app!.notifications.requestPermission,
                              );
                          status = granted
                              ? 'm5SettingsSaved'
                              : 'm5PermissionDenied';
                          await app!.alerts.evaluate();
                        }),
                  child: Text(tr(context, 'save')),
                ),
              if (widget.notificationsOnly != true) ...[
                Wrap(
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: busy ? null : () => load(),
                      child: Text(tr(context, 'm5FirstPage')),
                    ),
                    if (rows.length == 50)
                      TextButton(
                        onPressed: busy
                            ? null
                            : () => load(
                                after: rows.last['notification_id'] as int,
                              ),
                        child: Text(tr(context, 'm5NextPage')),
                      ),
                  ],
                ),
                if (rows.isEmpty && !busy) Text(tr(context, 'm5NoAlerts')),
                for (final row in rows)
                  Builder(
                    builder: (context) {
                      final body =
                          jsonDecode(row['body_json'] as String)
                              as Map<String, dynamic>;
                      return Card(
                        child: ListTile(
                          title: Text(body['name'] as String),
                          subtitle: Text(
                            row['kind'] == 'expiry'
                                ? '${tr(context, 'm5Expiry')}: ${body['quantity'] ?? '—'} · ${body['firstDate']}'
                                : '${tr(context, 'm5Saleable')}: ${body['saleable']} · ${tr(context, 'm5Minimum')}: ${body['minimum']}',
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
