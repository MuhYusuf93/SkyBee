import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:kasir_platform/kasir_platform.dart';

import '../../../core/platform/browser_tools.dart';
import 'settings_search_index.dart';

final _safeQuery = RegExp(r"^[a-zA-ZÀ-ÿ0-9 .&+/_-]+$");
final _digitRun = RegExp(r'\d{3,}|(?:^| )\d+(?: |$)');
final _alphabetic = RegExp(r'[a-z]{2}');

String? settingsHistoryText(String input) {
  final display = input.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (display.length > settingsQueryLimit || !_safeQuery.hasMatch(display)) {
    return null;
  }
  final normalized = normalizeSettingsQuery(display);
  if (normalized.length < 3 ||
      !_alphabetic.hasMatch(normalized) ||
      _digitRun.hasMatch(normalized)) {
    return null;
  }
  return display;
}

/// Stores only deliberate successful setting terms in installation-local
/// preferences. Callers own the route lifecycle and authorize the scope.
final class SettingsSearchHistory {
  const SettingsSearchHistory(
    this.scope, {
    this.platform = const KasirPlatform(),
  });
  final String scope;
  final KasirPlatform platform;

  static List<String> decode(String? raw) {
    if (raw == null || raw.length > 512) return const [];
    try {
      final value = jsonDecode(raw);
      if (value is! List) return const [];
      final seen = <String>{};
      return [
        for (final entry in value.take(12))
          if (entry is String)
            if (settingsHistoryText(entry) case final display?)
              if (seen.add(normalizeSettingsQuery(display))) display,
      ].take(3).toList(growable: false);
    } on FormatException {
      return const [];
    }
  }

  static List<String> remember(List<String> current, String input) {
    final display = settingsHistoryText(input);
    if (display == null) return current;
    final key = normalizeSettingsQuery(display);
    return [
      display,
      for (final value in current)
        if (normalizeSettingsQuery(value) != key) value,
    ].take(3).toList(growable: false);
  }

  Future<List<String>> read() async => decode(
    kIsWeb
        ? readBrowserPreference('settings-history:$scope')
        : await platform.callNullable<String>('settingsHistoryRead', {
            'scope': scope,
          }),
  );

  Future<void> write(List<String> values) async {
    final encoded = jsonEncode(values);
    if (kIsWeb) {
      writeBrowserPreference('settings-history:$scope', encoded);
    } else {
      final saved = await platform.call<bool>('settingsHistoryWrite', {
        'scope': scope,
        'value': encoded,
      });
      if (!saved) throw StateError('Settings history unavailable');
    }
  }
}
