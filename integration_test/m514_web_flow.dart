import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/features/backup/application/backup_validation.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/tax/application/tax_store.dart';
import 'package:kasir_app/features/tax/application/tax_report.dart';
import 'package:kasir_app/web/workspace_backup.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

const selection = 'm514-tax-web-fixture';
const phrase = 'synthetic tax restore fixture';
const shop = 'SYNTHETIC TAX WEB';
Money amount(int n) => Money(n, 'IDR', 0);

void publish(Map<String, Object?> facts) {
  final json = jsonEncode(facts);
  web.document.documentElement?.setAttribute('data-m514-result', json);
  debugPrint('M514_WEB_RESULT $json');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_M514_WEB_FIXTURE')) {
    throw StateError('Isolated Web fixture required');
  }
  final factory = createDatabaseFactoryFfiWeb(
    options: SqfliteFfiWebOptions(indexedDbName: selection),
  );
  final db = DatabaseCoordinator(
    factory: factory,
    databasePath: WorkspaceBackup.activeDatabase(selection),
  );
  final app = AppServices(db);
  runApp(const MaterialApp(home: Scaffold(body: Text('M5.14 Web fixture'))));
  try {
    await WorkspaceBackup.verifyActiveDatabase(factory, selection);
    if (WorkspaceBackup.hasSelection(selection)) {
      await app.management.unlock('0001');
      final filter = await app.reports.currentMonth();
      final facts = await db.read((sql) async {
        await DatabaseValidation.integrity(sql);
        await BackupValidation.validateWeb(sql);
        final sale = (await sql.query('sale_transactions')).single;
        final summary = (await TaxReport.summary(sql, filter)).single;
        final returned = (await sql.query('sale_returns')).single;
        return (sale: sale, summary: summary, returned: returned);
      });
      final receipt = await app.checkout.receipt(
        EntityId(facts.sale['id'] as String),
      );
      final returned = await app.saleReturns.detail(
        EntityId(facts.returned['id'] as String),
      );
      final snapshot =
          jsonDecode(receipt.taxes.single['snapshot'] as String) as Map;
      if (snapshot['origin'] != 'store' ||
          !(snapshot['modeOrigin'] as String).startsWith('category:') ||
          returned.saleReference != receipt.number ||
          returned.receipt.taxes.single['added'] != 11000 ||
          receipt.total.amountMinor != 333000 ||
          facts.summary['recorded'] != 22000 ||
          receipt.taxes.single['added'] != 33000 ||
          (await TaxSettings(app.paymentSettings).load()).enabled) {
        throw StateError('Tax workspace restore mismatch');
      }
      publish({
        'restored': true,
        'schema': db.schemaVersion,
        'payable': 333000,
        'added': 33000,
        'netRecorded': 22000,
        'historicalReturn': 11000,
        'independentOrigins': true,
      });
      return;
    }
    await app.management.configure(shop, '0001', '0001');
    await app.management.unlock('0001');
    final category = await app.inventory.saveMaster(
      MasterKind.category,
      'Web exclusive category',
    );
    final item = await app.inventory.create(
      ProductInput(
        name: 'Synthetic taxable item',
        sellingPrice: amount(100000),
        categoryId: category,
      ),
      initialQuantity: 10,
      unitCost: CostAmount.fromMoney(amount(45000)),
    );
    final tax = TaxSettings(app.paymentSettings);
    final config = await tax.load();
    config
      ..enabled = true
      ..pkp = PkpStatus.pkp
      ..inclusive = true
      ..fallback = 'ppn'
      ..admin = 'outside';
    config.rules.add(
      const TaxRule(
        'ppn',
        'PPN',
        TaxKind.ppn,
        1200,
        from: 1738368000000,
        numerator: 11,
        denominator: 12,
      ),
    );
    final assignments = {
      'category:${category.value}': (rule: null, inclusive: false),
    };
    await tax.confirm(
      config,
      assignments,
      (await tax.preview(config, assignments)).proof,
    );
    final open = await app.cart.open();
    final cart = await app.cart.add(open.id, item, units: 3);
    final sale = await app.checkout.submit(
      cart.id,
      cart.revision,
      CheckoutInput(taxReview: cart.tax?.review),
    );
    final sold = (await app.saleReturns.lookup(sale.number)).items.single;
    final quote = await app.saleReturns.preview(sale.id, [
      SaleReturnSelection(sold.id, 1, SaleReturnCondition.good),
    ]);
    await app.saleReturns.post(
      quote,
      operationKey: 'm514-web-return',
      reason: 'Fixture',
    );
    final off = await tax.load()
      ..enabled = false;
    await tax.confirm(off, {}, (await tax.preview(off, {})).proof);
    final backup = WorkspaceBackup(
      factory,
      app.management,
      selectionKey: selection,
    );
    final archive = await backup.create(phrase);
    await app.management.reauthenticate('0001', 'restore');
    await backup.restore(
      archive.bytes,
      phrase,
      confirm: (store) async => store == shop,
    );
  } on Object catch (error) {
    publish({'restored': false, 'failure': error.toString()});
    rethrow;
  } finally {
    await db.close();
  }
}
