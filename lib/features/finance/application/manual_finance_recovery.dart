part of 'finance_service.dart';

typedef ManualFinancePosition = ({BigInt recorded, bool known});
typedef ManualFinanceEffect = ({ManualFinancePosition before, BigInt change});

/// The original is read from the canonical journal. New movements use the
/// same typed direction as posting, and cover both sides of a transfer.
Map<String, ManualFinanceEffect> previewManualFinance(
  FinanceSummary summary,
  ManualFinanceInput input,
  List<Map<String, Object?>> originalLines,
) {
  final delta =
      BigInt.from(input.money.amountMinor * input.kind.direction) * _unit;
  final net = <String, BigInt>{
    input.account: delta,
    ?input.destination: -delta,
  };
  for (final line in originalLines) {
    if (line['account_id'] case final String id) {
      net[id] = (net[id] ?? BigInt.zero) - _micros(line);
    }
  }
  return {
    for (final account in summary.accounts)
      if (net[account['id']] case final change?)
        account['id'] as String: (
          before: (
            recorded: summary.balance[account['id']] ?? BigInt.zero,
            known: account['opening_known'] == 1,
          ),
          change: change,
        ),
  };
}

enum ManualFinanceAction { post, reverse, metadata }

enum ManualFinanceAttemptState { pending, failed, committed }

final class ManualFinanceAttempt {
  ManualFinanceAttempt._(Map<String, Object?> row)
    : id = row['id'] as String,
      cashier = row['actor'] == 'cashier',
      action = ManualFinanceAction.values.byName(row['action'] as String),
      _payload = row['payload'] as String,
      state = ManualFinanceAttemptState.values.byName(row['state'] as String);

  static ManualFinanceAttempt post(
    ManualFinanceInput input, {
    bool cashier = false,
    String? replaces,
    String? reason,
    Map<String, ManualFinancePosition>? preview,
  }) => ManualFinanceAttempt._({
    'id': input.operation,
    'actor': cashier ? 'cashier' : 'owner',
    'action': 'post',
    'payload': jsonEncode([
      jsonDecode(input.request(replaces, reason)),
      if (preview == null)
        null
      else
        {
          for (final entry in preview.entries)
            entry.key: [entry.value.recorded.toString(), entry.value.known],
        },
    ]),
    'state': 'pending',
  });

  static ManualFinanceAttempt reverse(
    String operation,
    String original,
    String reason,
  ) => ManualFinanceAttempt._({
    'id': operation,
    'actor': 'owner',
    'action': 'reverse',
    'payload': jsonEncode([original, reason.trim()]),
    'state': 'pending',
  });

  static ManualFinanceAttempt metadata(
    String operation,
    String original, {
    required int revision,
    required String? category,
    required String note,
    required String reason,
  }) => ManualFinanceAttempt._({
    'id': operation,
    'actor': 'owner',
    'action': 'metadata',
    'payload': jsonEncode([
      original,
      revision,
      category,
      note.trim(),
      reason.trim(),
    ]),
    'state': 'pending',
  });

  final String id, _payload;
  final bool cashier;
  final ManualFinanceAction action;
  final ManualFinanceAttemptState state;
  List<dynamic> get _args => jsonDecode(_payload) as List<dynamic>;
  List<dynamic> get _postArgs => _args.first as List<dynamic>;
  ManualFinanceKind? get kind => action == ManualFinanceAction.post
      ? ManualFinanceKind.values.byName(_postArgs[0] as String)
      : null;
  bool get needsProof =>
      !cashier &&
      (action != ManualFinanceAction.post ||
          !kind!.categorized ||
          _postArgs[15] != null ||
          _postArgs[10] != null);
  String get _actor => cashier ? 'cashier' : 'owner';
  String get transactionId =>
      action == ManualFinanceAction.metadata ? _args[0] as String : id;
  int? get amountMinor =>
      action == ManualFinanceAction.post ? _postArgs[3] as int : null;
  CurrencyPolicy? get currency => action == ManualFinanceAction.post
      ? CurrencyPolicy.forCode(_postArgs[4] as String)
      : null;

  ManualFinanceInput _input() {
    final a = _postArgs;
    final currency = CurrencyPolicy.forCode(a[4] as String);
    return ManualFinanceInput(
      operation: id,
      kind: kind!,
      account: a[1] as String,
      destination: a[2] as String?,
      money: Money(a[3] as int, currency.code, a[5] as int),
      zone: a[6] as String,
      category: a[7] as String?,
      effectiveAt: a[8] as int?,
      note: a[9] as String,
      residualAccount: a[10] as String?,
      expectedResidual: a[11] == null ? null : BigInt.parse(a[11] as String),
      confirmedMovement: a[12] as bool,
      session: a[13] as String?,
      pieces: a[14] == null
          ? null
          : CashPieces.decode(currency, a[14] as String),
    );
  }

  Map<String, ManualFinancePosition>? _preview() {
    final positions = _args[1] as Map<String, dynamic>?;
    return positions?.map((key, value) {
      final pair = value as List<dynamic>;
      return MapEntry(key, (
        recorded: BigInt.parse(pair[0] as String),
        known: pair[1] as bool,
      ));
    });
  }
}

extension ManualFinanceRecovery on FinanceService {
  bool get _ownerResolution =>
      access.database.schemaVersion >= financeSettlementVersion;

  Future<ManualFinanceAttempt?> _recoverOn(
    DatabaseExecutor db,
    bool cashier,
  ) async {
    final row = (await db.query(
      'finance_manual_attempts',
      where: 'actor=? AND acknowledged=0',
      whereArgs: [cashier ? 'cashier' : 'owner'],
    )).singleOrNull;
    if (row == null) return null;
    final attempt = ManualFinanceAttempt._(row);
    if (_ownerResolution &&
        cashier &&
        !await _cashierAttemptAllowed(db, attempt)) {
      throw const AppError('financeCashierResolutionRequired');
    }
    await _authorizeAttempt(db, attempt);
    return attempt;
  }

  Future<ManualFinanceAttempt?> manualRecovery({bool cashier = false}) {
    if (!_durableManual) return Future.value();
    Future<ManualFinanceAttempt?> read(DatabaseExecutor db) =>
        _recoverOn(db, cashier);
    return cashier ? _cashStore.read(access.database, read) : _read(read);
  }

  Future<void> _authorizeAttempt(
    DatabaseExecutor db,
    ManualFinanceAttempt attempt,
  ) async {
    if (!attempt.cashier) return;
    if (!await _cashierAttemptAllowed(db, attempt)) {
      throw _invalid;
    }
  }

  Future<bool> _cashierAttemptAllowed(
    DatabaseExecutor db,
    ManualFinanceAttempt attempt,
  ) async {
    if (attempt.action != ManualFinanceAction.post) return false;
    final input = attempt._input();
    final policy = await _manualPolicyOn(db);
    return input.kind.categorized &&
        (policy.flags & policy.cashierFlags & input.kind.flag) != 0 &&
        input.account == await _mappedDrawer(db) &&
        attempt._postArgs[15] == null &&
        input.residualAccount == null;
  }

  Future<ManualFinanceAttempt?> _blockedCashierAttempt(
    DatabaseExecutor db,
  ) async {
    if (!_ownerResolution) throw _invalid;
    final row = (await db.query(
      'finance_manual_attempts',
      where: "actor='cashier' AND acknowledged=0",
    )).singleOrNull;
    if (row == null) return null;
    final attempt = ManualFinanceAttempt._(row);
    return await _cashierAttemptAllowed(db, attempt) ? null : attempt;
  }

  /// The owner can inspect the blocked operation only with fresh authorization.
  Future<ManualFinanceAttempt?> inspectBlockedCashierAttempt({
    required int generation,
    required FreshActionProof proof,
  }) => _write(generation, _blockedCashierAttempt, proof: proof);

  /// Retiring a blocked operation never executes it or alters its source facts.
  Future<void> resolveBlockedCashierAttempt({
    required int generation,
    required String id,
    required ManualFinanceAttemptState expectedState,
    required String reason,
    required FreshActionProof proof,
  }) => _write(generation, (db) async {
    final clean = reason.trim();
    if (clean.isEmpty || clean.length > 1000) throw _invalid;
    final prior = (await db.query(
      'finance_cashier_resolutions',
      where: 'operation_id=?',
      whereArgs: [id],
    )).singleOrNull;
    if (prior != null) {
      if (prior['old_state'] != expectedState.name ||
          prior['reason'] != clean) {
        throw _stale;
      }
      return;
    }
    final attempt = await _blockedCashierAttempt(db);
    if (attempt == null || attempt.id != id || attempt.state != expectedState) {
      throw _stale;
    }
    final facts = (await db.rawQuery(
      '''SELECT t.actor,p.id AS proof
        FROM finance_manual_transactions t LEFT JOIN finance_manual_postings p ON p.id=t.id
        WHERE t.id=?''',
      [id],
    )).singleOrNull;
    final committed = expectedState == ManualFinanceAttemptState.committed;
    final hasCashierProof =
        facts?['actor'] == 'cashier' && facts?['proof'] == id;
    if (committed ? !hasCashierProof : facts != null) {
      throw _invalid;
    }
    if (committed) {
      await db.update(
        'finance_manual_attempts',
        {'acknowledged': 1},
        where: 'id=?',
        whereArgs: [id],
      );
    } else {
      await db.delete(
        'finance_manual_attempts',
        where: 'id=?',
        whereArgs: [id],
      );
    }
    await db.insert('finance_cashier_resolutions', {
      'operation_id': id,
      'old_state': expectedState.name,
      'reason': clean,
      'recorded_at': access.clock.milliseconds,
    });
    await access.audit(db, cashierResolutionAudit, entityId: id);
  }, proof: proof);

  Future<T> _attemptWrite<T>(
    int generation,
    bool cashier,
    Future<T> Function(Transaction db) write, {
    FreshActionProof? proof,
  }) {
    if (cashier && proof != null) {
      access.releaseClaim(proof);
      throw _invalid;
    }
    return cashier
        ? _cashStore.write(
            access.database,
            write,
            expectedGeneration: generation,
          )
        : _write(generation, write, proof: proof);
  }

  /// Durable before the posting transaction begins. A different input cannot
  /// overwrite the active request even if a second route submits concurrently.
  Future<void> prepareManualAttempt(
    ManualFinanceAttempt attempt, {
    required int generation,
  }) => _attemptWrite(generation, attempt.cashier, (db) async {
    if (!_durableManual || attempt.id.length != 36) throw _invalid;
    await _authorizeAttempt(db, attempt);
    if (_ownerResolution &&
        (await db.query(
          'finance_cashier_resolutions',
          columns: ['operation_id'],
          where: 'operation_id=?',
          whereArgs: [attempt.id],
        )).isNotEmpty) {
      throw _stale;
    }
    final prior = (await db.query(
      'finance_manual_attempts',
      where: 'id=?',
      whereArgs: [attempt.id],
    )).singleOrNull;
    if (prior != null) {
      if (prior['payload'] != attempt._payload ||
          prior['actor'] != attempt._actor ||
          prior['action'] != attempt.action.name) {
        throw _stale;
      }
      return;
    }
    if ((await db.query(
      'finance_manual_attempts',
      columns: ['id'],
      where: 'actor=? AND acknowledged=0',
      whereArgs: [attempt._actor],
    )).isNotEmpty) {
      throw const AppError('financeRecoveryRequired');
    }
    await db.insert('finance_manual_attempts', {
      'id': attempt.id,
      'actor': attempt._actor,
      'action': attempt.action.name,
      'payload': attempt._payload,
      'state': 'pending',
    });
  });

  Future<ManualFinanceAttempt> submitManualAttempt(
    String operation, {
    required int generation,
    bool cashier = false,
    FreshActionProof? proof,
  }) async {
    try {
      return await _attemptWrite(generation, cashier, (db) async {
        final attempt = await _attemptById(db, operation, cashier);
        await _authorizeAttempt(db, attempt);
        if (attempt.state == ManualFinanceAttemptState.committed) {
          return attempt;
        }
        if (attempt.needsProof && proof == null) throw _invalid;
        final a = attempt._args;
        switch (attempt.action) {
          case ManualFinanceAction.post:
            final request = attempt._postArgs;
            final replaces = request[15] as String?;
            final preview = attempt._preview();
            if (replaces != null && preview == null) throw _invalid;
            await _postManualOn(
              db,
              attempt._input(),
              cashier: cashier,
              authorized: proof != null,
              replaces: replaces,
              reason: request[16] as String?,
              preview: preview,
            );
          case ManualFinanceAction.reverse:
            await _reverseOn(
              db,
              id: a[0] as String,
              operation: operation,
              reason: a[1] as String,
            );
          case ManualFinanceAction.metadata:
            await _correctDrawerMetadataOn(db, operation, a);
        }
        await db.update(
          'finance_manual_attempts',
          {'state': 'committed'},
          where: 'id=?',
          whereArgs: [operation],
        );
        return _attemptById(db, operation, cashier);
      }, proof: proof);
    } on Object {
      // A commit followed by lost acknowledgement must stay committed.
      try {
        await _attemptWrite(generation, cashier, (db) async {
          await db.update(
            'finance_manual_attempts',
            {'state': 'failed'},
            where: "id=? AND actor=? AND state='pending'",
            whereArgs: [operation, cashier ? 'cashier' : 'owner'],
          );
        });
      } on Object {
        // Pending is also recoverable after a failure of the local writer.
      }
      rethrow;
    }
  }

  Future<ManualFinanceAttempt> _attemptById(
    DatabaseExecutor db,
    String id,
    bool cashier,
  ) async {
    final row = (await db.query(
      'finance_manual_attempts',
      where: 'id=? AND actor=?',
      whereArgs: [id, cashier ? 'cashier' : 'owner'],
    )).singleOrNull;
    if (row == null) throw _stale;
    return ManualFinanceAttempt._(row);
  }

  Future<void> finishManualAttempt(
    String id, {
    required int generation,
    bool cashier = false,
    bool discard = false,
  }) => _attemptWrite(generation, cashier, (db) async {
    final attempt = await _attemptById(db, id, cashier);
    await _authorizeAttempt(db, attempt);
    if (attempt.state == ManualFinanceAttemptState.committed) {
      await db.update(
        'finance_manual_attempts',
        {'acknowledged': 1},
        where: 'id=?',
        whereArgs: [id],
      );
    } else if (discard) {
      await db.delete(
        'finance_manual_attempts',
        where: 'id=?',
        whereArgs: [id],
      );
    } else {
      throw _stale;
    }
  });

  Future<void> _correctDrawerMetadataOn(
    Transaction db,
    String id,
    List<dynamic> args,
  ) async {
    final [
      String original,
      int revision,
      String? category,
      String note,
      String reason,
    ] = args;
    if (reason.trim().isEmpty || reason.length > 1000 || note.length > 1000) {
      throw _invalid;
    }
    final row = (await db.rawQuery(
      '''SELECT t.*,p.drawer_event FROM finance_manual_effective t
      JOIN finance_manual_postings p ON p.id=t.id WHERE t.id=?''',
      [original],
    )).singleOrNull;
    if (row == null ||
        row['drawer_event'] == null ||
        row['reverses'] != null ||
        row['metadata_revision'] != revision) {
      throw _stale;
    }
    final sameCategory = category == row['effective_category_id'];
    final chosen = category == null || sameCategory
        ? null
        : (await db.query(
            'finance_manual_categories',
            where: 'id=? AND kind=? AND archived=0',
            whereArgs: [category, row['kind']],
          )).singleOrNull;
    final kind = ManualFinanceKind.values.byName(row['kind'] as String);
    if (kind.categorized != (category != null) ||
        category != null && !sameCategory && chosen == null) {
      throw _invalid;
    }
    if (sameCategory && row['effective_note'] == note) {
      throw _invalid;
    }
    await db.insert('finance_manual_metadata', {
      'id': id,
      'transaction_id': original,
      'revision': revision + 1,
      'category_id': category,
      'category_name': sameCategory
          ? row['effective_category_name']
          : chosen?['name'],
      'category_seed': sameCategory
          ? row['effective_category_seed']
          : chosen != null && chosen['name'] == chosen['seed']
          ? chosen['seed']
          : null,
      'note': note,
      'reason': reason,
      'recorded_at': access.clock.milliseconds,
    });
    await access.audit(db, manualFinanceMetadataAudit, entityId: id);
  }
}
