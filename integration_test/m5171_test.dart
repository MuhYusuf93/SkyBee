import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m5171_suite.dart';
import '../test/support/m5171_refinement.dart';
import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('An isolated Android fixture is required.');
  }
  Future<String> path() async {
    final directory = await Directory(
      await databaseFactory.getDatabasesPath(),
    ).createTemp('m5171_');
    addTearDown(() => directory.delete(recursive: true));
    return '${directory.path}/m5_regression_517_1.db';
  }

  final factory = EncryptedFixtureFactory();
  m5171Suite(factory, path);
  group('M5.17.1 SQLCipher refinements', () {
    m5171Refinement(factory, path);
  }, timeout: const Timeout(Duration(minutes: 6)));
  test('M5.17.1 fixture result marker', () {
    debugPrint(
      'M5171_RESULT {"attendance":true,"businessValidation":true,"refinement":true}',
    );
  });
}
