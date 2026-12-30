import 'settings_focus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../app/skybee_colors.dart';
import '../../../app/theme.dart';
import '../../../l10n/localization.dart';
import '../../../core/domain/app_error.dart';
import '../domain/appearance_preferences.dart';
import 'appearance_controller.dart';
import 'language_button.dart';
import 'documentation_samples_screen.dart';
import 'locale_provider.dart';

Future<bool> isDocumentationBuild() async {
  if (!const bool.fromEnvironment('KASIR_SKYBEE_DOCUMENTATION_SAMPLES')) {
    return false;
  }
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
  bool saving = false;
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
    final controller = context.read<AppearanceController>();
    final next = draft!.copyWith(zone: controller.preferences.zone);
    if (saving || next == controller.preferences && controller.error == null) {
      return;
    }
    try {
      setState(() {
        saving = true;
        error = null;
      });
      await controller.save(next);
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
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppearanceController>();
    if (draft == null || !initializedAfterLoad && controller.loaded) {
      draft = controller.preferences;
      initializedAfterLoad = controller.loaded;
    }
    final value = draft!.copyWith(zone: controller.preferences.zone);
    final enabled = controller.loaded && !controller.busy && !saving;
    final scheduled = value.theme == AppearanceTheme.scheduled;
    final showSchedulePrerequisite =
        controller.loaded &&
        !scheduled &&
        SettingsFocus.of(context) == 'devices.themeSchedule';
    final scaled = MediaQuery.textScalerOf(context);
    final system = scaled is AppearanceTextScaler ? scaled.system : scaled;
    final brightness = switch (controller.modeFor(value)) {
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
      ThemeMode.system => MediaQuery.platformBrightnessOf(context),
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'appearanceTitle')),
        actions: [
          if (context.read<LocaleProvider?>() != null)
            const LanguageButton(includeAppearance: false),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(tr(context, 'appearanceLocalHelp'))),
                      IconButton(
                        tooltip: tr(context, 'appearanceLocalDetailsTitle'),
                        icon: const Icon(Icons.info_outline),
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (dialog) => AlertDialog(
                            scrollable: true,
                            title: Text(
                              tr(dialog, 'appearanceLocalDetailsTitle'),
                            ),
                            content: Text(tr(dialog, 'appearanceLocalDetails')),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(dialog).pop(),
                                child: Text(tr(dialog, 'close')),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (!controller.loaded)
                    LinearProgressIndicator(
                      semanticsLabel: tr(context, 'loading'),
                    ),
                  const SizedBox(height: 16),
                  SettingsAnchor(
                    id: 'devices.themeSchedule',
                    enabled: showSchedulePrerequisite,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (showSchedulePrerequisite)
                          Text(
                            tr(context, 'settingsThemeSchedulePrerequisite'),
                          ),
                        DropdownButtonFormField<AppearanceTheme>(
                          key: ValueKey('appearance-theme-${value.theme}'),
                          initialValue: value.theme,
                          isExpanded: true,
                          isDense: false,
                          itemHeight: null,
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
                                    AppearanceTheme.system =>
                                      'appearanceSystem',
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
                      isDense: false,
                      itemHeight: null,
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
                          ? (font) => setState(
                              () => draft = value.copyWith(font: font),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 24),
                  SettingsAnchor(
                    id: 'devices.palette',
                    enabled: controller.loaded,
                    child: Semantics(
                      header: true,
                      child: Text(
                        tr(context, 'appearancePalette'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _PaletteChoices(
                    selected: value.palette,
                    brightness: brightness,
                    onChanged: enabled
                        ? (palette) => setState(
                            () => draft = value.copyWith(palette: palette),
                          )
                        : null,
                  ),
                  const SizedBox(height: 16),
                  _AppearancePreview(
                    key: const ValueKey('appearance-draft-preview'),
                    value: value,
                    brightness: brightness,
                    scaler: AppearanceTextScaler(system, value.fontFactor),
                  ),
                  const SizedBox(height: 24),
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
                    Semantics(
                      liveRegion: true,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          tr(context, error ?? controller.error!),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ),
                  FilledButton.icon(
                    key: const ValueKey('appearance-save'),
                    onPressed:
                        enabled &&
                            (value != controller.preferences ||
                                controller.error != null)
                        ? _save
                        : null,
                    icon: saving
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check),
                    label: Text(
                      tr(context, saving ? 'appearanceSaving' : 'save'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PaletteChoices extends StatelessWidget {
  const _PaletteChoices({
    required this.selected,
    required this.brightness,
    required this.onChanged,
  });

  final AppearancePalette selected;
  final Brightness brightness;
  final ValueChanged<AppearancePalette>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: RadioGroup<AppearancePalette>(
        groupValue: selected,
        onChanged: (value) {
          if (value != null) onChanged?.call(value);
        },
        child: Column(
          children: [
            for (final palette in AppearancePalette.values)
              RadioListTile<AppearancePalette>(
                key: ValueKey('appearance-palette-${palette.name}'),
                value: palette,
                enabled: onChanged != null,
                selected: palette == selected,
                selectedTileColor: colors.secondaryContainer,
                title: Text(
                  tr(context, switch (palette) {
                    AppearancePalette.emerald => 'appearancePaletteEmerald',
                    AppearancePalette.oceanBlue => 'appearancePaletteOceanBlue',
                    AppearancePalette.royalIndigo =>
                      'appearancePaletteRoyalIndigo',
                    AppearancePalette.goldenHoney =>
                      'appearancePaletteGoldenHoney',
                    AppearancePalette.plum => 'appearancePalettePlum',
                  }),
                ),
                secondary: ExcludeSemantics(
                  child: Icon(
                    Icons.circle,
                    size: 20,
                    color: paletteColors(palette, brightness).primary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A read-only preview uses the draft theme and system text scale.
class _AppearancePreview extends StatelessWidget {
  const _AppearancePreview({
    super.key,
    required this.value,
    required this.brightness,
    required this.scaler,
  });

  final AppearancePreferences value;
  final Brightness brightness;
  final TextScaler scaler;

  @override
  Widget build(BuildContext context) {
    final theme = kasirTheme(brightness: brightness, palette: value.palette);
    final colors = theme.colorScheme;
    return Theme(
      data: theme,
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: scaler),
        child: Material(
          color: colors.surface,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Text(
                  tr(context, 'appearancePreview'),
                  style: theme.textTheme.titleMedium,
                ),
                Text(
                  tr(
                    context,
                    brightness == Brightness.dark
                        ? 'appearanceDark'
                        : 'appearanceLight',
                  ),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                Builder(
                  builder: (context) => SkyBeeStatus(
                    label: tr(context, 'appearancePreviewReady'),
                    colors: SkyBeeColors.of(context).success,
                    icon: Icons.check_circle_outline,
                  ),
                ),
                DecoratedBox(
                  decoration: ShapeDecoration(
                    color: colors.primary,
                    shape: const StadiumBorder(),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Text(
                      tr(context, 'appearancePreviewAction'),
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: colors.onPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
