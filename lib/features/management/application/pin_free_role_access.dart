part of 'management_service.dart';

typedef PinFreeRoleSettings = ({bool owner, bool? warehouse});

extension PinFreeRoleAccess on ManagementService {
  static const freshPurpose = 'management-entry-policy';
  static const _pinFreeRolePrefix = 'pinFreeRole:';

  bool get supportsPinFreeRoleEntry =>
      database.schemaVersion >= Schema.pinFreeManagementVersion;

  bool get _usesPinFreeRoleGrant =>
      _authorizedEpoch?.startsWith(_pinFreeRolePrefix) == true;

  /// No row for this installation means both roles require credentials.
  Future<Map<String, Object?>?> _pinFreeEntryOn(DatabaseExecutor db) async =>
      (await db.rawQuery('''
        SELECT p.owner_enabled,p.warehouse_enabled,p.revision
        FROM management_pin_free_entry p JOIN active_installation i
          ON i.id=1 AND i.installation_id=p.installation_id
        WHERE p.id=1
      ''')).singleOrNull;

  Future<bool> _localWarehouseConfiguredOn(DatabaseExecutor db) async =>
      (await db.rawQuery('''
        SELECT 1 FROM store_feature_policy
        WHERE id=1 AND task_pattern=3
          AND EXISTS(SELECT 1 FROM warehouse_credentials WHERE id=1)
      ''')).isNotEmpty;

  String _pinFreeColumn(ManagementRole role) => switch (role) {
    ManagementRole.owner => 'owner_enabled',
    ManagementRole.warehouse => 'warehouse_enabled',
  };

  Future<PinFreeRoleSettings> readPinFreeRoleSettings() =>
      database.read((db) async {
        await authorize(db);
        final row = supportsPinFreeRoleEntry ? await _pinFreeEntryOn(db) : null;
        final warehouse =
            supportsPinFreeRoleEntry && await _localWarehouseConfiguredOn(db);
        await authorize(db);
        return (
          owner: row?['owner_enabled'] == 1,
          warehouse: warehouse ? (row?['warehouse_enabled'] == 1) : null,
        );
      });

  /// Routine entry may be PIN-free. Fresh-action proofs still require the
  /// saved credential, and employee/LAN and cashier bindings remain separate.
  Future<void> setPinFreeRoleEntry(ManagementRole role, bool enabled) async {
    if (!supportsPinFreeRoleEntry) throw const AppError('operationFailed');
    final proof = claimFresh(freshPurpose);
    try {
      await database.transaction((dbTxn) async {
        await authorize(dbTxn);
        requireClaim(proof, freshPurpose);
        if (await _localOwnerModeOn(dbTxn)) {
          throw const AppError('storeProfileSensitiveNeedsPin');
        }
        if (role == ManagementRole.warehouse &&
            !await _localWarehouseConfiguredOn(dbTxn)) {
          throw const AppError('m53WarehouseNotConfigured');
        }
        final row = await _pinFreeEntryOn(dbTxn);
        final column = _pinFreeColumn(role);
        if ((row?[column] == 1) == enabled) return;
        final installation = await InstallationIdentity.current(
          dbTxn,
          clock.milliseconds,
        );
        await dbTxn.insert(
          'management_pin_free_entry',
          {
            'id': 1,
            'installation_id': installation,
            'owner_enabled': row?['owner_enabled'] ?? 0,
            'warehouse_enabled': row?['warehouse_enabled'] ?? 0,
            column: enabled ? 1 : 0,
            'revision': ((row?['revision'] as int?) ?? 0) + 1,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        final action = enabled ? 'enabled' : 'disabled';
        await audit(dbTxn, '${role.name}_pin_free_entry_$action');
        requireClaim(proof, freshPurpose);
      });
    } finally {
      releaseClaim(proof);
    }
  }

  Future<bool> allowsPinFreeRoleEntry(ManagementRole role) => database.read((
    db,
  ) async {
    if (role == ManagementRole.owner && await _localOwnerModeOn(db)) {
      return true;
    }
    if (!supportsPinFreeRoleEntry) return false;
    final row = await _pinFreeEntryOn(db);
    return row?[_pinFreeColumn(role)] == 1 &&
        (role == ManagementRole.owner || await _localWarehouseConfiguredOn(db));
  });

  Future<String> _pinFreeRoleEpochOn(
    DatabaseExecutor db,
    ManagementRole role,
  ) async {
    final row = await _pinFreeEntryOn(db);
    if (row?[_pinFreeColumn(role)] != 1 ||
        (role == ManagementRole.warehouse &&
            !await _localWarehouseConfiguredOn(db))) {
      throw const AppError('sessionLockedEnterPinAgain');
    }
    final credentials = await _authorizationEpochOn(db, role);
    return '$_pinFreeRolePrefix${row!['revision']}:$credentials';
  }

  /// Rechecks the role, installation, and policy before granting entry. A
  /// concurrent lock or credential change invalidates an in-flight attempt.
  Future<void> enterPinFreeRole(ManagementRole role) async {
    final generation = _generation;
    final databaseGeneration = database.generation;
    final attempt = ++_verificationAttempt;
    await loadSessionPolicy();
    final screen = await biometrics.screenState();
    if (screen.locked || !screen.interactive) {
      throw const AppError('sessionLockedEnterPinAgain');
    }
    await database.read((db) async {
      final local = role == ManagementRole.owner && await _localOwnerModeOn(db);
      if (!local && !supportsPinFreeRoleEntry) {
        throw const AppError('sessionLockedEnterPinAgain');
      }
      final epoch = local
          ? await _localOwnerEpochOn(db)
          : await _pinFreeRoleEpochOn(db, role);
      if (generation != _generation ||
          attempt != _verificationAttempt ||
          databaseGeneration != database.generation) {
        throw const AppError('sessionLockedEnterPinAgain');
      }
      // Routine entry cannot inherit any previous sensitive-action proof.
      lock();
      _publishGrant(role, epoch, screen.generation);
    });
  }
}
