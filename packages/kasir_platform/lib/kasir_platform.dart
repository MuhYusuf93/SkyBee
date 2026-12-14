import 'package:flutter/services.dart';

/// Registered in foreground and headless Flutter engines. Secrets cross only
/// this private channel, never preferences, logging, assets or backup manifests.
final class KasirPlatform {
  const KasirPlatform({this.fixtureNamespace = ''});

  /// Explicit test-only namespace prevents native crypto tests overwriting a
  /// retained manual campaign's recovery/Drive consent in the same test package.
  final String fixtureNamespace;
  String _secretName(String name) {
    if (fixtureNamespace.isEmpty) return name;
    if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
        !RegExp(r'^test-m51-[0-9]{10,20}$').hasMatch(fixtureNamespace)) {
      throw StateError('fixtureNamespaceRequired');
    }
    return '$fixtureNamespace-$name';
  }

  static const channel = MethodChannel('kasir_app/platform');
  static final printerStatusChanges = const EventChannel(
    'kasir_app/printer_status',
  ).receiveBroadcastStream().map<void>((_) {});
  Future<T?> callNullable<T>(String name, [Map<String, Object?>? args]) =>
      channel.invokeMethod<T>(name, args);
  Future<T> call<T>(String name, [Map<String, Object?>? args]) async =>
      (await channel.invokeMethod<T>(name, args))!;
  Future<void> channelCall(String name, [Map<String, Object?>? args]) =>
      channel.invokeMethod(name, args);
  Future<String> key(String name, {required bool allowCreate}) =>
      call('key', {'name': _secretName(name), 'create': allowCreate});
  Future<void> saveSecret(String name, String secret) => channel.invokeMethod(
    'saveSecret',
    {'name': _secretName(name), 'secret': secret},
  );

  /// Delete one wrapped app alias, never the Keystore wrapping key/enrollment.
  /// The same fixture namespace and native name validation apply as to reads.
  Future<void> removeSecret(String name) =>
      channel.invokeMethod('removeSecret', {'name': _secretName(name)});

  /// Reset clears only namespaced resumable-upload aliases, never archives.
  Future<void> clearResetUploadSessions() => channel.invokeMethod(
    'clearResetUploadSessions',
    {'prefix': _secretName('drive-session-')},
  );
  Future<String> acquire() => call('acquire');
  Future<void> release(String token) =>
      channel.invokeMethod('release', {'token': token});
  Future<void> cryptFile({
    required String input,
    required String output,
    required String key,
    required bool decrypt,
  }) => channel.invokeMethod('cryptFile', {
    'input': input,
    'output': output,
    'key': key,
    'decrypt': decrypt,
  });
  Future<Map<Object?, Object?>> securityInfo() => call('securityInfo');
  Future<int> freeBytes(String directory) =>
      call('freeBytes', {'path': directory});
  Future<void> send(Uint8List bytes) =>
      channel.invokeMethod('printerWrite', {'bytes': bytes});
}
