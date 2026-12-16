import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m510_pricing_stress.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  test(
    'M510 scoped pricing stress on 10,000 catalog SKUs',
    () async {
      final result = await m510PricingStress(databaseFactoryFfi);
      debugPrint('M510_PRICING_RESULT ${jsonEncode(result)}');
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
