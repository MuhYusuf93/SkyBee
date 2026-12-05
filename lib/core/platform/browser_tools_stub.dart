import 'dart:typed_data';

void reloadBrowserWorkspace() => throw UnsupportedError('Browser');

String? readBrowserPreference(String key) => throw UnsupportedError('Browser');
void writeBrowserPreference(String key, String value) =>
    throw UnsupportedError('Browser');
Future<Uint8List?> pickBrowserFile(String accept, int limit) =>
    throw UnsupportedError('Browser');
void downloadBrowserFile(String filename, String mime, Uint8List bytes) =>
    throw UnsupportedError('Browser');
