import 'package:flutter/material.dart';
import '../../../l10n/localization.dart';

/// An inline coach mark follows the settings path without changing any role.
class OperatingModelCoachMark extends StatelessWidget {
  const OperatingModelCoachMark({
    super.key,
    required this.heading,
    required this.body,
    required this.onDismiss,
    this.onNext,
    this.target,
  });

  final String heading, body;
  final VoidCallback onDismiss;
  final VoidCallback? onNext;
  final Widget? target;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: colors.secondaryContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.primary, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(context, heading),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(tr(context, body)),
            ?target,
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: onDismiss,
                  child: Text(
                    tr(
                      context,
                      onNext == null ? 'm57TourDone' : 'm57TourDismiss',
                    ),
                  ),
                ),
                if (onNext != null)
                  FilledButton(
                    onPressed: onNext,
                    child: Text(tr(context, 'm57TourNext')),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
