import 'package:flutter/material.dart';

import '../features/settings/domain/appearance_preferences.dart';
import 'skybee_colors.dart';

final _themes = <(AppearancePalette, Brightness), ThemeData>{};

/// Build each pair once. Theme changes retain the navigator and feature state.
ThemeData kasirTheme({
  Brightness brightness = Brightness.dark,
  AppearancePalette palette = AppearancePalette.emerald,
}) => _themes.putIfAbsent((
  palette,
  brightness,
), () => _buildTheme(brightness, palette));

({Color primary, Color onPrimary, Color container}) paletteColors(
  AppearancePalette palette,
  Brightness brightness,
) {
  final dark = brightness == Brightness.dark;
  final (primary, onPrimary, container) = switch (palette) {
    AppearancePalette.emerald =>
      dark
          ? (0xff79d9b1, 0xff082d21, 0xff254538)
          : (0xff146149, 0xffffffff, 0xffe5f5ea),
    AppearancePalette.oceanBlue =>
      dark
          ? (0xff8cc1ff, 0xff082b52, 0xff233f60)
          : (0xff1759a6, 0xffffffff, 0xffe7f1ff),
    AppearancePalette.royalIndigo =>
      dark
          ? (0xffb7b3ff, 0xff24194f, 0xff3c3662)
          : (0xff5146a8, 0xffffffff, 0xffeeecff),
    AppearancePalette.goldenHoney =>
      dark
          ? (0xfff2c17b, 0xff392307, 0xff493a2d)
          : (0xff875015, 0xffffffff, 0xfffff2db),
    AppearancePalette.plum =>
      dark
          ? (0xffeab2da, 0xff482039, 0xff4d3448)
          : (0xff863d70, 0xffffffff, 0xfff8e9f3),
  };
  return (
    primary: Color(primary),
    onPrimary: Color(onPrimary),
    container: Color(container),
  );
}

ThemeData _buildTheme(Brightness brightness, AppearancePalette palette) {
  final dark = brightness == Brightness.dark;
  final canvas = dark ? const Color(0xff10161d) : const Color(0xffe8edf2);
  final surface = dark ? const Color(0xff202a35) : Colors.white;
  final low = dark ? const Color(0xff1a232d) : const Color(0xfff8fafc);
  final high = dark ? const Color(0xff283441) : const Color(0xffeff3f7);
  final highest = dark ? const Color(0xff303c49) : const Color(0xffe3e9ef);
  final ink = dark ? const Color(0xfff1f5f9) : const Color(0xff14212b);
  final muted = dark ? const Color(0xffbecbd8) : const Color(0xff465465);
  // The darker light-mode edge clears 3:1 even against the highest surface.
  final edge = dark ? const Color(0xff8899ab) : const Color(0xff687785);
  final divider = dark ? const Color(0xff3e4b58) : const Color(0xffcbd5df);
  final accents = paletteColors(palette, brightness);
  final roles = dark ? SkyBeeColors.dark : SkyBeeColors.light;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: accents.primary,
        brightness: brightness,
      ).copyWith(
        primary: accents.primary,
        onPrimary: accents.onPrimary,
        primaryContainer: accents.container,
        onPrimaryContainer: ink,
        surface: surface,
        surfaceBright: dark ? highest : surface,
        surfaceDim: dark ? canvas : highest,
        onSurface: ink,
        onSurfaceVariant: muted,
        surfaceContainerLowest: canvas,
        surfaceContainerLow: low,
        surfaceContainer: surface,
        surfaceContainerHigh: high,
        surfaceContainerHighest: highest,
        secondary: muted,
        onSecondary: dark ? canvas : Colors.white,
        secondaryContainer: accents.container,
        onSecondaryContainer: ink,
        tertiary: roles.information.ink,
        onTertiary: dark ? canvas : Colors.white,
        tertiaryContainer: roles.information.surface,
        onTertiaryContainer: roles.information.ink,
        error: roles.danger.ink,
        onError: dark ? const Color(0xff39151d) : Colors.white,
        errorContainer: roles.danger.surface,
        onErrorContainer: roles.danger.ink,
        outline: edge,
        outlineVariant: divider,
        surfaceTint: Colors.transparent,
        inverseSurface: dark
            ? const Color(0xffe8edf2)
            : const Color(0xff202a35),
        onInverseSurface: dark
            ? const Color(0xff14212b)
            : const Color(0xfff1f5f9),
        inversePrimary: paletteColors(
          palette,
          dark ? Brightness.light : Brightness.dark,
        ).primary,
      );
  final fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(9),
    borderSide: BorderSide(color: edge),
  );
  const control = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(12)),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    extensions: [roles],
    scaffoldBackgroundColor: canvas,
    appBarTheme: AppBarTheme(
      backgroundColor: surface,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: Border(bottom: BorderSide(color: divider)),
    ),
    cardTheme: const CardThemeData(
      elevation: 0,
      margin: EdgeInsets.all(4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(15)),
      ),
    ).copyWith(color: surface),
    dialogTheme: DialogThemeData(
      backgroundColor: high,
      surfaceTintColor: Colors.transparent,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface,
      modalBackgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: false,
    ),
    dividerTheme: DividerThemeData(color: divider),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: low,
      border: fieldBorder,
      enabledBorder: fieldBorder,
      disabledBorder: fieldBorder.copyWith(
        borderSide: BorderSide(color: divider),
      ),
      focusedBorder: fieldBorder.copyWith(
        borderSide: BorderSide(color: accents.primary, width: 2),
      ),
      errorBorder: fieldBorder.copyWith(
        borderSide: BorderSide(color: scheme.error),
      ),
      focusedErrorBorder: fieldBorder.copyWith(
        borderSide: BorderSide(color: scheme.error, width: 2),
      ),
    ),
    materialTapTargetSize: MaterialTapTargetSize.padded,
    textTheme: const TextTheme(
      bodyMedium: TextStyle(fontSize: 16),
      bodyLarge: TextStyle(fontSize: 16),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style:
          FilledButton.styleFrom(
            minimumSize: const Size(48, 48),
            shape: control,
          ).copyWith(
            side: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.focused)
                  ? BorderSide(color: accents.onPrimary, width: 2)
                  : null,
            ),
          ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style:
          OutlinedButton.styleFrom(
            minimumSize: const Size(48, 48),
            shape: control,
            side: BorderSide(color: edge),
            backgroundColor: surface,
          ).copyWith(
            side: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.focused)
                  ? BorderSide(color: accents.primary, width: 2)
                  : BorderSide(
                      color: states.contains(WidgetState.disabled)
                          ? divider
                          : edge,
                    ),
            ),
          ),
    ),
    textButtonTheme: TextButtonThemeData(
      style:
          TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            shape: control,
          ).copyWith(
            side: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.focused)
                  ? BorderSide(color: accents.primary, width: 2)
                  : null,
            ),
          ),
    ),
  );
}

/// For a confirmed destructive action, with its own accessible filled pair.
ButtonStyle destructiveButtonStyle(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return FilledButton.styleFrom(
    backgroundColor: scheme.error,
    foregroundColor: scheme.onError,
  ).copyWith(
    side: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.focused)
          ? BorderSide(color: scheme.onError, width: 2)
          : null,
    ),
  );
}
