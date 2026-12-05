import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart';

final class WorkspaceBusy implements Exception {
  const WorkspaceBusy();
}

final class WorkspaceUnsupported implements Exception {
  const WorkspaceUnsupported();
}

/// A cross-tab exclusive lease. A tab that cannot prove ownership may not
/// open the SQL connection, even when each tab has a dedicated SQLite worker.
final class WorkspaceLock {
  WorkspaceLock._();
  final _done = Completer<JSAny?>();

  static Future<WorkspaceLock> acquire(String name) async {
    if (!window.isSecureContext ||
        !window.navigator.hasProperty('locks'.toJS).toDart) {
      throw const WorkspaceUnsupported();
    }
    final ready = Completer<WorkspaceLock>();
    final callback = ((JSObject? handle) {
      if (handle == null) {
        ready.completeError(const WorkspaceBusy());
        return Future<JSAny?>.value(null).toJS;
      }
      final lease = WorkspaceLock._();
      ready.complete(lease);
      return lease._done.future.toJS;
    }).toJS;
    // The browser releases this lock when its document is discarded.
    unawaited(
      window.navigator.locks
          .request(name, LockOptions(ifAvailable: true), callback)
          .toDart
          .then<void>(
            (_) {},
            onError: (Object error, StackTrace stack) {
              if (!ready.isCompleted) ready.completeError(error, stack);
            },
          ),
    );
    return ready.future;
  }

  void release() {
    if (!_done.isCompleted) _done.complete(null);
  }
}
