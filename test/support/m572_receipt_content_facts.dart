import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/address/domain/store_address.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/printer/domain/printer_profile.dart';

const receiptFixtureAddress = StoreAddress(
  detail:
      'Jalan Sintetis dengan alamat yang panjang untuk menguji struk sempit, '
      'Blok Dua, Bangunan Belakang, Lantai Empat, Pintu Sisi Timbur',
  postalCode: '10110',
  regions: [(id: '31', name: 'DKI Jakarta')],
);
const receiptFixtureContact = '081234567890';
const receiptFixtureFooter = 'Terima kasih dari toko pengujian.';
const receiptFixtureNarrow = PrinterProfile(
  dots: 192,
  headerAlign: 'left',
  footerAlign: 'right',
);

Future<void> configureReceiptFixture(AppServices app) async {
  await app.management.configure('Toko Sintetis D08', '0001', '0001');
  await app.management.unlock('0001');
  await app.settings.save(
    name: 'Toko Sintetis D08',
    zone: 'Asia/Jakarta',
    addressParts: receiptFixtureAddress,
    contact: receiptFixtureContact,
    footer: receiptFixtureFooter,
  );
  await app.printers.save(
    '00:11:22:33:44:55',
    'Synthetic ESC/POS',
    receiptFixtureNarrow,
  );
}

Future<EntityId> sellReceiptFixture(AppServices app, String item) async {
  final product = await app.inventory.create(
    ProductInput(name: item, sellingPrice: Money(12000, 'IDR', 0)),
    initialQuantity: 3,
    unitCost: CostAmount.fromMoney(Money(6000, 'IDR', 0)),
  );
  var draft = await app.cart.open();
  if (draft.completedId != null) draft = await app.cart.next(draft.id);
  draft = await app.cart.add(draft.id, product);
  return (await app.checkout.submit(
    draft.id,
    draft.revision,
    const CheckoutInput(),
  )).id;
}

Future<String> receiptFixtureSnapshot(AppServices app, EntityId sale) =>
    app.database.read(
      (db) async =>
          (await db.query(
                'print_receipts',
                columns: ['snapshot_json'],
                where: 'sale_transaction_id=?',
                whereArgs: [sale.value],
              )).single['snapshot_json']
              as String,
    );
