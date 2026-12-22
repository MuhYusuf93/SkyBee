part of 'finance_service.dart';

extension FinanceAccountOpening on FinanceService {
  /// A migrated account is eligible only before its first recorded movement.
  /// The original activation and its opening entries are immutable.
  Future<void> confirmAccountOpening({
    required int generation,
    required String id,
    required int revision,
    required AccountOpening opening,
    required FreshActionProof proof,
  }) => _write(generation, (db) async {
    _requireOpeningProof(opening, proof);
    if (!_corrected || opening.minor == null) throw _invalid;
    if (await _openingRecorded(db, id, opening)) return;
    final eligible = await db.rawQuery(
      '''
      SELECT 1 FROM finance_accounts a WHERE a.id=? AND a.revision=? AND a.archived=0
      AND EXISTS(SELECT 1 FROM finance_opening)
      AND NOT EXISTS(SELECT 1 FROM finance_entries e WHERE e.id='opening:'||a.id)
      AND NOT EXISTS(SELECT 1 FROM finance_lines l WHERE l.account_key=a.id)
      AND NOT EXISTS(SELECT 1 FROM finance_cash_corrections c WHERE c.account_id=a.id)
      ${_manual ? 'AND NOT EXISTS(SELECT 1 FROM finance_manual_lines l WHERE l.account_key=a.id)' : ''}
      ${_settlement ? 'AND NOT EXISTS(SELECT 1 FROM finance_settlements p WHERE p.destination_id=a.id OR p.provider_id=a.id)' : ''}
      ''',
      [id, revision],
    );
    if (eligible.isEmpty) throw _stale;
    await _recordAccountOpening(db, id, opening);
  }, proof: proof);

  static void _requireOpeningProof(
    AccountOpening opening,
    FreshActionProof? proof,
  ) {
    if (proof == null) throw const AppError('m51FreshAuthenticationRequired');
    EntityId(opening.operation);
    final value = opening.minor;
    if (value != null && (value < 0 || value > Money.maxAmountMinor)) {
      throw _invalid;
    }
  }

  static Future<bool> _openingRecorded(
    DatabaseExecutor db,
    String account,
    AccountOpening opening,
  ) async {
    final row = (await db.query(
      'finance_account_openings',
      where: 'operation_id=?',
      whereArgs: [opening.operation],
    )).singleOrNull;
    if (row == null) return false;
    if (row['account_id'] != account || row['opening_minor'] != opening.minor) {
      throw _stale;
    }
    return true;
  }

  Future<void> _recordAccountOpening(
    Transaction db,
    String account,
    AccountOpening opening,
  ) async {
    final settings = await FinanceService._settings(db);
    final at = access.clock.milliseconds;
    final entry = 'opening:$account';
    final amount = opening.minor;
    final mappingEpoch = (await db.rawQuery(
      'SELECT COALESCE(MAX(epoch),0) AS epoch FROM finance_mappings',
    )).single['epoch'];
    final batch = db.batch()
      ..insert('finance_account_openings', {
        'account_id': account,
        'operation_id': opening.operation,
        'entry_id': entry,
        'opening_minor': amount,
        'effective_at': at,
        'time_zone': settings['time_zone'],
      });
    if (amount != null) {
      batch
        ..insert('finance_lines', {
          'entry_id': entry,
          'leg': 'position',
          'account_key': account,
          'account_id': account,
          'minor': amount,
          'residual': 0,
        })
        ..insert('finance_lines', {
          'entry_id': entry,
          'leg': 'offset',
          'account_key': 'openingOffset',
          'minor': -amount,
          'residual': 0,
        });
    }
    batch.insert('finance_entries', {
      'id': entry,
      'kind': 'opening',
      'source_id': account,
      'related_id': opening.operation,
      'source_at': at,
      'time_zone': settings['time_zone'],
      'currency_code': settings['currency_code'],
      'currency_scale': settings['currency_scale'],
      'coverage': amount == null ? financeUnknownOpening : 0,
      'mapping_epoch': mappingEpoch,
    });
    await batch.apply(noResult: true);
    await access.audit(
      db,
      'finance_account_opening_confirmed',
      entityId: opening.operation,
    );
  }
}
