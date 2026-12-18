import '../../../core/domain/value_types.dart';
import '../../cash_drawer/domain/cash_pieces.dart';
import '../../payments/domain/payment_rules.dart';

enum SaleRefundMethod { cash, qris, transfer, external }

final class PendingSaleRefund {
  const PendingSaleRefund(this.id, this.amount, this.createdAt, this.reason);
  final EntityId id;
  final Money amount;
  final int createdAt;
  final String reason;
}

typedef SaleRefundCursor = ({
  EntityId sale,
  EntityId refund,
  int createdAt,
  int revision,
});

typedef OriginalPayment = ({
  String paymentId,
  int ordinal,
  String? name,
  String? methodId,
  int availableMinor,
  int createdAt,
  PaymentKind? kind,
  int? methodRevision,
  bool archived,
});

typedef RefundInstrument = ({
  String id,
  PaymentKind kind,
  String name,
  int? revision,
});

final class SaleRefundIntent {
  const SaleRefundIntent(
    this.method, {
    this.session,
    this.outgoing,
    this.original,
    this.instrument,
    this.historical = false,
  });
  final OriginalPayment? original;
  final ({String id, int revision})? instrument;
  final bool historical;
  final SaleRefundMethod method;
  final EntityId? session;
  final CashPieces? outgoing;
}

final class SaleRefundReceipt {
  const SaleRefundReceipt({
    required this.id,
    required this.returnId,
    required this.method,
    required this.amount,
    required this.createdAt,
    this.drawerEvent,
    this.instrument,
    this.original,
  });
  final EntityId id, returnId;
  final SaleRefundMethod method;
  final Money amount;
  final int createdAt;
  final EntityId? drawerEvent;
  final RefundInstrument? instrument;
  final OriginalPayment? original;
}

/// A missing or explicitly withdrawn observation means unknown. A recorded
/// zero and a positive confirmed fee use the same independently audited fact.
final class RefundFeeDetail {
  const RefundFeeDetail(this.receipt, this.revision, this.amount, this.reason);
  final SaleRefundReceipt receipt;
  final int revision;
  final Money? amount;
  final String? reason;
}
