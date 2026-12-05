import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m55_lan_suite.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  // This suite exercises real loopback TLS, not the widget HTTP stub.
  HttpOverrides.global = null;
  sqfliteFfiInit();
  late Directory root;
  final secrets = <String, String>{};
  var serial = 0;
  setUpAll(() async {
    root = await Directory.systemTemp.createTemp('kasir_m55_lan_');
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      KasirPlatform.channel,
      (call) async {
        final args = Map<String, dynamic>.from(call.arguments as Map);
        final name = args['name'] as String;
        return switch (call.method) {
          'key' =>
            secrets[name] ?? (throw PlatformException(code: 'key_missing')),
          'saveSecret' => () {
            secrets[name] = args['secret'] as String;
          }(),
          'removeSecret' => () {
            secrets.remove(name);
          }(),
          _ => throw MissingPluginException(),
        };
      },
    );
  });
  tearDownAll(() async {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      KasirPlatform.channel,
      null,
    );
    await root.delete(recursive: true);
  });
  m55LanSuite(
    open: ({version, path}) async => DatabaseCoordinator(
      factory: databaseFactoryFfi,
      databasePath: path ?? '${root.path}/${serial++}.db',
      schemaVersion: version ?? Schema.version,
    ),
    platform: () => const KasirPlatform(),
    migration: true,
  );
}
