part of 'management_service.dart';

/// Credential material staged for one local-owner session. Finishing uses the
/// exact verified preparation and a still-current access epoch.
final class LocalOwnerPinPreparation {
  const LocalOwnerPinPreparation._(this._credentials, this._session);
  final Map<String, Object?> _credentials;
  final int _session;
}

extension LocalOwnerAccess on ManagementService {
  static const _localOwnerEpochPrefix = 'localOwner:';

  /// Current authorized route context, without rereading credential state.
  bool get usesLocalOwnerGrant =>
      role == ManagementRole.owner &&
      _authorizedEpoch?.startsWith(_localOwnerEpochPrefix) == true;

  Future<bool> get localOwnerMode => database.schemaVersion < 59
      ? Future.value(false)
      : database.read(_localOwnerModeOn);

  Future<bool> _localOwnerModeOn(DatabaseExecutor db) async {
    if (database.schemaVersion < 59) return false;
    final row = (await db.query(
      'store_feature_policy',
      columns: ['management_mode'],
      where: 'id=1',
    )).single;
    return row['management_mode'] == 'localOwner';
  }

  Future<void> requirePinAccessOn(DatabaseExecutor sql) async {
    if (await _localOwnerModeOn(sql)) {
      throw const AppError('storeProfileSensitiveNeedsPin');
    }
  }

  Future<String> _localOwnerEpochOn(DatabaseExecutor db) async {
    final state = (await db.rawQuery('''
      SELECT p.task_pattern,p.onboarding_completed,a.revision,i.installation_id
      FROM store_feature_policy p
      JOIN management_access_epoch a ON a.id=1
      JOIN active_installation i ON i.id=1
      WHERE p.id=1 AND p.management_mode='localOwner'
      AND NOT EXISTS(SELECT 1 FROM management_credentials)
      AND NOT EXISTS(SELECT 1 FROM warehouse_credentials)
      AND NOT EXISTS(SELECT 1 FROM cashier_lock_policy
        WHERE enabled=1 AND pin_source='owner')
    ''')).singleOrNull;
    if (state == null ||
        state['task_pattern'] != 1 ||
        state['onboarding_completed'] != 1) {
      throw const AppError('sessionLockedEnterPinAgain');
    }
    return '$_localOwnerEpochPrefix${state['installation_id']}:${state['revision']}';
  }

  /// Called only for an explicit local route entry. No PIN verifier, fresh
  /// proof, employee role, or device pairing capability is created here.
  Future<void> enterLocalOwner() async {
    final generation = _generation;
    final attempt = ++_verificationAttempt;
    await loadSessionPolicy();
    final screen = await biometrics.screenState();
    if (screen.locked) throw const AppError('sessionLockedEnterPinAgain');
    await database.read((db) async {
      final epoch = await _localOwnerEpochOn(db);
      if (generation != _generation || attempt != _verificationAttempt) {
        throw const AppError('sessionLockedEnterPinAgain');
      }
      _publishGrant(ManagementRole.owner, epoch, screen.generation);
    });
  }

  Future<({LocalOwnerPinPreparation proof, String recoveryCode})>
  prepareLocalOwnerPin(String pin, String confirmation) async {
    await authorizeCurrent();
    if (!await localOwnerMode) throw const AppError('pinAlreadyConfigured');
    _validatePin(pin);
    if (pin != confirmation) {
      throw const AppError('pinConfirmationDoesNotMatch');
    }
    final generation = _generation;
    final credentials = await _credentials(pin);
    await authorizeCurrent();
    if (generation != _generation) {
      throw const AppError('sessionLockedEnterPinAgain');
    }
    final proof = LocalOwnerPinPreparation._(credentials.$1, generation);
    _localPinPreparation = proof;
    return (proof: proof, recoveryCode: credentials.$2);
  }

  Future<void> finishLocalOwnerPin(LocalOwnerPinPreparation proof) async {
    await database.transaction((dbTxn) async {
      await authorize(dbTxn);
      if (!identical(_localPinPreparation, proof) ||
          proof._session != _generation ||
          !await _localOwnerModeOn(dbTxn)) {
        throw const AppError('sessionLockedEnterPinAgain');
      }
      await dbTxn.insert('management_credentials', proof._credentials);
      await dbTxn.rawUpdate(
        "UPDATE store_feature_policy SET management_mode='pin',revision=revision+1 WHERE id=1",
      );
      await dbTxn.rawUpdate(
        'UPDATE management_access_epoch SET revision=revision+1 WHERE id=1',
      );
      await audit(dbTxn, 'local_owner_pin_enabled');
      requireAccess();
      if (proof._session != _generation) {
        throw const AppError('sessionLockedEnterPinAgain');
      }
    });
    lock();
  }

  /// Lowering protection requires a fresh owner PIN, then revokes every grant.
  /// Live dependencies on the owner PIN must use their existing disable flow.
  Future<void> enableLocalOwnerMode() async {
    if (database.schemaVersion < 59) {
      throw const AppError('storeProfileChooseTemplate');
    }
    requireFresh('security');
    final generation = _generation;
    await database.transaction((dbTxn) async {
      await authorize(dbTxn);
      requireFresh('security');
      final policy = (await dbTxn.query(
        'store_feature_policy',
        where: 'id=1',
      )).single;
      if (policy['task_pattern'] != 1 ||
          (await dbTxn.query(
            'warehouse_credentials',
            columns: ['id'],
            limit: 1,
          )).isNotEmpty ||
          (await dbTxn.query(
            'lan_warehouse_devices',
            columns: ['authority'],
            limit: 1,
          )).isNotEmpty ||
          (await dbTxn.query(
            'cashier_lock_policy',
            where: "enabled=1 AND pin_source='owner'",
            limit: 1,
          )).isNotEmpty) {
        throw const AppError('storeProfileLocalOwnerConflict');
      }
      await dbTxn.delete('management_credentials', where: 'id=1');
      await dbTxn.rawUpdate(
        "UPDATE store_feature_policy SET management_mode='localOwner',onboarding_completed=1,revision=revision+1 WHERE id=1",
      );
      await dbTxn.rawUpdate(
        'UPDATE management_access_epoch SET revision=revision+1 WHERE id=1',
      );
      await audit(dbTxn, 'local_owner_enabled');
      requireFresh('security');
      if (generation != _generation) {
        throw const AppError('sessionLockedEnterPinAgain');
      }
    });
    lock();
    // The old enrollment is invalid as soon as its credential epoch is
    // removed. Clearing the platform binding is secondary to that revocation.
    await biometrics.clear(_bindingScope);
  }

  void discardLocalOwnerPin(LocalOwnerPinPreparation proof) {
    if (identical(_localPinPreparation, proof)) _localPinPreparation = null;
  }

  /// A lock or a later preparation invalidates an uncommitted sheet.
  bool hasLocalOwnerPinPreparation(LocalOwnerPinPreparation proof) =>
      identical(_localPinPreparation, proof) && proof._session == _generation;
}
