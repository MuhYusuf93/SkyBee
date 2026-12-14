part of 'backup_settings_screen.dart';

Widget _backupPanel(
  BuildContext context,
  List<Widget> children, {
  Key? key,
  Color? background,
}) => _backupFrame(
  context,
  children,
  key: key,
  inset: false,
  background: background,
);

Widget _backupItem(BuildContext context, List<Widget> children, {Key? key}) =>
    _backupFrame(context, children, key: key, inset: true);

Widget _backupFrame(
  BuildContext context,
  List<Widget> children, {
  required Key? key,
  required bool inset,
  Color? background,
}) {
  final colors = Theme.of(context).colorScheme;
  return Material(
    key: key,
    color: background ?? (inset ? colors.surface : colors.surfaceContainerLow),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(inset ? 14 : 16),
      side: BorderSide(color: colors.outlineVariant),
    ),
    child: Padding(
      padding: EdgeInsets.all(inset ? 12 : 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: children,
      ),
    ),
  );
}

/// Tint only the backup-mode surfaces while using normal theme foregrounds.
Color _simpleBackupSurface(ColorScheme colors, Color background) =>
    Color.alphaBlend(
      colors.error.withValues(
        alpha: colors.brightness == Brightness.dark ? .14 : .10,
      ),
      background,
    );

Widget _sectionHeading(
  BuildContext context,
  String title, {
  Widget? info,
  Key? key,
  bool subheading = false,
}) {
  final theme = Theme.of(context).textTheme;
  final label = Semantics(
    key: key,
    header: true,
    child: Text(
      title,
      style: subheading ? theme.titleSmall : theme.titleMedium,
    ),
  );
  if (info == null) return label;
  return Row(
    children: [
      Expanded(child: label),
      info,
    ],
  );
}

Widget _numericText(String text) => Text(
  text,
  style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
);

Widget _statusBadge(BuildContext context, String label) {
  final colors = Theme.of(context).colorScheme;
  return DecoratedBox(
    decoration: ShapeDecoration(
      shape: const StadiumBorder(),
      color: colors.secondaryContainer,
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: colors.onSecondaryContainer),
      ),
    ),
  );
}

Widget _backupButtonTheme(BuildContext context, Widget child) {
  final theme = Theme.of(context);
  const style = ButtonStyle(
    minimumSize: WidgetStatePropertyAll(Size(48, 48)),
    padding: WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    ),
    tapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
  );
  return FilledButtonTheme(
    data: FilledButtonThemeData(
      style: theme.filledButtonTheme.style?.merge(style) ?? style,
    ),
    child: OutlinedButtonTheme(
      data: OutlinedButtonThemeData(
        style: theme.outlinedButtonTheme.style?.merge(style) ?? style,
      ),
      child: TextButtonTheme(
        data: TextButtonThemeData(
          style: theme.textButtonTheme.style?.merge(style) ?? style,
        ),
        child: child,
      ),
    ),
  );
}

/// Equal columns share their height when one label wraps. At larger text
/// sizes the actions stack in the same reading and focus order.
class _BackupActionPair extends StatelessWidget {
  const _BackupActionPair({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (children.length == 1) return children.single;

    return LayoutBuilder(
      builder: (context, constraints) {
        final minimumWidth =
            230 * MediaQuery.textScalerOf(context).scale(14) / 14;
        if (constraints.maxWidth < minimumWidth) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: children,
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [for (final child in children) Expanded(child: child)],
          ),
        );
      },
    );
  }
}
