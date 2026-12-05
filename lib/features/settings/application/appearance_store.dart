import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:kasir_platform/kasir_platform.dart';
import '../domain/appearance_preferences.dart';
import '../../../core/platform/browser_tools.dart';

abstract interface class AppearanceStore {
  Future<AppearancePreferences?> read();
  Future<void> write(AppearancePreferences value);
}

/// Native device-local preferences; no SQL, network or recovery/Drive alias.
final class PlatformAppearanceStore implements AppearanceStore {
  const PlatformAppearanceStore([this.platform = const KasirPlatform()]);
  final KasirPlatform platform;
  @override
  Future<AppearancePreferences?> read() async {
    try {
      final raw = kIsWeb
          ? readBrowserPreference('appearance')
          : await platform.callNullable<String>('appearanceRead', {
              'namespace': platform.fixtureNamespace,
            });
      return raw == null
          ? null
          : AppearancePreferences.fromJson(
              jsonDecode(raw) as Map<String, dynamic>,
            );
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<void> write(AppearancePreferences value) async {
    value.validate();
    if (kIsWeb) {
      writeBrowserPreference('appearance', jsonEncode(value.toJson()));
      return;
    }
    final saved = await platform.call<bool>('appearanceWrite', {
      'namespace': platform.fixtureNamespace,
      'value': jsonEncode(value.toJson()),
    });
    if (!saved) throw StateError('Appearance write failed');
  }
}
