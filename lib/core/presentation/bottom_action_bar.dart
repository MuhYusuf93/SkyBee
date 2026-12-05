import 'package:flutter/material.dart';

/// Place in a Scaffold's bottomNavigationBar. The persistent bar reserves body
/// space and follows the keyboard so form fields remain in the scroll viewport.
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Material(
        color: colors.surface,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: colors.outlineVariant)),
          ),
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Keep a validation message beside the action without consuming the short
/// keyboard viewport. Its full text is available by long press.
class BottomActionMessage extends StatelessWidget {
  const BottomActionMessage(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: message,
    child: Text(
      message,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: Theme.of(context).colorScheme.error,
      ),
    ),
  );
}
