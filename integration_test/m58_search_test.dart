import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_platform/kasir_platform.dart';

import '../test/support/m53_search_suite.dart';
import '../test/support/m53_search_widgets_suite.dart';
import '../test/support/m55_lan_suite.dart';
import '../test/support/m58_live_overlay_suite.dart';
import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('M5.8 requires the isolated and paused Android runner');
  }
  final factory = EncryptedFixtureFactory();
  group('Search SQL', () => m53SearchSuite(factory));
  group('Search UI', () => m53SearchWidgetsSuite(factory));
  m58LiveOverlaySuite();
  group('Search LAN', () {
    late Directory root;
    late String id;
    setUp(() async {
      root = await Directory.systemTemp.createTemp('m58_lan_');
      id = DateTime.now().microsecondsSinceEpoch.toString();
    });
    tearDown(() async {
      await factory.deleteDatabase('${root.path}/m5_regression_$id.db');
      await root.delete();
    });
    m55LanSuite(
      open: ({version, path}) async => DatabaseCoordinator(
        factory: factory,
        databasePath: '${root.path}/m5_regression_$id.db',
      ),
      platform: () => KasirPlatform(fixtureNamespace: 'test-m51-$id'),
    );
  });
}
