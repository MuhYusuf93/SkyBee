import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/loyalty/application/loyalty_admin.dart';
import 'package:kasir_app/features/loyalty/domain/loyalty_models.dart';
import 'package:kasir_app/features/members/domain/member_models.dart';
import 'package:kasir_app/web/workspace_backup.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

const _selection = 'm512-loyalty-web-fixture';
const _phrase = 'synthetic loyalty restore phrase';
const _shop = 'SYNTHETIC LOYALTY WEB';

/// Runs against an isolated IndexedDB workspace, reloading after the restore.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_M512_WEB_FIXTURE')) {
    throw StateError('Isolated Web fixture required');
  }
  final factory = createDatabaseFactoryFfiWeb(
    options: SqfliteFfiWebOptions(indexedDbName: _selection),
  );
  final db = DatabaseCoordinator(
    factory: factory,
    databasePath: WorkspaceBackup.activeDatabase(_selection),
  );
  final app = AppServices(db);
  runApp(const MaterialApp(home: Scaffold(body: Text('M5.12 Web fixture'))));
  try {
    await WorkspaceBackup.verifyActiveDatabase(factory, _selection);
    if (WorkspaceBackup.hasSelection(_selection)) {
      await app.management.unlock('0001');
      final facts = await db.read((sql) async {
        await DatabaseValidation.integrity(sql);
        final posted = (await sql.query('loyalty_sales')).single;
        return (
          member: EntityId(posted['member_id'] as String),
          sale: EntityId(posted['sale_transaction_id'] as String),
        );
      });
      final restored = await app.checkout.receipt(facts.sale);
      final profile = await app.loyalty.profile(facts.member);
      _check(
        restored.loyaltyDiscount == 10000 &&
            restored.total.amountMinor == 140000,
        'restored checkout',
      );
      _check(profile.member!.balance == 264, 'restored points');
      _check(profile.member!.tier!.tier!.id == 'level', 'restored transition');
      _publish({
        'restored': true,
        'net': restored.total.amountMinor,
        'balance': profile.member!.balance,
        'discount': restored.loyaltyDiscount,
        'schema': db.schemaVersion,
      });
      return;
    }
    await app.management.configure(_shop, '0001', '0001');
    await app.management.unlock('0001');
    final item = await app.inventory.create(
      ProductInput(name: 'Synthetic browser sale', sellingPrice: Rupiah(10000)),
      initialQuantity: 20,
      unitCost: CostAmount.fromRupiah(Rupiah(1000)),
    );
    final member = (await app.members.create(
      const MemberInput(name: 'Synthetic customer', phone: '081230000041'),
      requestId: const IdGenerator().next(),
    )).id;
    await app.loyalty.save(
      0,
      const PointRules(enabled: true),
      const TierRules(
        enabled: true,
        levels: [LoyaltyTier('level', 'Regular', spent: 140000)],
      ),
    );
    await app.management.reauthenticate('0001', LoyaltyAdmin.adjustmentPurpose);
    await app.loyalty.adjust(
      member,
      'fixture:350',
      0,
      350,
      'Synthetic opening points',
    );
    var draft = await app.cart.open();
    draft = await app.cart.add(draft.id, item, units: 15);
    draft = await app.cart.selectMember(draft.id, CustomerChoice(id: member));
    draft = await app.cart.redeem(draft.id, draft.revision, 100);
    final sale = await app.checkout.submit(
      draft.id,
      draft.revision,
      CheckoutInput(memberIntent: true, customer: CustomerChoice(id: member)),
    );
    _check(
      sale.loyaltyEarned == 14 && sale.total.amountMinor == 140000,
      'checkout',
    );
    _check((await app.inventory.detail(item)).quantity == 5, 'committed stock');
    final backup = WorkspaceBackup(
      factory,
      app.management,
      selectionKey: _selection,
    );
    final archive = await backup.create(_phrase);
    await app.management.reauthenticate('0001', 'restore');
    await backup.restore(
      archive.bytes,
      _phrase,
      confirm: (store) async => store == _shop,
    );
  } catch (error, stack) {
    _publish({'restored': false, 'failure': error.toString()});
    debugPrint('M512_WEB_FAILED $error\n$stack');
    rethrow;
  } finally {
    await db.close();
  }
}

void _publish(Map<String, Object?> facts) {
  final encoded = jsonEncode(facts);
  web.document.documentElement?.setAttribute('data-m512-result', encoded);
  debugPrint('M512_WEB_RESULT $encoded');
}

void _check(bool accepted, String reason) {
  if (!accepted) throw StateError(reason);
}
