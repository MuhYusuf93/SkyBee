import 'dart:typed_data';

Future<void> playBrowserOperationalFeedback({
  required int vibrationMs,
  required int? frequency,
}) async {}

void reloadBrowserWorkspace() => throw UnsupportedError('Browser');
void openBrowserPage(String path) => throw UnsupportedError('Browser');
void composeBrowserEmail(String subject, String body) =>
    throw UnsupportedError('Browser');
bool get browserCanShareRecoveryFile => false;
Future<void> shareBrowserRecoveryFile(String name, Uint8List bytes) =>
    throw UnsupportedError('Browser');
void printBrowserRecovery(String title, List<String> lines) =>
    throw UnsupportedError('Browser');

String? readBrowserPreference(String key) => throw UnsupportedError('Browser');
void writeBrowserPreference(String key, String value) =>
    throw UnsupportedError('Browser');
Future<Uint8List?> pickBrowserFile(String accept, int limit) =>
    throw UnsupportedError('Browser');
void downloadBrowserFile(String filename, String mime, Uint8List bytes) =>
    throw UnsupportedError('Browser');
