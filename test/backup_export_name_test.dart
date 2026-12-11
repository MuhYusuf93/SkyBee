import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/features/backup/domain/backup_export_name.dart';
import 'package:kasir_app/core/time/store_clock.dart';

void main() {
  test('uses original snapshot instant and the recorded store timezone', () {
    final exportedLater = StoreClock(now: () => DateTime.utc(2027, 1, 1));
    final createdAt = DateTime.utc(
      2026,
      12,
      11,
      19,
      30,
      45,
    ).millisecondsSinceEpoch;
    expect(exportedLater.milliseconds, greaterThan(createdAt));
    String name(String? zone) =>
        BackupExportName.defaultName(createdAt: createdAt, timeZone: zone);
    expect(
      name('Asia/Jakarta'),
      'backup-skybee-kasir-2026-12-12_02-30-45.kasirbackup',
    );
    expect(
      name('America/New_York'),
      'backup-skybee-kasir-2026-12-11_14-30-45.kasirbackup',
    );
    expect(name('Legacy/Unknown'), name(null));
    expect(name(null), 'backup-skybee-kasir-2026-12-11_19-30-45.kasirbackup');
    expect(
      BackupExportName.normalize(name('Asia/Jakarta')),
      name('Asia/Jakarta'),
    );
  });
  test('keeps human names and normalizes the archive extension once', () {
    expect(BackupExportName.normalize(' Toko 名 17 '), 'Toko 名 17.kasirbackup');
    expect(BackupExportName.normalize('name.KASIRBACKUP'), 'name.kasirbackup');
    expect(BackupExportName.normalize('name.kasirbackup'), 'name.kasirbackup');
    expect(BackupExportName.normalize('x' * 116), '${'x' * 116}.kasirbackup');
  });
  test(
    'rejects empty names, paths, control characters and oversized titles',
    () {
      for (final value in [
        '',
        ' ',
        '.kasirbackup',
        '../file',
        r'C:\file',
        'folder/file',
        'file\nname',
        'file\u007f',
        'file?',
        'file:',
        '.hidden',
        'name..kasirbackup',
        'x' * 117,
      ]) {
        expect(
          () => BackupExportName.normalize(value),
          throwsFormatException,
          reason: 'Reject invalid filename without emitting user text',
        );
      }
    },
  );
}
