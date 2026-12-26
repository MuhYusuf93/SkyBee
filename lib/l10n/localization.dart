import 'package:flutter/material.dart';

import 'app_localizations.dart';
import 'app_localizations_id.dart';

export 'app_localizations.dart';

part 'localization_messages.g.dart';

/// Translate a semantic UI code at render time. Stored reasons and free-form
/// text keep their original value if they do not identify a supported message.
String tr(BuildContext context, String key) {
  final labels = AppLocalizations.of(context) ?? AppLocalizationsId();
  // Keep the persisted and AppError encoding, including its strict parser.
  if (key.startsWith('retryAfterSeconds:')) {
    return labels.retryAfterSeconds(int.parse(key.split(':').last));
  }
  return localizedMessage(labels, key);
}

/// Resolve a semantic getter without depending on a widget or caching a locale.
/// Parameterized messages use the typed API, or their explicit route in [tr].
String localizedMessage(AppLocalizations labels, String key) =>
    _lookupMessage(labels, key) ?? key;

/// Existing error and notice entry point.
String message(BuildContext context, String key) => tr(context, key);
