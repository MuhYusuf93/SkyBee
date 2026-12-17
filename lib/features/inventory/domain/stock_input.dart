import 'dart:convert';

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import 'product_unit.dart';

int parseWholeQuantity(String text, {bool positive = false}) {
  if (!RegExp(r'^[0-9]+$').hasMatch(text)) {
    throw const AppError('m31WholeQuantity');
  }
  final value = checkedNonNegative(BigInt.parse(text));
  if (positive) Quantity.positive(value);
  return value;
}

enum StockInputUnit { base, pack }

/// One product always has one base balance. Pack size belongs to this input,
/// never to a live product reference; changing the master cannot rewrite it.
final class StockInput {
  StockInput(
    this.count, {
    this.unit = StockInputUnit.base,
    this.packSize,
    this.packLabel,
    this.productUnitId,
    this.productUnitRevision,
  }) {
    Quantity(count);
    if (unit == StockInputUnit.pack) {
      if (packSize == null || packLabel == null || packLabel!.trim().isEmpty) {
        throw const AppError('m31PackRequired');
      }
      Quantity.positive(packSize!);
    } else if (packSize != null || packLabel != null) {
      throw const AppError('m31PackRequired');
    }
    if ((productUnitId == null) != (productUnitRevision == null) ||
        (productUnitId != null &&
            (unit != StockInputUnit.pack || productUnitRevision! < 0))) {
      throw const AppError('m511UnitInvalid');
    }
    quantityBase;
  }
  final int count;
  final StockInputUnit unit;
  final int? packSize;
  final String? packLabel;
  final EntityId? productUnitId;
  final int? productUnitRevision;

  factory StockInput.configured(int count, ProductUnit unit) => StockInput(
    count,
    unit: StockInputUnit.pack,
    packSize: unit.factor,
    packLabel: unit.label,
    productUnitId: unit.id,
    productUnitRevision: unit.revision,
  );

  StockInput withCount(int value) => StockInput(
    value,
    unit: unit,
    packSize: packSize,
    packLabel: packLabel,
    productUnitId: productUnitId,
    productUnitRevision: productUnitRevision,
  );
  int get quantityBase => checkedNonNegative(
    BigInt.from(count) *
        BigInt.from(unit == StockInputUnit.pack ? packSize! : 1),
  );

  /// Projects a counted mix once, before the stocktake posts its adjustment.
  static int totalBase(Iterable<StockInput> inputs) => checkedNonNegative(
    inputs.fold(
      BigInt.zero,
      (sum, line) => sum + BigInt.from(line.quantityBase),
    ),
  );

  static String encodeComponents(Iterable<StockInput> inputs) => jsonEncode([
    for (final line in inputs)
      [
        line.count,
        line.packSize,
        line.packLabel,
        line.productUnitId?.value,
        line.productUnitRevision,
      ],
  ]);

  static List<StockInput> decodeComponents(Object? encoded) {
    if (encoded == null) return const [];
    final entries = (jsonDecode(encoded as String) as List).cast<List>();
    if (entries.isEmpty || entries.length > 32) {
      throw const AppError('m511UnitInvalid');
    }
    return List.unmodifiable(
      entries.map(
        (row) => StockInput(
          row[0] as int,
          unit: row[1] == null ? StockInputUnit.base : StockInputUnit.pack,
          packSize: row[1] as int?,
          packLabel: row[2] as String?,
          productUnitId: row[3] == null ? null : EntityId(row[3] as String),
          productUnitRevision: row[4] as int?,
        ),
      ),
    );
  }
}

/// Total cost is multiplied in the user's input unit BEFORE any division.
/// The rounded per-base micro-cost is informational; valuation uses exact total.
final class StockPurchase {
  StockPurchase(this.input, this.costPerInput) {
    totalMicros;
  }
  final StockInput input;
  final CostAmount costPerInput;
  int get totalMicros => checkedNonNegative(
    BigInt.from(input.count) * BigInt.from(costPerInput.micros),
  );
  CostAmount get unitCost => CostAmount(
    input.quantityBase == 0
        ? 0
        : checkedNonNegative(
            (BigInt.from(totalMicros) + BigInt.from(input.quantityBase ~/ 2)) ~/
                BigInt.from(input.quantityBase),
          ),
    currencyCode: costPerInput.currencyCode,
    currencyScale: costPerInput.currencyScale,
  );
}

/// One independently priced acquisition line within atomic opening stock or
/// quick receiving. The conversion snapshot stays with the recorded cost.
final class StockAcquisitionPart {
  const StockAcquisitionPart(
    this.input,
    this.cost, {
    this.confirmedFree = false,
    this.expiry,
    this.requireConfigured = false,
  });
  final StockInput input;
  final CostAmount? cost;
  final bool confirmedFree;
  final bool requireConfigured;
  final CalendarDate? expiry;

  StockPurchase? get purchase =>
      cost == null ? null : StockPurchase(input, cost!);
}
