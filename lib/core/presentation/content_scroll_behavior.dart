import 'package:flutter/material.dart';

/// Reserve the scrollbar track outside the viewport so rows and fields keep
/// their full hit targets. RawScrollbar paints only when content overflows.
class ContentScrollBehavior extends MaterialScrollBehavior {
  const ContentScrollBehavior();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    final horizontal =
        axisDirectionToAxis(details.direction) == Axis.horizontal;
    return RawScrollbar(
      controller: details.controller,
      thumbVisibility: horizontal,
      interactive: false,
      thickness: 2,
      radius: const Radius.circular(2),
      crossAxisMargin: 1,
      thumbColor: Theme.of(
        context,
      ).colorScheme.onSurfaceVariant.withValues(alpha: .45),
      child: Padding(
        padding: horizontal
            ? const EdgeInsets.only(bottom: 4)
            : const EdgeInsetsDirectional.only(end: 4),
        child: child,
      ),
    );
  }
}
