import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/pagination/paged_controller.dart';
import '../application/sale_history_service.dart';
import '../domain/sale_transaction.dart';
import '../domain/sale_transaction_repository.dart';

/// Owns the history filters and remembers whether a failed read was an append,
/// a first-page refresh, or a period lookup. Retries use that same intent.
final class SaleHistoryProvider extends ChangeNotifier {
  SaleHistoryProvider(this.service) {
    _pager = PagedController(
      filter: _all(),
      load: (filter, cursor) => service.page(filter, after: cursor),
    );
    _commits = service.database.commits.listen((_) {
      if (busy) {
        _refreshPending = true;
      } else {
        unawaited(load());
      }
    });
  }

  final SaleHistoryService service;
  late final PagedController<
    SaleTransaction,
    SaleHistoryCursor,
    SaleHistoryFilter
  >
  _pager;
  late final StreamSubscription<int> _commits;
  String zone = 'Asia/Jakarta';
  String? error;
  bool _disposed = false;
  bool _running = false;
  bool _refreshPending = false;
  bool loaded = false;
  bool allTime = true;
  Future<void> Function()? _failedRead;

  List<SaleTransaction> get items => _pager.items;
  SaleHistoryCursor? get cursor => _pager.cursor;
  SaleHistoryFilter get filter => _pager.filter;
  bool get busy => _running || !loaded;
  bool get filtered =>
      !allTime ||
      filter.customerId != null ||
      filter.status != SaleHistoryStatus.all;

  SaleHistoryFilter _all({
    EntityId? customerId,
    SaleHistoryStatus status = SaleHistoryStatus.all,
  }) => SaleHistoryFilter(
    start: UtcInstant.fromMilliseconds(0),
    end: UtcInstant.fromMilliseconds(service.access.clock.milliseconds + 1),
    customerId: customerId,
    status: status,
  );

  Future<void> _run(Future<void> Function() read) async {
    if (_disposed || _running) return;
    _running = true;
    error = null;
    notifyListeners();
    try {
      await read();
      error = _pager.error;
    } on Object catch (failure) {
      error = safeError(failure);
    } finally {
      _failedRead = error == null ? null : read;
      loaded = true;
      _running = false;
      if (!_disposed) {
        // A commit during a read can invalidate the cursor just returned.
        final refresh = _refreshPending;
        _refreshPending = false;
        notifyListeners();
        if (refresh && error == null) unawaited(load());
      }
    }
  }

  Future<void> retry() async {
    if (_failedRead case final read?) await _run(read);
  }

  Future<void> load({bool more = false}) => _run(more ? _append : _refresh);

  Future<void> _append() async {
    final revision = cursor?.revision;
    await _pager.loadMore();
    if (!_disposed &&
        _pager.error != null &&
        revision != null &&
        revision != service.database.revision) {
      await _refresh();
    }
  }

  Future<void> _refresh() async {
    final nextZone = await service.timeZone();
    if (_disposed) return;
    await _pager.refresh(
      allTime
          ? _all(customerId: filter.customerId, status: filter.status)
          : filter,
    );
    if (_pager.error == null) zone = nextZone;
  }

  Future<void> all() => _change(
    _all(customerId: filter.customerId, status: filter.status),
    useAllTime: true,
  );

  Future<void> clear() => _change(_all(), useAllTime: true);

  Future<void> dates(CalendarDate from, CalendarDate through) => _run(() async {
    final next = await service.period(
      from,
      through,
      customerId: filter.customerId,
      status: filter.status,
    );
    if (_disposed) return;
    allTime = false;
    await _pager.reset(next);
  });

  Future<void> customer(EntityId? id) => _change(
    SaleHistoryFilter(
      start: filter.start,
      end: filter.end,
      customerId: id,
      status: filter.status,
    ),
  );

  Future<void> status(SaleHistoryStatus value) => _change(
    SaleHistoryFilter(
      start: filter.start,
      end: filter.end,
      customerId: filter.customerId,
      status: value,
    ),
  );

  Future<void> _change(SaleHistoryFilter next, {bool? useAllTime}) => _run(() {
    allTime = useAllTime ?? allTime;
    return _pager.reset(next);
  });

  @override
  void dispose() {
    _disposed = true;
    unawaited(_commits.cancel());
    _pager.dispose();
    super.dispose();
  }
}
