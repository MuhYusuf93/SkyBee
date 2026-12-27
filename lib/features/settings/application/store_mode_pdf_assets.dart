import 'package:flutter/services.dart';

/// Android and desktop deliver the document in the application asset bundle.
Future<Uint8List> loadStoreModePdf(String language) async {
  final asset = await rootBundle.load(
    'assets/store_modes/skybee-store-modes-$language.pdf',
  );
  return Uint8List.sublistView(asset);
}
