import '../../../core/domain/value_types.dart';
import '../../../core/pagination/page.dart';

enum ExpiryWorklist { expired, upcoming }

typedef ExpiryBatchCursor = ({String date, String id, String scope});
typedef ExpiryHistoryCursor = ({int at, String id});

/// Untracked dates are reference facts. They have no batch ID or quantity.
final class ExpiryLot {
  const ExpiryLot({
    required this.id,
    required this.productId,
    required this.name,
    required this.code,
    required this.unit,
    required this.expiry,
    required this.daysRemaining,
    required this.physical,
    required this.available,
    required this.receivedAt,
    this.supplierId,
    this.estimateMicros,
    this.showEstimate = false,
  });

  final EntityId? id;
  final EntityId productId;
  final String name, code, unit;
  final CalendarDate expiry;
  final int daysRemaining, available;
  final int? physical, receivedAt, estimateMicros;
  final EntityId? supplierId;
  final bool showEstimate;
  bool get selectable => id != null && available > 0;
}

typedef ExpiryTotals = ({
  int batches,
  int products,
  BigInt? knownMicros,
  int unknownProducts,
});

typedef ExpiryLotsPage = ({
  Page<ExpiryLot, ExpiryBatchCursor> page,
  ExpiryTotals? totals,
  String currency,
  String zone,
  int warningDays,
});

typedef ExpiryRemovalInput = ({EntityId batch, int quantity});

/// The cost is absent for incomplete pools and never returned to warehouse
/// sessions. The review marks which case applies at operation level.
typedef ExpiryRemovalLine = ({ExpiryLot lot, int quantity, int? valueMicros});

final class ExpiryRemovalReview {
  ExpiryRemovalReview({
    required List<ExpiryRemovalLine> lines,
    required this.proof,
    required this.currency,
    required this.zone,
    required this.costVisible,
  }) : lines = List.unmodifiable(lines);

  final List<ExpiryRemovalLine> lines;
  final String proof, currency, zone;
  final bool costVisible;
}

typedef ExpiryHistoryEntry = ({
  EntityId id,
  bool collective,
  int at,
  String zone,
  String reason,
  String actor,
  int batches,
});

typedef ExpiryHistoryLine = ({
  EntityId batch,
  EntityId product,
  String name,
  String unit,
  CalendarDate? expiry,
  int quantity,
  int? valueMicros,
});

typedef ExpiryHistoryDetail = ({
  List<ExpiryHistoryLine> lines,
  String currency,
  bool costVisible,
});
