import 'dart:convert';
import 'dart:typed_data';

import 'store_mode_pdf_web.g.dart';

/// The already loaded Web app needs no asset request on the first download.
Future<Uint8List> loadStoreModePdf(String language) async =>
    base64Decode(storeModePdfBytes[language]!);
