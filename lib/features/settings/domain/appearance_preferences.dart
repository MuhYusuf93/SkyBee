import 'package:timezone/timezone.dart' as tz;
import '../../../core/domain/app_error.dart';

enum AppearanceTheme { light, dark, system, scheduled }

enum AppearancePalette {
  emerald,
  oceanBlue,
  royalIndigo,
  goldenHoney,
  plum;

  static AppearancePalette decode(Object? value) => values.firstWhere(
    (palette) => palette.name == value,
    orElse: () => emerald,
  );
}

enum AppearanceFont { small, medium, large }

/// Device preferences are excluded from shop database backups and LAN writes.
final class AppearancePreferences {
  const AppearancePreferences({
    this.theme = AppearanceTheme.system,
    this.palette = AppearancePalette.emerald,
    this.font = AppearanceFont.medium,
    this.lightStart = 360,
    this.darkStart = 1080,
    this.zone = 'Asia/Jakarta',
    this.documentationScreenshots = false,
  });
  final AppearanceTheme theme;
  final AppearancePalette palette;
  final AppearanceFont font;
  final int lightStart, darkStart;
  final String zone;
  final bool documentationScreenshots;

  @override
  bool operator ==(Object other) =>
      other is AppearancePreferences &&
      other.theme == theme &&
      other.palette == palette &&
      other.font == font &&
      other.lightStart == lightStart &&
      other.darkStart == darkStart &&
      other.zone == zone &&
      other.documentationScreenshots == documentationScreenshots;

  @override
  int get hashCode => Object.hash(
    theme,
    palette,
    font,
    lightStart,
    darkStart,
    zone,
    documentationScreenshots,
  );

  double get fontFactor => switch (font) {
    AppearanceFont.small => .9,
    AppearanceFont.medium => 1,
    AppearanceFont.large => 1.15,
  };
  void validate() {
    if (lightStart < 0 ||
        lightStart >= 1440 ||
        darkStart < 0 ||
        darkStart >= 1440 ||
        lightStart == darkStart) {
      throw const AppError('appearanceTimeInvalid');
    }
    try {
      tz.getLocation(zone);
    } catch (_) {
      throw const AppError('unknownTimeZoneExampleAsiaJakarta');
    }
  }

  bool lightAt(DateTime instant) {
    final local = tz.TZDateTime.from(instant.toUtc(), tz.getLocation(zone));
    final minute = local.hour * 60 + local.minute;
    return lightStart < darkStart
        ? minute >= lightStart && minute < darkStart
        : minute >= lightStart || minute < darkStart;
  }

  AppearancePreferences copyWith({
    AppearanceTheme? theme,
    AppearancePalette? palette,
    AppearanceFont? font,
    int? lightStart,
    int? darkStart,
    String? zone,
    bool? documentationScreenshots,
  }) => AppearancePreferences(
    theme: theme ?? this.theme,
    palette: palette ?? this.palette,
    font: font ?? this.font,
    lightStart: lightStart ?? this.lightStart,
    darkStart: darkStart ?? this.darkStart,
    zone: zone ?? this.zone,
    documentationScreenshots:
        documentationScreenshots ?? this.documentationScreenshots,
  );
  Map<String, dynamic> toJson() => {
    'version': 1,
    'theme': theme.name,
    'palette': palette.name,
    'font': font.name,
    'lightStart': lightStart,
    'darkStart': darkStart,
    'zone': zone,
    'documentationScreenshots': documentationScreenshots,
  };
  factory AppearancePreferences.fromJson(Map<String, dynamic> value) {
    if (value['version'] != 1) {
      throw const FormatException('Unsupported appearance version');
    }
    final result = AppearancePreferences(
      theme: AppearanceTheme.values.byName(value['theme'] as String),
      palette: AppearancePalette.decode(value['palette']),
      font: AppearanceFont.values.byName(value['font'] as String),
      lightStart: value['lightStart'] as int,
      darkStart: value['darkStart'] as int,
      zone: value['zone'] as String,
      documentationScreenshots:
          value['documentationScreenshots'] as bool? ?? false,
    );
    result.validate();
    return result;
  }
}
