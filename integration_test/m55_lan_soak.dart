import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/demo/skybee_additive_upgrade.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/data/repositories/sqlite_reports_repository.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/lan/application/lan_host.dart';
import 'package:kasir_app/features/lan/application/lan_transport.dart';
import 'package:kasir_app/features/lan/application/lan_warehouse.dart';
import 'package:path/path.dart' as paths;
import 'package:sqflite/sqflite.dart';

/// A disposable engineering driver, never included in an ordinary entrypoint.
/// Uses the existing encrypted synthetic campaign and production services on
/// each phone. No test binding, HTTP stub, extra wake lock or SQL writer exists.
Future<void> main() async {
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      DatabaseCoordinator.androidDatabaseName !=
          'm5_acceptance_202611290155.db') {
    throw StateError('Existing isolated M55 campaign required');
  }
  WidgetsFlutterBinding.ensureInitialized();
  final runner = _Soak();
  runApp(MaterialApp(home: _Dashboard(runner)));
  WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(runner.run()));
}

class _Soak extends ChangeNotifier {
  late Directory directory;
  late AppServices app;
  late LanWarehouse warehouse;
  DatabaseCoordinator? database;
  String role = 'unknown', state = 'initializing';
  bool pause = false;
  final facts = <String, dynamic>{};
  int reads = 0, receipts = 0, sales = 0, errors = 0;
  final latencies = <int>[], checkoutLatencies = <int>[];
  int? lastReadMs;
  int maxReadGapMs = 0;

  void check(bool condition, String code) {
    if (!condition) throw StateError(code);
  }

  Future<void> checkpoint() async {
    facts.addAll({
      'role': role,
      'state': state,
      'updatedAtMs': DateTime.now().millisecondsSinceEpoch,
      'reads': reads,
      'receipts': receipts,
      'sales': sales,
      'transportErrors': errors,
      'pendingOperation': warehouse.operation != null,
      'draftLines': warehouse.lines.length,
      'maxReadGapMs': maxReadGapMs,
    });
    final target = File(paths.join(directory.path, 'status.json'));
    final temporary = File('${target.path}.tmp');
    await temporary.writeAsString(jsonEncode(facts), flush: true);
    await temporary.rename(target.path);
    notifyListeners();
  }

  Future<void> event(
    String kind,
    Map<String, dynamic> values,
  ) => File(paths.join(directory.path, 'events.jsonl')).writeAsString(
    '${jsonEncode({'runId': facts['runId'], 'atMs': DateTime.now().millisecondsSinceEpoch, 'kind': kind, ...values})}\n',
    mode: FileMode.append,
    flush: true,
  );

  Future<Map<String, dynamic>?> control() async {
    final file = File(paths.join(directory.path, 'control.json'));
    if (!await file.exists()) return null;
    final value = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    check(
      RegExp(r'^[0-9]{12,20}$').hasMatch(value['runId'] as String),
      'invalidRun',
    );
    check(value['role'] == role, 'wrongRole');
    return value;
  }

  Future<bool> shouldPause() async =>
      pause || await File(paths.join(directory.path, 'pause.request')).exists();

  Future<void> audit() async {
    final db = database!;
    facts['audit'] = await db.read((sql) async {
      await DatabaseValidation.integrity(sql);
      check(
        (await SqliteReportsRepository.reconcileDatabase(sql)).consistent,
        'ledgerMismatch',
      );
      final product = (await sql.query('products', limit: 2)).single;
      check(product['name'] == 'M55 Synthetic Rice', 'wrongProduct');
      final stock = product['stock_quantity'] as int;
      check(
        product['inventory_value_micros'] == stock * 1000000000,
        'wrongValue',
      );
      final operations = await sql.query('lan_receipt_operations');
      final posted = operations
          .where((row) => row['receipt_id'] != null)
          .toList();
      check(
        posted.map((row) => row['receipt_id']).toSet().length == posted.length,
        'duplicateReceipt',
      );
      check(
        operations.every(
          (row) => row['receipt_id'] != null || row['rejection'] != null,
        ),
        'unknownHostOperation',
      );
      final items = await sql.query('sale_transaction_items');
      for (final item in items) {
        check(
          item['quantity'] == 1 &&
              item['unit_price_rupiah'] == 20000 &&
              item['total_rupiah'] == 20000 &&
              item['cost_micros'] == 1000000000,
          'saleSnapshotMismatch',
        );
      }
      final payments = await sql.query('payments');
      final allocations = await sql.query('payment_allocations');
      check(
        payments.length == items.length && allocations.length == items.length,
        'paymentCountMismatch',
      );
      check(
        allocations.every((row) => row['amount_rupiah'] == 20000),
        'paymentValueMismatch',
      );
      if (role == 'client') {
        check(
          stock == 5 && posted.isEmpty && items.isEmpty,
          'clientDatabaseWritten',
        );
      }
      return {
        'stock': stock,
        'valueMicros': product['inventory_value_micros'],
        'receipts': posted.length,
        'rejections': operations.length - posted.length,
        'sales': items.length,
        'payments': payments.length,
        'integrity': 'ok',
        'ledger': 'balanced',
      };
    });
  }

  Map<String, int> distribution(List<int> values) {
    if (values.isEmpty) return {'samples': 0};
    final sorted = [...values]..sort();
    return {
      'samples': sorted.length,
      'medianMicros': sorted[(sorted.length - 1) ~/ 2],
      'p95Micros': sorted[((sorted.length - 1) * .95).ceil()],
      'maxMicros': sorted.last,
    };
  }

  Future<void> run() async {
    // Missing campaign files must fail before the coordinator can create a DB.
    final location = paths.join(
      await getDatabasesPath(),
      DatabaseCoordinator.androidDatabaseName,
    );
    check(await File(location).exists(), 'campaignMissing');
    final sandbox = paths.dirname(paths.dirname(location));
    check(
      paths.basename(sandbox) == 'com.example.kasir_app.integration',
      'isolatedSandboxRequired',
    );
    directory = Directory(paths.join(sandbox, 'files', 'm55_soak'));
    await directory.create(recursive: true);
    warehouse = LanWarehouse(lanStorage());
    await warehouse.load();
    role = warehouse.paired ? 'client' : 'host';
    try {
      database = await DatabaseCoordinator.android();
      // Compare the retained campaign facts before any schema upgrade.
      await SkybeeAdditiveUpgrade.run(
        database!,
        File(
          paths.join(
            directory.path,
            'campaign-upgrade-v${Schema.version}.json',
          ),
        ),
        previousReport: File(
          paths.join(
            directory.path,
            'campaign-upgrade-v${Schema.version - 1}.json',
          ),
        ),
      );
      app = AppServices(database!);
      check(
        warehouse.operation == null && warehouse.lines.isEmpty,
        'existingPendingDraft',
      );
      await audit();
      facts['baseline'] = facts['audit'];
      state = 'waiting';
      await checkpoint();
      Map<String, dynamic>? configuration;
      while (configuration == null && !await shouldPause()) {
        configuration = await control();
        await Future<void>.delayed(const Duration(seconds: 1));
      }
      if (configuration == null || await shouldPause()) {
        state = 'paused';
        return;
      }
      final config = configuration;
      facts['runId'] = config['runId'];
      final start = config['startMs'] as int;
      final duration = config['durationSeconds'] as int;
      final readInterval = config['readSeconds'] as int;
      final receiptInterval = config['receiptSeconds'] as int;
      final saleInterval = config['saleSeconds'] as int;
      final saleOffset = config['saleOffsetSeconds'] as int;
      check(
        duration >= 60 &&
            duration <= 28800 &&
            readInterval >= 5 &&
            receiptInterval >= 20 &&
            saleInterval >= 20 &&
            saleOffset >= 10,
        'invalidSchedule',
      );
      if (role == 'host') {
        var focused = false;
        for (var attempt = 0; attempt < 30 && !focused; attempt++) {
          focused =
              await const MethodChannel(
                'kasir_app/window_probe',
              ).invokeMethod<bool>('hasFocus') ==
              true;
          if (!focused) {
            await Future<void>.delayed(const Duration(milliseconds: 200));
          }
        }
        check(focused, 'hostNotForeground');
        await app.management.unlock('8041'); // Public synthetic campaign only.
        final addresses = await LanHost.addresses();
        check(addresses.contains(config['address']), 'hostAddressChanged');
        await app.lanHost.start(config['address'] as String);
        app.management.lock();
      } else {
        check(warehouse.address == config['address'], 'clientAddressChanged');
        await warehouse.catalog('M55 Synthetic Rice');
      }
      state = 'ready';
      await checkpoint();
      while (DateTime.now().millisecondsSinceEpoch < start &&
          !await shouldPause()) {
        await Future<void>.delayed(const Duration(seconds: 1));
      }
      if (await shouldPause()) {
        state = 'paused';
        return;
      }
      check(
        DateTime.now().millisecondsSinceEpoch - start < 3000,
        'startMissed',
      );
      facts.addAll({'startMs': start, 'endMs': start + duration * 1000});
      state = 'running';
      await checkpoint();
      final watch = Stopwatch()..start();
      facts['actualStartMs'] = DateTime.now().millisecondsSinceEpoch;
      var nextRead = start,
          nextReceipt = start + 5000,
          nextSale = start + saleOffset * 1000;
      var nextAudit = start + 600000;
      EntityId? completedCart;
      final id = EntityId(
        (await database!.read(
              (sql) => sql.query('products', columns: ['id']),
            )).single['id']
            as String,
      );
      while (watch.elapsedMilliseconds < duration * 1000) {
        if (await shouldPause()) {
          state = 'paused';
          break;
        }
        final now = DateTime.now().millisecondsSinceEpoch;
        check(
          (now - start - watch.elapsedMilliseconds).abs() < 5000,
          'clockOrProcessGap',
        );
        if (role == 'client' && now >= nextRead) {
          final timer = Stopwatch()..start();
          try {
            final page = await warehouse.catalog('M55 Synthetic Rice');
            final item = (page['products'] as List).single as LanJson;
            check(item['name'] == 'M55 Synthetic Rice', 'wrongRemoteProduct');
            final readAt = DateTime.now().millisecondsSinceEpoch;
            if (lastReadMs != null) {
              final gap = readAt - lastReadMs!;
              if (gap > maxReadGapMs) maxReadGapMs = gap;
            }
            lastReadMs = readAt;
            reads++;
            latencies.add(timer.elapsedMicroseconds);
            facts['remoteStock'] = item['quantity'];
            if (now >= nextReceipt) {
              await warehouse.saveLines(
                [
                  {
                    'id': item['id'],
                    'name': item['name'],
                    'revision': item['revision'],
                    'stockRevision': item['stockRevision'],
                    'count': 1,
                    'costMicros': 1000000000,
                    'confirmedFree': false,
                  },
                ],
                currency: page['currency'] as String,
                zone: page['zone'] as String,
              );
              await warehouse.submit();
              check(
                warehouse.receipt != null &&
                    warehouse.operation == null &&
                    warehouse.lines.isEmpty,
                'receiptNotConfirmed',
              );
              receipts++;
              nextReceipt += receiptInterval * 1000;
              final after = await warehouse.catalog('M55 Synthetic Rice');
              check(
                after['products'][0]['quantity'] ==
                    (item['quantity'] as int) + 1,
                'receiptStockMismatch',
              );
              await event('receipt', {
                'sequence': receipts,
                'stock': after['products'][0]['quantity'],
                'micros': timer.elapsedMicroseconds,
              });
            }
          } on SocketException {
            errors++;
          } on TimeoutException {
            errors++;
          }
          // Never mint another operation while a durable ambiguous ID exists.
          if (warehouse.operation != null) {
            await event('ambiguousOperation', {});
            state = 'failed_pending';
            break;
          }
          nextRead = now + readInterval * 1000;
          await checkpoint();
        }
        if (role == 'host' && now >= nextSale) {
          var cart = completedCart == null
              ? await app.cart.open()
              : await app.cart.next(completedCart);
          if (cart.completedId != null) {
            // The previous synthetic campaign already acknowledged this sale.
            cart = await app.cart.next(cart.id);
          }
          check(cart.lines.isEmpty, 'existingCashierDraft');
          cart = await app.cart.add(cart.id, id);
          final timer = Stopwatch()..start();
          await app.checkout.submit(
            cart.id,
            cart.revision,
            const CheckoutInput(),
          );
          checkoutLatencies.add(timer.elapsedMicroseconds);
          completedCart = cart.id;
          sales++;
          await event('sale', {
            'sequence': sales,
            'micros': timer.elapsedMicroseconds,
          });
          nextSale += saleInterval * 1000;
          await checkpoint();
        }
        if (role == 'host' && now >= nextRead) {
          final native = await app.lanHost.platform.call<Map<Object?, Object?>>(
            'lanHostStatus',
          );
          check(
            native['active'] == true && native['wakeLockHeld'] == true,
            'hostLeaseLost',
          );
          facts['hostLease'] = 'active';
          nextRead = now + readInterval * 1000;
          await checkpoint();
        }
        if (now >= nextAudit) {
          await audit();
          await checkpoint();
          nextAudit += 600000;
        }
        await Future<void>.delayed(const Duration(seconds: 1));
      }
      facts['observedMilliseconds'] = watch.elapsedMilliseconds;
      if (state == 'running') {
        state = errors == 0 ? 'completed' : 'completed_with_transport_errors';
      }
    } catch (error) {
      state = warehouse.operation == null ? 'failed' : 'failed_pending';
      facts['error'] = error is AppError
          ? error.message
          : error is StateError
          ? error.message
          : error.runtimeType.toString();
      await event('failure', {'code': facts['error']});
    } finally {
      if (database != null) {
        try {
          await audit();
        } catch (_) {
          state = 'failed_audit';
        }
        if (role == 'host') {
          // Let the client's last read settle; this adds no business actions.
          if (state.startsWith('completed')) {
            await Future<void>.delayed(const Duration(seconds: 2));
          }
          try {
            await app.lanHost.close();
            final native = await app.lanHost.platform
                .call<Map<Object?, Object?>>('lanHostStatus');
            check(
              native['active'] == false && native['wakeLockHeld'] == false,
              'hostLeaseNotReleased',
            );
            facts['hostLease'] = 'released';
          } catch (_) {
            state = 'failed_cleanup';
          }
          app.management.lock();
        }
        await database!.close();
      }
      facts['readLatency'] = distribution(latencies);
      facts['checkoutLatency'] = distribution(checkoutLatencies);
      await checkpoint();
    }
  }
}

class _Dashboard extends StatelessWidget {
  const _Dashboard(this.runner);
  final _Soak runner;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('M5.5 synthetic LAN soak')),
    body: AnimatedBuilder(
      animation: runner,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Role: ${runner.role} Â· ${runner.state}'),
          const Text(
            'Isolated test package. Uses production services. Powered-device endurance run.',
          ),
          Text(
            'Reads ${runner.reads} Â· Receipts ${runner.receipts} Â· Sales ${runner.sales}',
          ),
          Text('Transport errors ${runner.errors}'),
          FilledButton(
            onPressed: () {
              runner.pause = true;
            },
            child: const Text('Pause safely'),
          ),
        ],
      ),
    ),
  );
}
