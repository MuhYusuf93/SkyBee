import 'dart:io';

import 'package:kasir_platform/kasir_platform.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../../data/database/database_coordinator.dart';
import '../../onboarding/data/onboarding_store.dart';
import 'drive_authorization.dart';
import 'drive_rest.dart';

typedef RestoreDriveConsent =
    Future<({String id, String email})> Function(bool Function() isCurrent);

/// Read-only Drive access while restoring into an untouched workspace. The
/// account choice and consent are held in memory for this route and never
/// become an automatic backup destination.
final class SetupDriveRestore implements DrivePolicyStore {
  SetupDriveRestore._(this._isCurrent);

  final Future<void> Function() _isCurrent;
  late final DriveRest _transport;
  late DrivePolicy _policy;
  final _visibleIds = <String>{};
  bool _closed = false;

  static Future<SetupDriveRestore> open(
    DatabaseCoordinator database, {
    required bool Function() isMounted,
    RestoreDriveConsent? consent,
    DriveRest Function(DrivePolicyStore)? transport,
  }) async {
    final generation = database.generation;
    final authorization = GoogleDriveAuthorization();
    bool current() => isMounted() && database.generation == generation;
    Future<void> requireCurrent() async {
      if (!current()) throw const DriveFailure('driveConsentChanged');
      await database.read(OnboardingStore.requireFresh);
      if (!current()) throw const DriveFailure('driveConsentChanged');
    }

    await requireCurrent();
    final account =
        await (consent ??
            (isCurrent) async {
              final authorized = await authorization.connect(
                isCurrent: isCurrent,
              );
              return (id: authorized.id, email: authorized.email);
            })(current);
    await requireCurrent();
    final session = SetupDriveRestore._(requireCurrent);
    session._transport =
        transport?.call(session) ?? DriveRest(session, authorization);
    final generationId = const Uuid().v4();
    try {
      final pending = DrivePolicy(
        generation: generationId,
        accountId: account.id,
        email: account.email,
      );
      final identity = await session._transport.identify(
        pending,
        initial: true,
      );
      await requireCurrent();
      final permission = identity['permissionId'];
      if (permission is! String || permission.isEmpty) {
        throw const DriveFailure('driveAccountMismatch');
      }
      session._policy = DrivePolicy(
        generation: generationId,
        accountId: account.id,
        email: account.email,
        permissionId: permission,
      );
      return session;
    } on Object {
      session.close();
      rethrow;
    }
  }

  @override
  Future<DrivePolicy> read() async {
    await _isCurrent();
    if (_closed) throw const DriveFailure('driveConsentChanged');
    return _policy;
  }

  @override
  Future<void> write(DrivePolicy value) =>
      throw UnsupportedError('setupDriveReadOnly');

  Future<DrivePage> versions({String? pageToken}) async {
    final policy = await read();
    await _transport.identify(policy);
    final page = await _transport.list(policy, pageToken: pageToken);
    await read();
    final checked = page.files
        .where((row) {
          final properties = row['appProperties'];
          final id = row['id'];
          return id is String &&
              properties is Map &&
              properties['namespace'] == DriveRest.namespace &&
              properties['complete'] == '1' &&
              properties['storeId'] is String &&
              properties['originId'] is String;
        })
        .toList(growable: false);
    _visibleIds.addAll(checked.map((row) => row['id'] as String));
    return DrivePage(checked, page.next);
  }

  Future<void> download(
    String id,
    File destination, {
    Future<int> Function(String)? freeBytes,
  }) async {
    final policy = await read();
    if (!_visibleIds.contains(id)) {
      throw const DriveFailure('driveBackupUnverified');
    }
    final available = await (freeBytes ?? const KasirPlatform().freeBytes)(
      p.dirname(destination.path),
    );
    File? downloaded;
    try {
      downloaded = await _transport.download(
        policy,
        id,
        destination,
        byteBudget: available - 33554432,
      );
      await read();
    } on Object {
      await downloaded?.delete();
      rethrow;
    }
  }

  void close() {
    _closed = true;
    _visibleIds.clear();
    _transport.close();
  }
}
