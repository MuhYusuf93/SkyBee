import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'support/m583_deep_search_suite.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late Directory root;
  setUpAll(() async {
    root = await Directory.systemTemp.createTemp('m583_catalog_');
  });
  tearDownAll(() => root.delete());
  m583DeepSearchSuite(
    databaseFactoryFfi,
    () async => '${root.path}/fixture.db',
  );
}
