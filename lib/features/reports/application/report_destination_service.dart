import 'dart:async';
import 'dart:typed_data';

import 'package:kasir_platform/kasir_platform.dart';
import '../../management/application/management_service.dart';
import 'report_export_service.dart';

/// Picking an output is untrusted and writes zero report bytes. The explicit
/// second action requires a live, persisted-epoch authorization after return.
final class ReportDestinationService {
  const ReportDestinationService(
    this.access, {
    this.platform = const KasirPlatform(),
  });
  final ManagementService access;
  final KasirPlatform platform;
  Future<String?> choose({
    required bool xlsx,
    String? filename,
    String? mime,
  }) => access.systemInteraction(
    () => platform.callNullable<String>('chooseReportExport', {
      'displayName':
          filename ??
          'kasir_report_${DateTime.now().millisecondsSinceEpoch}.${xlsx ? 'xlsx' : 'csv'}',
      'mime':
          mime ??
          (xlsx
              ? 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
              : 'text/csv'),
      if (mime == 'application/pdf') 'reportPdf': true,
    }),
    discard: (token) async {
      if (token != null) await cancel(token);
    },
  );
  Future<void> cancel(String token) =>
      platform.channelCall('cancelReportExport', {'token': token});
  Future<void> write(String token, ReportArtifact artifact) => _write(
    token,
    'writeReportExport',
    {'path': artifact.file.path},
    authorize: () async {
      await access.authorizeCurrent();
      artifact.requireCurrent(access);
    },
  );

  /// Sends an already rendered report directly to the selected document.
  Future<void> writeBytes(
    String token,
    Uint8List bytes, {
    required Future<void> Function() authorize,
  }) async {
    final owner = access.generation;
    final workspace = access.database.generation;
    Future<void>? cancellation;
    void revoke() {
      if (owner != access.generation ||
          workspace != access.database.generation) {
        cancellation ??= cancel(token).catchError((Object _) {});
      }
    }

    final session = access.sessionChanges.listen((_) => revoke());
    final database = access.database.replacements.listen((_) => revoke());
    try {
      await _write(token, 'writeReportBytes', {
        'bytes': bytes,
      }, authorize: authorize);
    } finally {
      await session.cancel();
      await database.cancel();
      await cancellation;
    }
  }

  Future<void> _write(
    String token,
    String method,
    Map<String, Object> payload, {
    required Future<void> Function() authorize,
  }) async {
    try {
      await authorize();
      final generation = access.generation;
      final verified = await platform
          .call<bool>(method, {'token': token, ...payload})
          .timeout(const Duration(minutes: 2));
      if (!verified) throw StateError('reportWriteUnverified');
      if (generation != access.generation) {
        throw StateError('reportSessionChanged');
      }
      await access.authorizeCurrent();
    } catch (_) {
      await cancel(token);
      rethrow;
    }
  }
}
