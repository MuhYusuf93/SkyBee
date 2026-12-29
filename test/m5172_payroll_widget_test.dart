import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m5172_payroll_widget_suite.dart';

void main() {
  sqfliteFfiInit();
  payrollWidgetSuite(
    databaseFactoryFfi,
    () async => inMemoryDatabasePath,
    exerciseSettlement: true,
    verifyExport: true,
    exerciseCashier: true,
  );
}
