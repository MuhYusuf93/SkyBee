import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/demo/skybee_background_guard.dart';

void main() {
  test(
    'activated old exploration cannot let a worker race foreground migration',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'skybee_worker_proof_',
      );
      final database = File('${root.path}/kasir_app.db');
      final handoff = File('${root.path}/skybee-m53-handoff.json');
      final proof = File('${root.path}/skybee-filter-display-upgrade-v56.json');
      const valid = {
        'status': 'complete',
        'toVersion': 56,
        'fromVersion': 54,
        'allExistingFactsMatch': true,
        'foreignKeysValid': true,
        'quickCheck': 'ok',
      };
      Future<void> writeHandoff(String phase) => handoff.writeAsString(
        jsonEncode({
          'format': 1,
          'request': 'M53-FRESH-100-50',
          'package': 'com.example.kasir_app.skybee',
          'phase': phase,
        }),
      );
      try {
        await database.writeAsString(
          'owned presence fixture, never opened as SQL',
        );
        await writeHandoff('activated');
        expect(await SkybeeBackgroundGuard.ready(root.path, 56), isFalse);
        for (final invalid in [
          {'status': 'prepared', 'before': {}},
          {...valid, 'toVersion': 55},
          {...valid, 'foreignKeysValid': false},
          {...valid, 'quickCheck': 'corrupt'},
        ]) {
          await proof.writeAsString(jsonEncode(invalid));
          expect(await SkybeeBackgroundGuard.ready(root.path, 56), isFalse);
        }
        await proof.writeAsString('{partial write');
        expect(await SkybeeBackgroundGuard.ready(root.path, 56), isFalse);
        await proof.writeAsString(jsonEncode(valid));
        expect(await SkybeeBackgroundGuard.ready(root.path, 56), isTrue);
        await writeHandoff('awaiting_external_proof');
        expect(await SkybeeBackgroundGuard.ready(root.path, 56), isFalse);
        await writeHandoff('activated');
        await database.delete();
        expect(await SkybeeBackgroundGuard.ready(root.path, 56), isFalse);
      } finally {
        for (final file in [database, handoff, proof]) {
          if (await file.exists()) await file.delete();
        }
        await root.delete();
      }
    },
  );
  test(
    'classic seed uses the new completed proof while partial seed stays blocked',
    () async {
      final root = await Directory.systemTemp.createTemp('skybee_seed_proof_');
      final database = File('${root.path}/kasir_app.db');
      final seed = File('${root.path}/skybee-demo-seed-v1.json');
      final proof = File('${root.path}/skybee-filter-display-upgrade-v56.json');
      try {
        await database.writeAsString('owned presence fixture');
        await seed.writeAsString(
          jsonEncode({'status': 'complete', 'schema': 13}),
        );
        await proof.writeAsString(
          jsonEncode({
            'status': 'complete',
            'toVersion': 56,
            'allExistingFactsMatch': true,
            'foreignKeysValid': true,
            'quickCheck': 'ok',
          }),
        );
        expect(await SkybeeBackgroundGuard.ready(root.path, 56), isTrue);
        await seed.writeAsString(
          jsonEncode({'status': 'started', 'schema': 56}),
        );
        expect(await SkybeeBackgroundGuard.ready(root.path, 56), isFalse);
      } finally {
        for (final file in [database, seed, proof]) {
          if (await file.exists()) await file.delete();
        }
        await root.delete();
      }
    },
  );
  test(
    'same-schema candidate waits for its build-specific startup proof',
    () async {
      final root = await Directory.systemTemp.createTemp('skybee_build_proof_');
      final database = File('${root.path}/kasir_app.db');
      final seed = File('${root.path}/skybee-demo-seed-v1.json');
      final schema = File(
        '${root.path}/skybee-filter-display-upgrade-v71.json',
      );
      final build = File(
        '${root.path}/${SkybeeBackgroundGuard.currentBuildProof}',
      );
      const valid = {
        'status': 'complete',
        'fromVersion': 70,
        'toVersion': 71,
        'allExistingFactsMatch': true,
        'foreignKeysValid': true,
        'quickCheck': 'ok',
      };
      try {
        await database.writeAsString('owned presence fixture');
        await seed.writeAsString(
          jsonEncode({'status': 'complete', 'schema': 71}),
        );
        await schema.writeAsString(jsonEncode(valid));
        expect(await SkybeeBackgroundGuard.ready(root.path, 71), isTrue);
        expect(
          await SkybeeBackgroundGuard.ready(
            root.path,
            71,
            requireCurrentBuild: true,
          ),
          isFalse,
        );
        await build.writeAsString(jsonEncode({...valid, 'fromVersion': 71}));
        expect(
          await SkybeeBackgroundGuard.ready(
            root.path,
            71,
            requireCurrentBuild: true,
          ),
          isTrue,
        );
      } finally {
        for (final file in [database, seed, schema, build]) {
          if (await file.exists()) await file.delete();
        }
        await root.delete();
      }
    },
  );
}
