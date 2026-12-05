import 'package:flutter/material.dart';

/// Theme configuration; primary/onPrimary and text/surface contrast is tested.
ThemeData kasirTheme({Brightness brightness = Brightness.dark}) {
  final dark = brightness == Brightness.dark;
  final canvas = dark ? const Color(0xff191d1b) : const Color(0xfff6f8f3);
  final surface = dark ? const Color(0xff252b27) : const Color(0xfffefefa);
  final ink = dark ? const Color(0xffedf4ee) : const Color(0xff16382f);
  final muted = dark ? const Color(0xffb7c7bd) : const Color(0xff50675e);
  final edge = dark ? const Color(0xff435149) : const Color(0xffcbd6ce);
  final accent = dark ? const Color(0xffa0dfbe) : const Color(0xff146149);
  final wash = dark ? const Color(0xff303d34) : const Color(0xffe9f2eb);
  final scheme = ColorScheme.fromSeed(seedColor: accent, brightness: brightness)
      .copyWith(
        primary: accent,
        onPrimary: dark ? const Color(0xff103627) : Colors.white,
        surface: surface,
        onSurface: ink,
        onSurfaceVariant: muted,
        surfaceContainerLowest: canvas,
        surfaceContainerLow: surface,
        surfaceContainer: surface,
        surfaceContainerHigh: wash,
        surfaceContainerHighest: wash,
        primaryContainer: wash,
        onPrimaryContainer: ink,
        secondaryContainer: wash,
        onSecondaryContainer: ink,
        outline: edge,
        outlineVariant: edge,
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
    scaffoldBackgroundColor: canvas,
    appBarTheme: AppBarTheme(
      backgroundColor: surface,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: Border(bottom: BorderSide(color: edge)),
    ),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(15)),
        side: BorderSide(color: edge),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      border: fieldBorder,
      enabledBorder: fieldBorder,
      focusedBorder: fieldBorder.copyWith(
        borderSide: BorderSide(color: accent, width: 2),
      ),
    ),
    materialTapTargetSize: MaterialTapTargetSize.padded,
    textTheme: const TextTheme(
      bodyMedium: TextStyle(fontSize: 16),
      bodyLarge: TextStyle(fontSize: 16),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: control,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: control,
        side: BorderSide(color: edge),
        backgroundColor: surface,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: control,
      ),
    ),
  );
}
