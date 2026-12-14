import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/presentation/cart_provider.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/settings/application/operational_feedback.dart';
import 'package:kasir_app/l10n/app_localizations_id.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test(
    'M571 persists independent device switches and suppresses addition sound',
    () async {
      int? saved;
      final observed = <(OperationFeedback, bool, bool)>[];
      OperationalFeedback open() => OperationalFeedback(
        read: () async => saved,
        write: (flags) async => saved = flags,
        play: (event, sound, vibration) async =>
            observed.add((event, sound, vibration)),
      );
      final initial = open();
      await initial.load();
      expect(initial.sound && initial.vibration, isTrue);
      initial.emit(OperationFeedback.added);
      await Future<void>.delayed(Duration.zero);
      expect(observed, [(OperationFeedback.added, false, true)]);
      initial.emit(OperationFeedback.backupSimple);
      await Future<void>.delayed(Duration.zero);
      expect(observed.last, (OperationFeedback.backupSimple, false, true));
      await initial.save(vibration: false);
      final restarted = open();
      await restarted.load();
      expect(restarted.sound, isTrue);
      expect(restarted.vibration, isFalse);
      restarted.emit(OperationFeedback.rejected);
      restarted.emit(OperationFeedback.backupSimple);
      restarted.checkout('receipt');
      restarted.checkout('receipt');
      await Future<void>.delayed(Duration.zero);
      expect(observed.skip(2), [
        (OperationFeedback.rejected, true, false),
        (OperationFeedback.checkout, true, false),
      ]);
      await restarted.save(sound: false, vibration: true);
      restarted.emit(OperationFeedback.rejected);
      await Future<void>.delayed(Duration.zero);
      expect(observed.last, (OperationFeedback.rejected, false, true));
      expect(saved, 2);
    },
  );

  test(
    'M571 serializes repeated additions and isolates failed platform feedback',
    () async {
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: inMemoryDatabasePath,
      );
      final app = AppServices(db);
      final events = <OperationFeedback>[];
      final feedback = OperationalFeedback(
        read: () async => throw UnsupportedError('Disabled platform storage'),
        play: (event, _, _) async {
          events.add(event);
          throw UnsupportedError('Disabled platform output');
        },
      );
      final cart = CartProvider(app.cart, feedback: feedback);
      try {
        await app.management.configure('Synthetic feedback', '0001', '0001');
        await app.management.unlock('0001');
        final sku = await app.inventory.create(
          ProductInput(name: 'Synthetic item', sellingPrice: Rupiah(7000)),
          initialQuantity: 2,
          unitCost: CostAmount.fromRupiah(Rupiah(1000)),
        );
        await cart.open();
        expect(
          await Future.wait([cart.add(sku), cart.add(sku), cart.add(sku)]),
          [true, true, false],
        );
        await Future<void>.delayed(Duration.zero);
        expect(events, [
          OperationFeedback.added,
          OperationFeedback.added,
          OperationFeedback.rejected,
        ]);
        expect(cart.snapshot!.lines.single.quantity, 2);
        await cart.remove(productId: sku);
        final token = cart.undoToken!;
        expect(cart.canUndo(token), isTrue);
        await cart.add(sku);
        expect(cart.canUndo(token), isFalse);
        expect(await cart.undo(token: token), isFalse);
      } finally {
        cart.dispose();
        await db.close();
      }
    },
  );

  test('M571 labels distinguish cashier credit from owner accounting', () {
    final id = AppLocalizationsId();
    expect(id.debts, 'Kasbon');
    expect(id.m3RemainingDebt, 'Sisa kasbon');
    expect(id.m571PayCredit, 'Bayar kasbon');
    expect(id.m4CurrentReceivables, 'Piutang pelanggan saat ini');
    expect(id.m53OpSectionSupplierInvoices, 'Hutang supplier saat ini');
    expect(id.m4Reversal, 'Koreksi transaksi');
  });
}
