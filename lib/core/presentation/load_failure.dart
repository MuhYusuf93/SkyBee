import 'package:flutter/material.dart';

import '../../app/skybee_colors.dart';
import '../../l10n/localization.dart';
import '../domain/app_error.dart';

/// A read failure with an optional recovery action supplied by the route.
/// The route decides whether to retry a read, reset a stale cursor, or go back.
class LoadFailure extends StatelessWidget {
  const LoadFailure({
    super.key,
    required this.message,
    this.onAction,
    this.action = 'tryAgain',
  });

  final String message;
  final VoidCallback? onAction;
  final String action;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 4,
    children: [
      Semantics(
        liveRegion: true,
        child: SkyBeeStatus(
          label: message,
          colors: SkyBeeColors.of(context).danger,
          icon: Icons.error_outline,
        ),
      ),
      if (onAction != null)
        TextButton(onPressed: onAction, child: Text(tr(context, action))),
    ],
  );
}

/// A stale, missing or inaccessible record cannot be repaired by reloading
/// that same identifier. Callers opt into any additional domain-specific cases.
bool canRetryRead(Object? error, Set<String> permanentCodes) =>
    error is! AppError || !permanentCodes.contains(error.message);
