import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m517_employee_suite.dart';
import 'support/m517_employee_widgets.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  m517EmployeeSuite(databaseFactoryFfi);
  m517EmployeeWidgets(databaseFactoryFfi, () async => inMemoryDatabasePath);
}
