import 'package:timezone/timezone.dart' as tz;

import '../../../l10n/app_localizations_en.dart';
import '../../../l10n/app_localizations_id.dart';
import '../../../l10n/localization.dart';
import '../domain/operational_report.dart';
import '../presentation/operational_report_labels.dart';
import 'report_file_writer.dart';

const profitCoverageLabels = {
  'known_sales_minor': 'm573KnownSales',
  'unknown_sales_minor': 'm573UnknownSales',
  'known_cost_micros': 'm573KnownCogs',
  'partial_profit_micros': 'm573PartialProfit',
  'coverage_percent': 'm573CoveragePercent',
  'known_activity_minor': 'm573KnownActivity',
  'sales_activity_minor': 'm573SalesActivity',
};

/// Business labels and typed values for the spreadsheet. CSV keeps its
/// existing machine-readable interchange contract in the export services.
final class ReportWorkbook {
  ReportWorkbook(this.writer, String language)
    : id = language == 'id',
      messages = language == 'id' ? AppLocalizationsId() : AppLocalizationsEn();
  final ReportFileWriter writer;
  final bool id;
  final AppLocalizations messages;
  String label(String indonesian, String english) => id ? indonesian : english;
  String t(String key) => localizedMessage(messages, key);
  String get summary => label('Ringkasan', 'Summary');

  ReportColumn c(String key, String indonesian, String english, [int? width]) =>
      (key: key, label: label(indonesian, english), width: width);

  Future<void> startSummary() {
    writer.firstSheet = summary;
    return writer.start(
      summary,
      filter: false,
      table: [
        c('metric', 'Keterangan', 'Description', 44),
        c('value', 'Nilai', 'Value', 44),
        c('currency', 'Mata uang', 'Currency'),
      ],
    );
  }

  void fact(String name, Object? value, {String? currency}) {
    writer.add({
      'metric': name,
      'value': value ?? label('Data belum lengkap', 'Incomplete data'),
      'currency': currency,
    });
  }

  /// Excel has 15 significant digits. Preserve exceptional larger exact
  /// values as text, so they cannot silently turn into a different amount.
  static Object? number(Object? raw, {int decimals = 0, String? currency}) {
    final integer = BigInt.tryParse(raw?.toString() ?? '');
    if (integer == null) return null;
    final absolute = integer.abs().toString().padLeft(decimals + 1, '0');
    final split = absolute.length - decimals;
    final value =
        "${integer.isNegative ? '-' : ''}"
        "${absolute.substring(0, split)}"
        "${decimals == 0 ? '' : '.${absolute.substring(split)}'}";
    final significant = absolute
        .replaceFirst(RegExp(r'^0+'), '')
        .replaceFirst(RegExp(r'0+$'), '');
    final style = switch (currency) {
      'IDR' => 5,
      'USD' => 6,
      'MYR' => 7,
      'EUR' => 8,
      _ => 1,
    };
    return significant.length > 15 ? value : (value: value, style: style);
  }

  static Object? date(String? iso, String zone) {
    if (iso == null) return null;
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    final dateOnly = iso.length == 10;
    final local = dateOnly
        ? DateTime.parse('${iso}T00:00:00Z')
        : _local(parsed, zone);
    final epoch = DateTime.utc(1899, 12, 30);
    final days =
        local.difference(epoch).inMilliseconds / Duration.millisecondsPerDay;
    if (days < 61) return iso;
    return (value: days.toString(), style: dateOnly ? 3 : 2);
  }

  static DateTime _local(DateTime time, String zone) {
    final local = tz.TZDateTime.from(time, tz.getLocation(zone));
    return DateTime.utc(
      local.year,
      local.month,
      local.day,
      local.hour,
      local.minute,
      local.second,
      local.millisecond,
    );
  }

  static String stamp(DateTime now, String zone) => _local(
    now,
    zone,
  ).toIso8601String().substring(11, 23).replaceAll(RegExp(r'[^0-9]'), '');

  static String token(String? name) => (name ?? '')
      .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '')
      .split('')
      .take(22)
      .join()
      .replaceAll(RegExp(r'-+$'), '');

  String sectionLabel(OperationalScope scope) =>
      t(operationalReportKey('m53OpSection', scope.section.name));

  String groupingLabel(OperationalScope scope) =>
      scope.section == OperationalSection.supplierInvoices &&
          scope.grouping == PotentialGrouping.product
      ? t('m53OpInvoiceLevel')
      : t(operationalReportKey('m53OpGroup', scope.grouping.name));

  List<ReportColumn> periodColumns(String sheet) {
    final currency = c('currency', 'Mata uang', 'Currency');
    final created = c(
      'created_utc',
      'Tanggal transaksi',
      'Transaction date',
      23,
    );
    final amount = c('amount_minor', 'Nominal', 'Amount');
    final cost = c(
      'cost_micros',
      'Harga pokok barang terjual (HPP)',
      'Cost of goods sold (COGS)',
    );
    final status = c('cost_status', 'Status pencatatan biaya', 'Cost coverage');
    final sku = c('sku', 'Kode barang', 'Product code');
    final barcode = c('barcode', 'Barcode', 'Barcode', 20);
    final name = c('name', 'Nama barang', 'Product name', 32);
    final event = c('event_id', 'Referensi catatan', 'Record reference', 38);
    final sale = c('sale_id', 'Referensi penjualan', 'Sale reference', 38);
    final product = c(
      'product_id',
      'Referensi barang',
      'Product reference',
      38,
    );
    final customer = c('customer', 'Pelanggan', 'Customer', 30);
    final reversed = c('reversed', 'Dibatalkan', 'Reversed');
    final tracking = c('stock_tracking', 'Pelacakan stok', 'Stock tracking');
    final basis = c('cost_basis', 'Dasar biaya', 'Cost basis');
    final coverage = [
      for (final entry in profitCoverageLabels.entries)
        (key: entry.key, label: t(entry.value), width: null),
    ];
    return switch (sheet) {
      'Gross profit' => [
        c('bucket_first_local', 'Mulai', 'From'),
        c('bucket_last_local', 'Sampai', 'Through'),
        c('kind', 'Interval', 'Interval'),
        c('amount_minor', 'Penjualan bersih', 'Net sales'),
        cost,
        c('gross_profit_micros', 'Laba kotor', 'Gross profit'),
        c('write_down_micros', 'Penurunan nilai retur', 'Return write-down'),
        status,
        currency,
        ...coverage,
      ],
      'Profit by product' || 'Profit by category' || 'Profit by supplier' => [
        c('name', 'Nama', 'Name', 32),
        c('amount_minor', 'Penjualan bersih', 'Net sales'),
        cost,
        c('gross_profit_micros', 'Laba kotor', 'Gross profit'),
        status,
        currency,
        ...coverage,
        c('group_id', 'Referensi kelompok', 'Group reference', 38),
      ],
      'Sales' => [
        created,
        c('kind', 'Jenis transaksi', 'Transaction type'),
        customer,
        c('amount_minor', 'Penjualan bersih', 'Net sales'),
        cost,
        c('write_down_micros', 'Penurunan nilai retur', 'Return write-down'),
        status,
        currency,
        reversed,
        c('reason', 'Keterangan', 'Notes'),
        sale,
        event,
      ],
      'Payments' => [
        created,
        c('origin', 'Jenis pembayaran', 'Payment type'),
        c('kind', 'Peristiwa', 'Event'),
        customer,
        amount,
        currency,
        reversed,
        c('reason', 'Keterangan', 'Notes'),
        sale,
        event,
      ],
      'Items' => [
        created,
        name,
        sku,
        barcode,
        c('quantity', 'Jumlah', 'Quantity'),
        c('price_minor', 'Harga satuan', 'Unit price'),
        amount,
        cost,
        status,
        c('gross_minor', 'Nominal sebelum diskon', 'Gross amount'),
        c('discount_minor', 'Diskon', 'Discount'),
        c('loyalty_discount_minor', 'Potongan poin', 'Points discount'),
        c('loyalty_points_redeemed', 'Poin ditukar', 'Points redeemed'),
        currency,
        c('pricing_mode', 'Mode harga', 'Price mode'),
        tracking,
        basis,
        c('promo_snapshot', 'Rincian promo', 'Promotion details', 38),
        reversed,
        customer,
        sale,
        event,
        product,
      ],
      'Loyalty events' => [
        created,
        c('member_id', 'Referensi member', 'Member reference', 38),
        c('kind', 'Gerakan poin', 'Points event'),
        c('loyalty_points', 'Perubahan poin', 'Points change'),
        c('reason', 'Alasan', 'Reason'),
        sale,
        event,
      ],
      'Loyalty balances' => [
        c('member_id', 'Referensi member', 'Member reference', 38),
        c('loyalty_balance', 'Saldo poin', 'Points balance'),
        c('pending_points', 'Poin setelah lunas', 'Points pending payment'),
        c('tier', 'Tingkatan', 'Tier'),
      ],
      'Loyalty tiers' => [
        c('tier', 'Tingkatan', 'Tier'),
        c('value', 'Jumlah member', 'Member count'),
      ],
      'Current inventory' => [
        name,
        sku,
        barcode,
        c('stock_pcs', 'Stok fisik', 'Physical stock'),
        c('base_unit', 'Satuan', 'Unit'),
        tracking,
        c('cost_micros', 'Nilai persediaan', 'Inventory value'),
        status,
        currency,
        basis,
        c('pcs_per_pack', 'Isi kemasan', 'Units per package'),
        c('pack_label', 'Kemasan', 'Package'),
        c('size_milli', 'Ukuran', 'Size'),
        c('size_unit', 'Satuan ukuran', 'Size unit'),
        c('shelf', 'Rak', 'Shelf'),
        c('note', 'Keterangan barang', 'Product notes'),
        c('archived', 'Diarsipkan', 'Archived'),
        product,
      ],
      _ => throw ArgumentError.value(sheet),
    };
  }

  String periodSheet(String sheet) => switch (sheet) {
    'Gross profit' => label('Tren laba kotor', 'Gross profit trend'),
    'Profit by product' => label('Laba per barang', 'Profit by product'),
    'Profit by category' => label('Laba per kategori', 'Profit by category'),
    'Profit by supplier' => label('Laba per supplier', 'Profit by supplier'),
    'Sales' => label('Penjualan', 'Sales'),
    'Payments' => label('Pembayaran', 'Payments'),
    'Items' => label('Rincian barang', 'Sale items'),
    'Current inventory' => label('Stok saat ekspor', 'Stock at export'),
    'Loyalty events' => label('Riwayat poin', 'Points history'),
    'Loyalty balances' => label('Saldo poin', 'Points balances'),
    'Loyalty tiers' => label('Tingkatan member', 'Member tiers'),
    _ => sheet,
  };

  String profitStatus(String name) => switch (name) {
    'complete' => label('Lengkap', 'Complete'),
    'partial' => t('m573PartialProfit'),
    'unknown' => t('m573UnknownProfit'),
    'no_activity' => t('m573NoActivity'),
    _ => throw ArgumentError.value(name),
  };

  String? periodValue(Object? raw) => switch (raw) {
    null => null,
    'checkout' => t('m4CheckoutPayments'),
    'repayment' => t('m4Repayments'),
    'sale_refund' || 'refund' => t('m54RefundSettled'),
    'sale' => t('m4SaleEvent'),
    'reversal' => t('m4Reversal'),
    'sale_return' => t('m54SaleReturnStock'),
    'unknown' => t('m4UnknownPayments'),
    'day' => t('m54ProfitDaily'),
    'week' => t('m54ProfitWeekly'),
    'month' => t('m54ProfitMonthly'),
    'incomplete' => t('m53CostIncomplete'),
    'complete' => label('Lengkap', 'Complete'),
    'tracked' => label('Dilacak', 'Tracked'),
    'untracked' => label('Tidak dilacak', 'Untracked'),
    'reference_purchase_per_unit' => label(
      'Harga beli referensi',
      'Reference purchase cost',
    ),
    'moving_weighted_average' => label(
      'Rata-rata tertimbang bergerak',
      'Moving weighted average',
    ),
    'retail' => label('Eceran', 'Retail'),
    'wholesale' => label('Grosir', 'Wholesale'),
    _ => raw.toString(),
  };

  Map<String, Object?> periodRow(
    Map<String, Object?> raw,
    String zone,
    int scale,
  ) => {
    for (final entry in raw.entries)
      entry.key: switch (entry.key) {
        'created_utc' ||
        'bucket_first_local' ||
        'bucket_last_local' => date(entry.value as String?, zone),
        'kind' ||
        'origin' ||
        'stock_tracking' ||
        'cost_basis' ||
        'pricing_mode' => periodValue(entry.value),
        'cost_status' => switch (entry.value) {
          final String value
              when const {
                'complete',
                'partial',
                'unknown',
                'no_activity',
              }.contains(value) =>
            profitStatus(value),
          _ => periodValue(entry.value),
        },
        'coverage_percent' => number(entry.value, decimals: 1),
        'size_milli' => number(entry.value, decimals: 3),
        'reversed' || 'archived' =>
          entry.value == null
              ? null
              : entry.value.toString() == '1'
              ? label('Ya', 'Yes')
              : label('Tidak', 'No'),
        'quantity' || 'stock_pcs' || 'pcs_per_pack' => number(entry.value),
        _ when entry.key.endsWith('_minor') => number(
          entry.value,
          decimals: scale,
          currency: raw['currency'] as String?,
        ),
        _ when entry.key.endsWith('_micros') => number(
          entry.value,
          decimals: scale + 6,
          currency: raw['currency'] as String?,
        ),
        _ => entry.value,
      },
  };

  List<ReportColumn> operationalColumns(OperationalScope scope) {
    final grouped = scope.grouping != PotentialGrouping.product;
    final (details, amounts) = switch (scope.section) {
      OperationalSection.potential => (
        grouped
            ? ['supplier_id', 'grouping']
            : [
                'sku',
                'barcode',
                'category',
                'supplier',
                'base_unit',
                'retail_price_minor',
                'stock_tracking',
                'archived',
                'product_id',
                'supplier_id',
              ],
        [
          'saleable_quantity',
          'excluded_quantity',
          'expired_quantity',
          'potential_minor',
          'known_cost_micros',
          'known_gross_micros',
          'known_cost_quantity',
          'unknown_cost_quantity',
          'unknown_cost_product_count',
          'known_excluded_cost_micros',
          'unknown_excluded_quantity',
          'product_count',
          'tracked_product_count',
          'untracked_product_count',
          'archived_product_count',
        ],
      ),
      OperationalSection.variance => (
        [
          'base_unit',
          'posted_at',
          'baseline_at',
          'final_quantity',
          'snapshot_zone',
          'reason',
          'actor_role',
          'product_id',
          'stocktake_id',
          'operation_id',
          'baseline_epoch',
        ],
        [
          'baseline_quantity',
          'physical_quantity',
          'delta_quantity',
          'shortage_quantity',
          'surplus_quantity',
          'known_delta_micros',
          'known_baseline_micros',
          'known_final_micros',
          'comparison_line_count',
          'uncounted_line_count',
          'unknown_value_line_count',
        ],
      ),
      OperationalSection.supplierInvoices => (
        grouped
            ? ['supplier_id', 'grouping']
            : [
                'supplier',
                'invoice_date',
                'due_date',
                'days_overdue',
                'status',
                'invoice_id',
                'supplier_id',
              ],
        [
          'purchase_minor',
          'effective_payment_minor',
          'applied_credit_minor',
          'remaining_minor',
          'due_today_minor',
          'overdue_minor',
          'future_minor',
          'no_due_minor',
          'overdue_1_7_minor',
          'overdue_8_30_minor',
          'overdue_over_30_minor',
          'invoice_count',
          'open_invoice_count',
          'paid_invoice_count',
        ],
      ),
      OperationalSection.supplierPayments ||
      OperationalSection.supplierRefunds => (
        [
          'event_date',
          'recorded_at',
          'source',
          'kind',
          'reason',
          'date_basis',
          'supplier_id',
          'invoice_id',
          'credit_id',
        ],
        scope.section == OperationalSection.supplierPayments
            ? [
                'net_payment_minor',
                'payment_minor',
                'payment_reversal_minor',
                'payment_bank_minor',
                'payment_drawer_minor',
                'payment_owner_funds_minor',
                'event_count',
              ]
            : [
                'net_refund_minor',
                'refund_minor',
                'refund_reversal_minor',
                'refund_bank_minor',
                'refund_drawer_minor',
                'refund_owner_funds_minor',
                'event_count',
              ],
      ),
      OperationalSection.supplierCredits => (
        ['approved_date', 'supplier_id', 'return_id'],
        [
          'approved_credit_minor',
          'allocated_credit_minor',
          'refunded_credit_minor',
          'available_credit_minor',
          'credit_count',
        ],
      ),
      OperationalSection.unreconciled => (
        ['recorded_at', 'receipt_id', 'supplier_id'],
        ['unreconciled_receipt_count'],
      ),
      OperationalSection.pendingReturns => (
        ['supplier_id', 'grouping'],
        [
          'pending_return_quantity',
          'known_pending_carrying_micros',
          'unknown_pending_value_line_count',
          'pending_return_line_count',
        ],
      ),
    };
    return [
      scope.section == OperationalSection.potential && !grouped
          ? c('name', 'Nama barang', 'Product name', 32)
          : c('name', 'Nama', 'Name', 32),
      for (final key in details)
        switch (key) {
          'sku' => c('sku', 'Kode barang', 'Product code'),
          'barcode' => c('barcode', 'Barcode', 'Barcode'),
          _ => (
            key: key,
            label: t(operationalReportKey('m53OpDetail', key)),
            width: null,
          ),
        },
      for (final key in amounts)
        (
          key: key,
          label: t(operationalReportKey('m53OpField', key)),
          width: null,
        ),
      c('currency', 'Mata uang', 'Currency'),
      c('id', 'Referensi catatan', 'Record reference', 38),
      c('group_id', 'Referensi kelompok', 'Group reference', 38),
    ];
  }

  Map<String, Object?> operationalRow(OperationalRow row, String zone) => {
    'id': row.id,
    'group_id': row.group,
    'currency': row.currency,
    for (final field in row.details.entries)
      field.key: switch (field.key) {
        'posted_at' || 'baseline_at' || 'recorded_at' =>
          field.value == null
              ? null
              : date(
                  DateTime.fromMillisecondsSinceEpoch(
                    int.parse(field.value.toString()),
                    isUtc: true,
                  ).toIso8601String(),
                  row.details['snapshot_zone'] as String? ?? zone,
                ),
        'invoice_date' ||
        'due_date' ||
        'approved_date' ||
        'event_date' => date(field.value as String?, zone),
        'base_unit' || 'sku' || 'barcode' => field.value?.toString(),
        'stock_tracking' => periodValue(field.value),
        'archived' =>
          field.value == '1' ? label('Ya', 'Yes') : label('Tidak', 'No'),
        'status' || 'source' || 'kind' || 'date_basis' =>
          field.value == null
              ? null
              : t(operationalReportKey('m53OpValue', field.value.toString())),
        'grouping' =>
          field.value == null
              ? null
              : field.value == 'pending_return'
              ? sectionLabel(
                  const OperationalScope(
                    section: OperationalSection.pendingReturns,
                  ),
                )
              : t(operationalReportKey('m53OpGroup', field.value.toString())),
        'retail_price_minor' => number(
          field.value,
          decimals: row.scale,
          currency: row.currency,
        ),
        'baseline_quantity' ||
        'final_quantity' ||
        'days_overdue' => number(field.value),
        _ => field.value,
      },
    for (final amount in row.amounts.entries)
      amount.key: operationalNumber(
        amount.key,
        amount.value,
        row.scale,
        currency: row.currency,
      ),
  };

  static Object? operationalNumber(
    String key,
    Object? value,
    int scale, {
    String? currency,
  }) => number(
    value,
    currency: key.endsWith('_minor') || key.endsWith('_micros')
        ? currency
        : null,
    decimals: key.endsWith('_micros')
        ? scale + 6
        : key.endsWith('_minor')
        ? scale
        : 0,
  );
}
