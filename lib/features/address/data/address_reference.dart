import 'package:sqflite/sqflite.dart';

import 'address_lookup.dart';
import 'reference_native.dart'
    if (dart.library.js_interop) 'reference_web.dart';

const addressAsset = 'assets/address/indonesia.sqlite';
const addressReferenceVersion = 1;

/// A process-local read-only catalog. Nothing opens until an address lookup.
final AddressLookup indonesiaAddressLookup = SqlAddressLookup(
  () async => checkAddressReference(
    await openAddressReference(addressAsset, addressReferenceVersion),
    addressReferenceVersion,
  ),
);

Future<Database> checkAddressReference(Database db, int version) async {
  try {
    if (await db.getVersion() != version) {
      throw StateError('addressReferenceVersion');
    }
    return db;
  } on Object {
    await db.close();
    rethrow;
  }
}
