import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m59_catalog_suite.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  m59CatalogDecoders();
  group(
    'M59 database',
    () => m59CatalogDatabaseSuite(databaseFactoryFfi, widgets: true),
  );
}
