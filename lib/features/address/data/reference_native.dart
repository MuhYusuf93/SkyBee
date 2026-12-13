import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

Future<Database> openAddressReference(
  String asset,
  int version, {
  String? directory,
}) async {
  final reference = File(
    p.join(
      directory ?? await getDatabasesPath(),
      'reference',
      'indonesia-address-v$version.sqlite',
    ),
  );
  if (!await reference.exists()) {
    final data = await rootBundle.load(asset);
    await reference.parent.create(recursive: true);
    // Write to a distinct file first so app interruption cannot publish a
    // partially copied asset. Versions have distinct names.
    final temporary = File('${reference.path}.tmp');
    await temporary.writeAsBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      flush: true,
    );
    await temporary.rename(reference.path);
  }
  return openDatabase(reference.path, readOnly: true);
}
