import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m517_refinement_suite.dart';
import 'support/m517_refinement_widgets.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  m517RefinementSuite(databaseFactoryFfi, () async => inMemoryDatabasePath);
  m517RefinementWidgets(databaseFactoryFfi, () async => inMemoryDatabasePath);
}
