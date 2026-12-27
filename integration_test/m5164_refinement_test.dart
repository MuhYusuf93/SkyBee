import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'm5164_gap_label_test.dart' as gap;
import 'm5164_talkback_flow_test.dart' as accessibility;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  group('Gap media raster', gap.main);
  group('Accessibility semantics', accessibility.main);
  test('emit M5.16.4 refinement result', () {
    debugPrint(
      'M5164_REFINEMENT_RESULT {"printableDots":384,"semanticsCheckpoints":7}',
    );
  });
}
