part of 'finance_service.dart';

typedef ManualFinancePolicy = ({int flags, int cashierFlags, String zone});
typedef ManualFinanceOptions = ({
  CurrencyPolicy currency,
  List<Map<String, Object?>> accounts,
  List<Map<String, Object?>> categories,
  String zone,
  String? drawer,
  bool drawerTracking,
  String? session,
  int generation,
});

final class ManualFinanceInput {
  const ManualFinanceInput({
    required this.operation,
    required this.kind,
    required this.account,
    required this.money,
    required this.zone,
    this.destination,
    this.category,
    this.effectiveAt,
    this.note = '',
    this.residualAccount,
    this.expectedResidual,
    this.confirmedMovement = false,
    this.session,
    this.pieces,
  });

  final ManualFinanceKind kind;
  final String operation, account, zone, note;
  final String? destination, category, residualAccount, session;
  final Money money;
  final int? effectiveAt;
  final BigInt? expectedResidual;
  final bool confirmedMovement;
  final CashPieces? pieces;

  String request(String? replaces, String? reason) => jsonEncode([
    kind.name,
    account,
    destination,
    money.amountMinor,
    money.currencyCode,
    money.scale,
    zone,
    category,
    effectiveAt,
    note.trim(),
    residualAccount,
    expectedResidual?.toString(),
    confirmedMovement,
    session,
    pieces?.encode(),
    replaces,
    reason?.trim(),
  ]);
}

extension ManualFinanceService on FinanceService {
  Future<ManualFinancePolicy> _manualPolicyOn(DatabaseExecutor db) async {
    final row = (await db.rawQuery('''
      SELECT p.flags,p.cashier_flags,f.profile_origin,s.time_zone
      FROM finance_manual_policy p,store_feature_policy f,store_settings s
      WHERE p.id=1 AND f.id=1 AND s.id=1''')).single;
    return (
      flags:
          row['flags'] as int? ??
          manualFinanceDefaultFlags(row['profile_origin'] as String?),
      cashierFlags: row['cashier_flags'] as int,
      zone: row['time_zone'] as String,
    );
  }

  Future<ManualFinancePolicy> manualPolicy() => _read(_manualPolicyOn);

  Future<void> saveManualPolicy({
    required int generation,
    required ManualFinancePolicy expected,
    required int flags,
    required int cashierFlags,
    required FreshActionProof proof,
  }) => _write(generation, (db) async {
    if (flags < 0 || flags > 63 || cashierFlags < 0 || cashierFlags > 3) {
      throw _invalid;
    }
    if (await _manualPolicyOn(db) != expected) throw _stale;
    await db.update('finance_manual_policy', {
      'flags': flags,
      'cashier_flags': cashierFlags,
    }, where: 'id=1');
    await access.audit(db, 'finance_manual_policy');
  }, proof: proof);

  Future<List<Map<String, Object?>>> manualCategories() => _read(
    (db) => db.query(
      'finance_manual_categories',
      orderBy: 'archived,kind,normalized,id',
    ),
  );

  Future<void> saveManualCategory({
    required int generation,
    required ManualFinanceKind kind,
    String? id,
    required String name,
    required bool archived,
    int? revision,
  }) => _write(generation, (db) async {
    final clean = name.trim();
    if (!kind.categorized || clean.isEmpty || clean.length > 64) throw _invalid;
    final old = id == null
        ? null
        : (await db.query(
            'finance_manual_categories',
            where: 'id=? AND revision=? AND kind=?',
            whereArgs: [id, revision, kind.name],
          )).singleOrNull;
    if (id != null && old == null) throw _stale;
    final normalized = clean == old?['name']
        ? old!['normalized'] as String
        : normalizeName(clean);
    if ((await db.query(
      'finance_manual_categories',
      columns: ['id'],
      where: 'kind=? AND normalized=? AND id<>?',
      whereArgs: [kind.name, normalized, id ?? ''],
      limit: 1,
    )).isNotEmpty) {
      throw const AppError('financeDuplicate');
    }
    if (id == null) {
      if ((await db.rawQuery(
                'SELECT COUNT(*) FROM finance_manual_categories',
              )).single.values.single
              as int >=
          250) {
        throw _invalid;
      }
      await db.insert('finance_manual_categories', {
        'id': FinanceService._ids.next().value,
        'kind': kind.name,
        'name': clean,
        'normalized': normalized,
      });
    } else {
      await db.update(
        'finance_manual_categories',
        {
          'name': clean,
          'normalized': normalized,
          'archived': archived ? 1 : 0,
          'revision': revision! + 1,
        },
        where: 'id=?',
        whereArgs: [id],
      );
    }
    await access.audit(db, 'finance_manual_category', entityId: id);
  });

  Future<String?> _mappedDrawer(DatabaseExecutor db) =>
      financeMappedDrawerOn(db);

  Future<void> _requireManualKind(
    DatabaseExecutor db,
    ManualFinanceKind kind, {
    required bool cashier,
  }) async {
    final policy = await _manualPolicyOn(db);
    if (policy.flags & kind.flag == 0 ||
        cashier &&
            (!kind.categorized || policy.cashierFlags & kind.flag == 0)) {
      throw const AppError('financeManualUnavailable');
    }
  }

  Future<int> cashierManualFlags() =>
      _cashStore.read(access.database, (db) async {
        if (await FinanceService._opening(db) == null ||
            await _mappedDrawer(db) == null) {
          return 0;
        }
        final policy = await _manualPolicyOn(db);
        return policy.flags & policy.cashierFlags;
      });

  Future<ManualFinanceOptions> manualOptions(
    ManualFinanceKind kind, {
    bool cashier = false,
  }) {
    Future<ManualFinanceOptions> read(DatabaseExecutor db) async {
      await _requireManualKind(db, kind, cashier: cashier);
      return _manualOptionsOn(db, kind, cashier: cashier);
    }

    return cashier ? _cashStore.read(access.database, read) : _read(read);
  }

  Future<ManualFinanceOptions> _manualOptionsOn(
    DatabaseExecutor db,
    ManualFinanceKind kind, {
    bool cashier = false,
  }) async {
    if (await FinanceService._opening(db) == null) {
      throw const AppError('financeManualUnavailable');
    }
    final settings = await FinanceService._settings(db);
    final drawer = await _mappedDrawer(db);
    final zone = settings['time_zone'] as String;
    final tracking = (await CashDrawerLedger.operationalPolicyOn(
      db,
      _cashStore,
    )).active;
    final accounts = await db.query(
      'finance_accounts',
      columns: ['id', 'name', 'kind'],
      where: "archived=0 AND kind<>'pending'${cashier ? ' AND id=?' : ''}",
      whereArgs: cashier ? [drawer] : null,
      orderBy: 'normalized_name,id',
    );
    final session = !tracking || drawer == null
        ? null
        : (await db.rawQuery(
                '''SELECT s.id FROM cash_drawer_sessions s
          WHERE s.store_day=? AND s.time_zone=? AND s.currency_code=? AND
          NOT EXISTS(SELECT 1 FROM cash_drawer_closures c WHERE c.session_id=s.id)''',
                [access.clock.today(zone).iso, zone, settings['currency_code']],
              )).singleOrNull?['id']
              as String?;
    return (
      currency: CurrencyPolicy.forCode(settings['currency_code'] as String),
      accounts: accounts,
      categories: kind.categorized
          ? await db.query(
              'finance_manual_categories',
              columns: ['id', 'name', 'seed'],
              where: 'kind=? AND archived=0',
              whereArgs: [kind.name],
              orderBy: 'seed IS NULL,normalized,id',
            )
          : const <Map<String, Object?>>[],
      zone: zone,
      drawer: drawer,
      drawerTracking: tracking,
      session: session,
      generation: access.database.generation,
    );
  }

  Future<(BigInt value, bool known)> _manualBalance(
    DatabaseExecutor db,
    String id,
  ) async {
    final row = (await db.rawQuery(
      '''
      SELECT COALESCE(SUM(minor/1000000),0) AS blocks,
        COALESCE(SUM(minor%1000000),0) AS minor,COALESCE(SUM(residual),0) AS residual,
        COALESCE(MAX(entry_id='opening:'||?),0) AS known
      FROM $_lines WHERE account_key=?''',
      [id, id],
    )).single;
    return (
      BigInt.from(row['blocks'] as int) * _unit * _unit + _micros(row),
      row['known'] == 1,
    );
  }

  Future<void> postManual(
    ManualFinanceInput input, {
    required int generation,
    bool cashier = false,
    FreshActionProof? proof,
    String? replaces,
    String? reason,
  }) {
    if (cashier && proof != null) {
      access.releaseClaim(proof);
      throw _invalid;
    }
    Future<void> write(Transaction db) => _postManualOn(
      db,
      input,
      cashier: cashier,
      authorized: proof != null,
      replaces: replaces,
      reason: reason,
    );
    return cashier
        ? _cashStore.write(
            access.database,
            write,
            expectedGeneration: generation,
          )
        : _write(generation, write, proof: proof);
  }

  Future<void> _postManualOn(
    Transaction db,
    ManualFinanceInput input, {
    required bool cashier,
    required bool authorized,
    String? replaces,
    String? reason,
    Map<String, ManualFinancePosition>? preview,
  }) async {
    if (cashier &&
        (!input.kind.categorized ||
            replaces != null ||
            input.residualAccount != null)) {
      throw _invalid;
    }
    await _requireManualKind(db, input.kind, cashier: cashier);
    if ((replaces != null ||
            input.residualAccount != null ||
            !input.kind.categorized) &&
        !authorized) {
      throw _invalid;
    }
    final request = input.request(replaces, reason);
    final prior = await _manualById(db, input.operation);
    if (prior != null) {
      if (prior['request'] != request ||
          prior['actor'] != (cashier ? 'cashier' : 'owner')) {
        throw _stale;
      }
      return;
    }
    if (preview != null) {
      final original = replaces == null
          ? null
          : await _manualById(db, replaces);
      final affected = <String>{
        input.account,
        ?input.destination,
        if (original != null) ...[
          original['account_id'] as String,
          ?original['destination_id'] as String?,
        ],
      };
      if (affected.length != preview.length) throw _stale;
      for (final id in affected) {
        final (value, known) = await _manualBalance(db, id);
        if (preview[id] != (recorded: value, known: known)) throw _stale;
      }
    }
    if (replaces != null) {
      if (reason == null) throw _invalid;
      await _reverseOn(
        db,
        id: replaces,
        operation: FinanceService._ids.next().value,
        reason: reason,
      );
    }
    await _postOn(db, input, request, cashier: cashier, replaces: replaces);
  }

  Future<Map<String, Object?>?> _manualById(
    DatabaseExecutor db,
    String id,
  ) async => (await db.query(
    'finance_manual_transactions',
    where: 'id=?',
    whereArgs: [id],
  )).singleOrNull;

  Future<void> _postOn(
    Transaction db,
    ManualFinanceInput input,
    String request, {
    required bool cashier,
    String? replaces,
  }) async {
    final settings = await FinanceService._settings(db),
        opening = await FinanceService._opening(db);
    final amount = input.money.amountMinor, kind = input.kind;
    final now = access.clock.milliseconds, effective = input.effectiveAt ?? now;
    final zone = settings['time_zone'] as String,
        currency = CurrencyPolicy.forCode(settings['currency_code'] as String);
    if (opening == null ||
        input.zone != zone ||
        amount <= 0 ||
        amount > manualFinanceLimit ||
        input.money.currencyCode != currency.code ||
        input.money.scale != currency.scale ||
        input.operation.length != 36 ||
        input.note.trim().length > 1000 ||
        effective < (opening['cutoff_at'] as int) ||
        effective > now ||
        (kind == ManualFinanceKind.transfer) != (input.destination != null) ||
        input.account == input.destination ||
        kind.categorized != (input.category != null)) {
      throw _invalid;
    }

    final drawer = await _mappedDrawer(db);
    if (cashier && input.account != drawer) throw _invalid;
    for (final id in [input.account, ?input.destination]) {
      final account = (await db.rawQuery(
        '''SELECT a.*,o.effective_at FROM finance_accounts a
        LEFT JOIN finance_account_openings o ON o.account_id=a.id WHERE a.id=?''',
        [id],
      )).singleOrNull;
      if (account == null ||
          account['kind'] == 'pending' ||
          account['currency_code'] != currency.code ||
          account['currency_scale'] != currency.scale ||
          effective < (account['created_at'] as int) ||
          effective < (account['effective_at'] as int? ?? 0) ||
          (account['archived'] == 1) != (id == input.residualAccount)) {
        throw _invalid;
      }
    }

    final fundDelta = kind.direction * amount;
    if (input.residualAccount case final residual?) {
      if (replaces != null ||
          kind != ManualFinanceKind.transfer ||
          !input.confirmedMovement ||
          ![input.account, input.destination].contains(residual)) {
        throw _invalid;
      }
      final archived = (await db.query(
        'finance_accounts',
        columns: ['updated_at'],
        where: 'id=?',
        whereArgs: [residual],
      )).single;
      if (effective < (archived['updated_at'] as int)) throw _invalid;
      final (value, known) = await _manualBalance(db, residual);
      final delta =
          BigInt.from(residual == input.account ? fundDelta : -fundDelta) *
          _unit;
      if (!known ||
          value != input.expectedResidual ||
          value == BigInt.zero ||
          value.isNegative == delta.isNegative ||
          delta.abs() > value.abs()) {
        throw _stale;
      }
    }

    final category = input.category == null
        ? null
        : (await db.query(
            'finance_manual_categories',
            where: 'id=? AND kind=? AND archived=0',
            whereArgs: [input.category, kind.name],
          )).singleOrNull;
    if (kind.categorized && category == null) throw _invalid;
    final touchesDrawer =
        drawer != null &&
        (input.account == drawer || input.destination == drawer);
    final track =
        touchesDrawer &&
        (await CashDrawerLedger.operationalPolicyOn(db, _cashStore)).active;
    final pieces = input.pieces;
    final delta = track
        ? (input.account == drawer ? fundDelta : -fundDelta)
        : 0;
    if (track) {
      if (input.session == null ||
          pieces == null ||
          pieces.total.amountMinor != amount ||
          pieces.currency.code != currency.code ||
          pieces.currency.scale != currency.scale ||
          replaces != null ||
          access.clock.today(zone).iso !=
              access.clock.dateAt(effective, zone).iso) {
        throw const AppError('financeManualDrawer');
      }
      final session = (await db.query(
        'cash_drawer_sessions',
        columns: ['created_at'],
        where: 'id=?',
        whereArgs: [input.session],
      )).singleOrNull;
      if (session == null || effective < (session['created_at'] as int)) {
        throw const AppError('financeManualDrawer');
      }
    } else {
      if (input.session != null || pieces != null) throw _stale;
      if (effective != now &&
          (touchesDrawer || input.residualAccount != null)) {
        final day = access.clock.dateAt(effective, zone).iso;
        if ((await db.rawQuery(
          '''SELECT 1 FROM cash_drawer_sessions s
          JOIN cash_drawer_closures c ON c.session_id=s.id
          WHERE s.currency_code=? AND s.store_day=? AND s.created_at<=?
          AND c.created_at>=? LIMIT 1''',
          [currency.code, day, effective, effective],
        )).isNotEmpty) {
          throw const AppError('financeManualDrawer');
        }
      }
    }
    final epoch = (await db.rawQuery(
      'SELECT COALESCE(MAX(epoch),0) FROM finance_mappings',
    )).single.values.single;
    await db.insert('finance_manual_transactions', {
      'id': input.operation,
      'request': request,
      'kind': kind.name,
      'account_id': input.account,
      'destination_id': input.destination,
      'amount': amount,
      'category_id': input.category,
      'category_name': category?['name'],
      'category_seed': category != null && category['seed'] == category['name']
          ? category['seed']
          : null,
      'effective_at': effective,
      'posted_at': now,
      'time_zone': zone,
      'currency_code': currency.code,
      'currency_scale': currency.scale,
      'mapping_epoch': epoch,
      'actor': cashier ? 'cashier' : 'owner',
      'note': input.note.trim(),
      'replaces': replaces,
      'residual_account': input.residualAccount,
      'drawer_session': input.session,
      'drawer_delta': delta,
    });
    String? drawerEvent;
    if (track) {
      final empty = CashPieces(currency, {});
      final id = await CashDrawerLedger.postOn(
        db,
        _cashStore,
        sourceKind: delta > 0 ? 'journal_in' : 'journal_out',
        sourceId: EntityId(input.operation),
        currency: currency,
        sessionId: EntityId(input.session!),
        incoming: delta > 0 ? pieces! : empty,
        outgoing: delta < 0 ? pieces! : empty,
        reason: input.note.trim().isEmpty
            ? 'Keuangan Usaha'
            : input.note.trim(),
        operationKey: '$manualDrawerPrefix${input.operation}',
      );
      if (id == null) throw _stale;
      drawerEvent = id.value;
    }
    await _sealManual(db, input.operation, zone, drawerEvent, cashier: cashier);
  }

  Future<void> _sealManual(
    Transaction db,
    String id,
    String zone,
    String? drawer, {
    required bool cashier,
  }) async {
    await db.rawInsert(
      'INSERT INTO finance_manual_lines SELECT * FROM $manualFinanceLegs WHERE id=?',
      [id],
    );
    await db.insert('finance_manual_postings', {
      'id': id,
      'time_zone': zone,
      'drawer_event': drawer,
    });
    if (cashier) {
      await _cashStore.audit(db, 'finance_manual_posted', id);
    } else {
      await access.audit(db, 'finance_manual_posted', entityId: id);
    }
  }

  Future<void> reverseManual({
    required String id,
    required String operation,
    required String reason,
    required int generation,
    required FreshActionProof proof,
  }) => _write(
    generation,
    (db) => _reverseOn(db, id: id, operation: operation, reason: reason),
    proof: proof,
  );

  Future<void> _reverseOn(
    Transaction db, {
    required String id,
    required String operation,
    required String reason,
  }) async {
    final clean = reason.trim(), request = jsonEncode([id, reason.trim()]);
    final prior = await _manualById(db, operation);
    if (prior != null) {
      if (prior['request'] != request || prior['reverses'] != id) throw _stale;
      return;
    }
    final original = await _manualById(db, id);
    if (operation.length != 36 ||
        clean.isEmpty ||
        clean.length > 1000 ||
        original == null ||
        original['reverses'] != null ||
        (await db.query(
          'finance_manual_transactions',
          columns: ['id'],
          where: 'reverses=?',
          whereArgs: [id],
        )).isNotEmpty) {
      throw _invalid;
    }
    if (original['drawer_session'] != null) {
      throw const AppError('financeManualDrawerCorrection');
    }
    if (access.database.schemaVersion >= payrollFinanceVersion &&
        (await db.rawQuery(
          '''SELECT 1 FROM finance_payroll_legacy_reviews r
          WHERE r.manual_id=? AND $activePayrollExpenseReview LIMIT 1''',
          [id],
        )).isNotEmpty) {
      throw const AppError('payrollFinanceLegacyReview');
    }
    final now = access.clock.milliseconds;
    if (now < (original['posted_at'] as int)) throw _invalid;
    final epoch = (await db.rawQuery(
      'SELECT COALESCE(MAX(epoch),0) FROM finance_mappings',
    )).single.values.single;
    final fact = {...original}
      ..remove('sequence')
      ..addAll({
        'id': operation,
        'request': request,
        'actor': 'owner',
        'note': clean,
        'posted_at': now,
        'mapping_epoch': epoch,
        'reverses': id,
        'replaces': null,
      });
    await db.insert('finance_manual_transactions', fact);
    await _sealManual(
      db,
      operation,
      fact['time_zone'] as String,
      null,
      cashier: false,
    );
  }
}
