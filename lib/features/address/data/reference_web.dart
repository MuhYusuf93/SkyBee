import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

Future<Database> openAddressReference(String asset, int version) async {
  // This private memory VFS belongs to the reference factory. The operational
  // workspace still has its own worker, lock and durable browser slots.
  final factory = createDatabaseFactoryFfiWeb(
    noWebWorker: true,
    options: SqfliteFfiWebOptions(inMemory: true),
  );
  final bytes = await rootBundle.load(asset);
  final path = 'indonesia-address-v$version.sqlite';
  await factory.writeDatabaseBytes(
    path,
    bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
  );
  return factory.openDatabase(
    path,
    options: OpenDatabaseOptions(readOnly: true),
  );
}
