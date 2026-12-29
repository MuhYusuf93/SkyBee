import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m5171_attendance_routes.dart';
import 'support/m5171_pagination_widget.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  m5171AttendanceRoutes(databaseFactoryFfi, () async {
    final folder = await Directory.systemTemp.createTemp('attendance-route-');
    addTearDown(() => folder.delete(recursive: true));
    return '${folder.path}/fixture.db';
  });
  m5171PaginationWidget(databaseFactoryFfi, () async => inMemoryDatabasePath);
}
