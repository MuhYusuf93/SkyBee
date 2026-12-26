import 'package:flutter/foundation.dart';
import '../../pricing/domain/pricing_models.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../application/cart_service.dart';
import '../domain/cashier_models.dart';
import '../domain/sale_unit_selection.dart';
import '../../inventory/domain/product_unit.dart';
import '../../settings/application/operational_feedback.dart';

/// Sole owner of the cashier basket. Mutations serialize while scanner input
/// can continue; stock remains service-owned, not cached as an authority here.
final class CartProvider extends ChangeNotifier {
  CartProvider(this.service, {this.feedback});
  final CartService service;
  final OperationalFeedback? feedback;
  CartSnapshot? snapshot;
  String? error;
  int _pending = 0;
  bool _disposed = false;
  Future<void> _tail = Future.value();
  bool saving = false;
  bool get busy => _pending > 0 || saving;

  /// Keep an unresolved intent when Pay closes. On process reopen the
  /// canonical draft/receipt pointer is the durable source of truth.
  ({EntityId draft, int generation})? checkoutAttempt;

  /// Lock before draining scanner mutations, so checkout sees their final revision.
  Future<void> beginCheckout() async {
    saving = true;
    _notify();
    await _tail;
  }

  void endCheckout() {
    saving = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<bool> _run(
    Future<CartSnapshot> Function() action, {
    bool readOnly = false,
    bool Function()? addition,
  }) {
    if (_disposed) return Future.value(false);
    if ((saving || checkoutAttempt != null) && !readOnly) {
      return Future.value(false);
    }
    _pending++;
    final generation = service.database.generation;
    error = null;
    _notify();
    final result = _tail.then((_) async {
      final adding = addition?.call() ?? false;
      try {
        if (generation != service.database.generation) {
          throw const AppError('m3OperationFailed');
        }
        snapshot = await action();
        if (snapshot!.completedId != null &&
            checkoutAttempt?.draft == snapshot!.id &&
            checkoutAttempt?.generation == generation) {
          checkoutAttempt = null;
        }
        if (adding) feedback?.emit(OperationFeedback.added);
        return true;
      } on AppError catch (e) {
        error = e.message;
        if (adding && e.message != 'm54ScanRouteChanged') {
          feedback?.emit(OperationFeedback.rejected);
        }
        return false;
      } on Object {
        error = 'm3OperationFailed';
        if (adding) feedback?.emit(OperationFeedback.rejected);
        return false;
      } finally {
        _pending--;
        _notify();
      }
    });
    _tail = result.then<void>((_) {});
    return result;
  }

  Future<bool> open() => _run(service.open);
  Future<bool> refresh() =>
      _run(() => service.read(snapshot!.id), readOnly: true);
  Future<bool> add(
    EntityId id, {
    void Function()? requireIntent,
    ProductUnit? unit,
  }) => _run(
    () => service.add(
      snapshot!.id,
      id,
      requireIntent: requireIntent,
      selectedUnit: unit,
    ),
    addition: () => true,
  );
  Future<bool> gift(EntityId id, int units) => _run(
    () => service.add(snapshot!.id, id, units: units),
    addition: () => true,
  );
  Future<bool> quantity(EntityId id, int quantity) => _run(
    () => service.quantity(snapshot!.id, id, quantity),
    addition: () =>
        snapshot?.lines.any(
          (line) => line.product.id == id && quantity > line.quantity,
        ) ??
        false,
  );
  Future<bool> priceChoice(
    EntityId id,
    CartPriceChoice choice, {
    bool wholesale = false,
  }) => _run(
    () => service.priceChoice(snapshot!.id, id, choice, wholesale: wholesale),
  );
  Future<bool> redeem(int revision, int points) =>
      _run(() => service.redeem(snapshot!.id, revision, points));
  Future<bool> pricing(EntityId id, PricingMode mode) =>
      _run(() => service.pricing(snapshot!.id, id, mode));
  Future<bool> setComposition(
    EntityId id,
    int expectedRevision,
    int base,
    List<SaleUnitSelection> units,
  ) => _run(
    () =>
        service.setComposition(snapshot!.id, id, expectedRevision, base, units),
  );
  CartUndo? undoToken;
  Duration undoRemaining(CartUndo token) => Duration(
    milliseconds: token.expiresAt - service.store.clock.elapsedMilliseconds,
  );

  bool canUndo(CartUndo token) =>
      !_disposed &&
      !busy &&
      checkoutAttempt == null &&
      identical(undoToken, token) &&
      snapshot?.id == token.draftId &&
      snapshot?.completedId == null &&
      snapshot?.revision == token.expectedRevision &&
      !undoRemaining(token).isNegative;
  Future<bool> remove({EntityId? productId}) => _run(() async {
    final result = await service.remove(snapshot!.id, productId: productId);
    undoToken = result.$2;
    return result.$1;
  });
  Future<bool> undo({CartUndo? token}) => _run(() async {
    final selected = token ?? undoToken;
    if (selected == null) throw const AppError('m3UndoExpired');
    final result = await service.undo(selected);
    if (identical(selected, undoToken)) undoToken = null;
    return result;
  });
  Future<bool> acceptPrices({CartSnapshot? reviewed}) async {
    final current = snapshot!;
    final accepted = await _run(
      () => service.acceptPrices(
        current.id,
        current.revision,
        expectedQuote: reviewed == null
            ? current.currentQuoteJson
            : reviewed.currentQuoteJson,
        reviewed: reviewed,
      ),
    );
    if (!accepted && error == 'm3PricesChanged') {
      final rejection = error;
      await refresh();
      error = rejection;
      _notify();
    }
    return accepted;
  }

  Future<bool> selectMember(CustomerChoice choice) =>
      _run(() => service.selectMember(snapshot!.id, choice));
  Future<bool> next() => _run(() => service.next(snapshot!.id));
  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
