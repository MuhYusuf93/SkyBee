import 'settings_focus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../l10n/localization.dart';
import '../../../core/domain/app_error.dart';
import '../domain/appearance_preferences.dart';
import 'appearance_controller.dart';
import 'language_button.dart';
import 'documentation_samples_screen.dart';
import 'locale_provider.dart';

Future<bool> isDocumentationBuild() async {
  try {
    final identity = await const MethodChannel(
      'kasir_app/skybee_demo',
    ).invokeMapMethod<String, Object?>('identity');
    return identity?['package'] == 'com.example.kasir_app.skybee' &&
        identity?['debuggable'] == true;
  } catch (_) {
    return false;
  }
}

class AppearanceButton extends StatelessWidget {
  const AppearanceButton({super.key});
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tr(context, 'appearanceTitle'),
    icon: const Icon(Icons.palette_outlined),
    onPressed: () => Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'device-appearance'),
        builder: (_) => const AppearanceScreen(),
      ),
    ),
  );
}

/// Public device-only choices, like language. No owner privilege or store
/// transaction is granted by choosing a theme or screen font.
class AppearanceScreen extends StatefulWidget {
  const AppearanceScreen({super.key});
  @override
  State<AppearanceScreen> createState() => _AppearanceScreenState();
}

class _AppearanceScreenState extends State<AppearanceScreen> {
  AppearancePreferences? draft;
  bool documentation = false;
  bool initializedAfterLoad = false;
  String? error;
  @override
  void initState() {
    super.initState();
    _identity();
  }

  Future<void> _identity() async {
    final allowed = await isDocumentationBuild();
    if (mounted) setState(() => documentation = allowed);
  }

  Future<void> _time(bool light) async {
    final value = light ? draft!.lightStart : draft!.darkStart;
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: value ~/ 60, minute: value % 60),
    );
    if (!mounted || selected == null) return;
    setState(
      () => draft = light
          ? draft!.copyWith(lightStart: selected.hour * 60 + selected.minute)
          : draft!.copyWith(darkStart: selected.hour * 60 + selected.minute),
    );
  }

  String _clock(int value) =>
      TimeOfDay(hour: value ~/ 60, minute: value % 60).format(context);
  Future<void> _save() async {
    try {
      setState(() => error = null);
      await context.read<AppearanceController>().save(draft!);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr(context, 'settingsSaved'))));
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is AppError ? e.message : 'appearanceSaveFailed',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppearanceController>();
    if (draft == null || !initializedAfterLoad && controller.loaded) {
      draft = controller.preferences;
      initializedAfterLoad = controller.loaded;
    }
    draft = draft!.copyWith(zone: controller.preferences.zone);
    final value = draft!;
    final enabled = controller.loaded && !controller.busy;
    final scheduled = value.theme == AppearanceTheme.scheduled;
    final showSchedulePrerequisite =
        controller.loaded &&
        !scheduled &&
        SettingsFocus.of(context) == 'devices.themeSchedule';
    final scaled = MediaQuery.textScalerOf(context);
    final system = scaled is AppearanceTextScaler ? scaled.system : scaled;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'appearanceTitle')),
        actions: [
          if (context.read<LocaleProvider?>() != null)
            const LanguageButton(includeAppearance: false),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(tr(context, 'appearanceLocalHelp')),
            const SizedBox(height: 16),
            SettingsAnchor(
              id: 'devices.themeSchedule',
              enabled: showSchedulePrerequisite,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showSchedulePrerequisite)
                    Text(tr(context, 'settingsThemeSchedulePrerequisite')),
                  DropdownButtonFormField<AppearanceTheme>(
                    key: ValueKey('appearance-theme-${value.theme}'),
                    initialValue: value.theme,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: tr(context, 'appearanceTheme'),
                    ),
                    items: [
                      for (final theme in AppearanceTheme.values)
                        DropdownMenuItem(
                          value: theme,
                          child: Text(
                            tr(context, switch (theme) {
                              AppearanceTheme.light => 'appearanceLight',
                              AppearanceTheme.dark => 'appearanceDark',
                              AppearanceTheme.system => 'appearanceSystem',
                              AppearanceTheme.scheduled =>
                                'appearanceScheduled',
                            }),
                          ),
                        ),
                    ],
                    onChanged: enabled
                        ? (theme) => setState(
                            () => draft = value.copyWith(theme: theme),
                          )
                        : null,
                  ),
                ],
              ),
            ),
            if (scheduled) ...[
              SettingsAnchor(
                id: 'devices.themeSchedule',
                enabled: controller.loaded,
                child: Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: enabled ? () => _time(true) : null,
                      child: Text(
                        '${tr(context, 'appearanceLightStart')}: ${_clock(value.lightStart)}',
                      ),
                    ),
                    OutlinedButton(
                      onPressed: enabled ? () => _time(false) : null,
                      child: Text(
                        '${tr(context, 'appearanceDarkStart')}: ${_clock(value.darkStart)}',
                      ),
                    ),
                  ],
                ),
              ),
              Text('${tr(context, 'appearanceZone')}: ${value.zone}'),
            ],
            const SizedBox(height: 20),
            SettingsAnchor(
              id: 'devices.font',
              child: DropdownButtonFormField<AppearanceFont>(
                key: ValueKey('appearance-font-${value.font}'),
                initialValue: value.font,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: tr(context, 'appearanceFont'),
                ),
                items: [
                  for (final font in AppearanceFont.values)
                    DropdownMenuItem(
                      value: font,
                      child: Text(
                        tr(context, switch (font) {
                          AppearanceFont.small => 'appearanceSmall',
                          AppearanceFont.medium => 'appearanceMedium',
                          AppearanceFont.large => 'appearanceLarge',
                        }),
                      ),
                    ),
                ],
                onChanged: enabled
                    ? (font) =>
                          setState(() => draft = value.copyWith(font: font))
                    : null,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text(
                tr(context, 'appearancePreview'),
                textScaler: AppearanceTextScaler(system, value.fontFactor),
              ),
            ),
            if (documentation)
              OutlinedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const DocumentationSamplesScreen(),
                  ),
                ),
                child: Text(tr(context, 'documentationSamples')),
              ),
            if (error != null || controller.error != null)
              Text(
                tr(context, error ?? controller.error!),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            FilledButton(
              onPressed: enabled ? _save : null,
              child: Text(tr(context, 'save')),
            ),
          ],
        ),
      ),
    );
  }
}
