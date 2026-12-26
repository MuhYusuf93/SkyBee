import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../cash_drawer/domain/cash_pieces.dart';

const invalidReceiptFunding = AppError('receiptFundingInvalid');

enum ReceiptFundingKind { paid, priorExpense, capital }

/// A receipt can carry multiple independently evidenced allocations over time.
/// Missing allocations remain visible as unresolved coverage.
final class ReceiptFundingInput {
  const ReceiptFundingInput({
    required this.operation,
    required this.kind,
    required this.amount,
    required this.reference,
    this.account,
    this.expense,
    this.session,
    this.pieces,
    this.reverses,
  });

  final String operation, reference;
  final ReceiptFundingKind kind;
  final Money amount;
  final String? account, expense, session, reverses;
  final CashPieces? pieces;

  List<Object?> get fingerprint => [
    operation,
    kind.name,
    amount.amountMinor,
    amount.currencyCode,
    amount.scale,
    reference.trim(),
    account,
    expense,
    session,
    pieces?.encode(),
    reverses,
  ];
}
