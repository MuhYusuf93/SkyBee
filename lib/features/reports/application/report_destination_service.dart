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
  Future<void> write(String token, ReportArtifact artifact) async {
    try {
      await access.authorizeCurrent();
      artifact.requireCurrent(access);
      final generation = access.generation;
      final verified = await platform
          .call<bool>('writeReportExport', {
            'token': token,
            'path': artifact.file.path,
          })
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
