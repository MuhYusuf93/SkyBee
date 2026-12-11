import 'dart:async';
import 'package:flutter/material.dart';
import 'localization.dart';

/// Snackbar overlays rebuild against Localizations even after their originating
/// form is gone. Undo remains single-use and retains the service's time limit.
class LocalizedNotice extends StatefulWidget {
  const LocalizedNotice({
    super.key,
    required this.messageKey,
    this.onUndo,
    this.undoChanges,
    this.canUndo,
    this.expiresIn,
  });
  final String messageKey;
  final VoidCallback? onUndo;
  final Listenable? undoChanges;
  final bool Function()? canUndo;
  final Duration? expiresIn;
  @override
  State<LocalizedNotice> createState() => _LocalizedNoticeState();
}

class _LocalizedNoticeState extends State<LocalizedNotice> {
  bool used = false;
  Timer? expiration;
  @override
  void initState() {
    super.initState();
    if (widget.expiresIn case final duration?) {
      expiration = Timer(duration, () => setState(() => used = true));
    }
  }

  @override
  void dispose() {
    expiration?.cancel();
    super.dispose();
  }

  bool get available => !used && (widget.canUndo?.call() ?? true);

  Widget undo(BuildContext context) => TextButton(
    onPressed: available
        ? () {
            if (!available) return;
            setState(() => used = true);
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            widget.onUndo!();
          }
        : null,
    child: Text(tr(context, 'undo')),
  );
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(message(context, widget.messageKey)),
      if (widget.onUndo != null)
        Align(
          alignment: Alignment.centerRight,
          child: widget.undoChanges == null
              ? undo(context)
              : ListenableBuilder(
                  listenable: widget.undoChanges!,
                  builder: (context, _) => undo(context),
                ),
        ),
    ],
  );
}
