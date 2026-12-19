import 'package:sqflite/sqflite.dart';

/// Compatibility with the V69–71 loyalty fixtures. Added tax is never part
/// of the original item proceeds, only the embedded portion is removed.
class TaxRevenue {
  const TaxRevenue(this.enabled);
  final bool enabled;
  static Future<TaxRevenue> onDatabase(DatabaseExecutor db) async => TaxRevenue(
    (Sqflite.firstIntValue(await db.rawQuery('PRAGMA user_version')) ?? 0) >=
        72,
  );
  String get sold => enabled
      ? 'i.total_rupiah-COALESCE((SELECT included FROM sale_taxes WHERE item_id=i.id),0)'
      : 'i.total_rupiah';
  String get returned => enabled
      ? 'i.net_minor-COALESCE((SELECT t.included FROM return_taxes t JOIN sale_taxes a USING(sale_transaction_id,component) WHERE t.sale_return_id=i.sale_return_id AND a.item_id=i.sale_transaction_item_id),0)'
      : 'i.net_minor';
}
