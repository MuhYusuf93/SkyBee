import '../../pricing/domain/pricing_sale_facts.dart';
import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../../cashier/domain/cashier_models.dart';
import '../domain/receipt_content.dart';

/// A receipt is an immutable public snapshot taken in the sale commit. This
/// operation only writes local SQL; layout, Bluetooth and images run afterwards.
final class ReceiptSnapshots {
  static Future<Map<String, dynamic>> record(
    DatabaseExecutor db,
    SaleReceipt receipt, {
    bool legacy = false,
  }) async {
    final existing = await _existing(db, receipt);
    if (existing != null) return existing;
    final snapshot = await _project(db, receipt, legacy: legacy);
    await db.insert('print_receipts', {
      'sale_transaction_id': receipt.id.value,
      'snapshot_json': jsonEncode(snapshot),
    });
    return snapshot;
  }

  /// Reads an existing snapshot or projects a legacy receipt without changing
  /// the sale, creating a print job, or materializing a new snapshot.
  static Future<Map<String, dynamic>> read(
    DatabaseExecutor db,
    SaleReceipt receipt, {
    required bool legacy,
  }) async =>
      await _existing(db, receipt) ??
      await _project(db, receipt, legacy: legacy);

  static Future<Map<String, dynamic>?> _existing(
    DatabaseExecutor db,
    SaleReceipt receipt,
  ) async {
    final prior = await db.query(
      'print_receipts',
      where: 'sale_transaction_id=?',
      whereArgs: [receipt.id.value],
    );
    if (prior.isEmpty) return null;
    return jsonDecode(prior.single['snapshot_json'] as String)
        as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> _project(
    DatabaseExecutor db,
    SaleReceipt receipt, {
    required bool legacy,
  }) async {
    final settings = (await db.query('store_settings')).single;
    final options = await db.query(
      'm5_store',
      columns: ['logo_asset'],
      where: 'id=1',
    );
    int? originalPaid = receipt.paid.amountMinor;
    if (legacy) {
      final payments = await db.rawQuery(
        '''SELECT p.amount_rupiah FROM checkout_payment_links l
        JOIN payments p ON p.id=l.payment_id WHERE l.sale_transaction_id=?''',
        [receipt.id.value],
      );
      final drafts = await db.query(
        'cart_drafts',
        columns: ['payment_mode', 'paid_minor'],
        where: "completed_sale_transaction_id=? AND state='completed'",
        whereArgs: [receipt.id.value],
      );
      originalPaid = payments.isNotEmpty
          ? payments.single['amount_rupiah'] as int
          : drafts.isEmpty
          ? null
          : switch (drafts.single['payment_mode']) {
              'paid' => receipt.total.amountMinor,
              'debt' => 0,
              _ => drafts.single['paid_minor'] as int?,
            };
    }
    final snapshot = <String, dynamic>{
      'format': 1,
      'saleId': receipt.id.value,
      'number': receipt.number,
      if (receipt.code case final code?) ...{
        'receiptCode': code.token,
        'receiptCodeQr': code.qr,
      },
      'createdAt': receipt.createdAt,
      'currency': receipt.total.currencyCode,
      'scale': receipt.total.scale,
      'total': receipt.total.amountMinor,
      if (receipt.loyaltyRedeemed > 0) ...{
        'loyaltyRedeemed': receipt.loyaltyRedeemed,
        'loyaltyDiscount': receipt.loyaltyDiscount,
      },
      if (receipt.loyaltyEarned > 0) ...{
        'loyaltyEarned': receipt.loyaltyEarned,
        'loyaltyPending': receipt.loyaltyPending,
      },
      if (receipt.taxes.isNotEmpty) 'taxes': receipt.taxes,
      if (receipt.adminAmount > 0) ...{
        'adminLabel': receipt.adminLabel,
        'adminAmount': receipt.adminAmount,
      },
      if (receipt.paymentNames.isNotEmpty)
        'paymentNames': [
          for (final part in receipt.paymentNames)
            [part.id, part.name, part.amount],
        ],
      if (receipt.roundingMinor > 0) ...{
        'subtotalBeforeRounding':
            receipt.total.amountMinor + receipt.roundingMinor,
        'roundingDiscount': receipt.roundingMinor,
      },
      if (receipt.nonCash case final external?) ...{
        'manualPaymentMethod': external.method.name,
        'manualPaymentMinor': external.amount.amountMinor,
        'cashAppliedMinor': receipt.cashTender?.applied.amountMinor ?? 0,
      },
      'paid': originalPaid,
      if (receipt.cashTender != null) ...{
        'tender': receipt.cashTender!.received.amountMinor,
        'change': receipt.cashTender!.change.amountMinor,
      },
      'debt': originalPaid == null
          ? null
          : receipt.total.amountMinor - originalPaid,
      'customer': receipt.customerName,
      'phone': receipt.customerPhone,
      'name': settings['name'],
      // A pre-snapshot sale uses the existing first-print fallback. Only new
      // sales with the content-policy column apply its current choices.
      if (legacy ||
          !settings.containsKey(ReceiptContentPreferences.column)) ...{
        'address': settings['address'],
        'contact': settings['contact_number'],
        'footer': settings['receipt_footer'],
      } else
        ...ReceiptContentPreferences.fromSettings(settings).compose(settings),
      'timeZone': settings['time_zone'],
      'language': settings['ui_language'] ?? 'id',
      'legacyHeader': legacy,
      'logoHash': options.isEmpty ? null : options.single['logo_asset'],
      'items': receipt.items
          .map(
            (e) => <String, Object?>{
              'name': e['product_name_snapshot'],
              'quantity': e['quantity'],
              if (e['base_unit_snapshot'] case final String base
                  when base != 'pcs')
                'baseUnit': base,
              'price': e['unit_price_rupiah'],
              'total': e['total_rupiah'],
              'wholesale': e['pricing_mode'] == 'wholesale',
              'promo': e['promo_snapshot_json'],
              if (e['adaptive_price_json'] case final String facts)
                'pricingLabels': adaptiveReceiptLabels(facts).toList(),
              if (adaptiveReceiptUnits(e['adaptive_price_json'] as String?)
                  case final units when units.isNotEmpty)
                'units': units,
              'gross': e['gross_minor'],
              'discount': e['discount_minor'],
              if (e['warranty_until'] != null)
                'warrantyUntil': e['warranty_until'],
            },
          )
          .toList(),
    };
    return snapshot;
  }
}
