import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m5171_benchmark.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  m5171Benchmark(
    databaseFactoryFfi,
    () async => inMemoryDatabasePath,
    mixed: true,
    dense: true,
  );
}
