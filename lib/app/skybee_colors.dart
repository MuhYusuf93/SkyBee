import 'package:flutter/material.dart';

/// Operational status and chart colors are independent of personalization.
@immutable
class SkyBeeColors extends ThemeExtension<SkyBeeColors> {
  const SkyBeeColors._({
    required this.success,
    required this.warning,
    required this.danger,
    required this.information,
    required this.neutral,
    required this.chart,
  });

  static const light = SkyBeeColors._(
    success: (ink: Color(0xff17633a), surface: Color(0xffe5f5ea)),
    warning: (ink: Color(0xff825100), surface: Color(0xfffff1cf)),
    danger: (ink: Color(0xffb4232d), surface: Color(0xfffde8eb)),
    information: (ink: Color(0xff1b5792), surface: Color(0xffe7f1ff)),
    neutral: (ink: Color(0xff465465), surface: Color(0xffe8edf2)),
    chart: [
      Color(0xff1759a6),
      Color(0xffa03077),
      Color(0xff23725c),
      Color(0xff946016),
      Color(0xff55469a),
    ],
  );
  static const dark = SkyBeeColors._(
    success: (ink: Color(0xff8ae3a9), surface: Color(0xff183729)),
    warning: (ink: Color(0xffffd17a), surface: Color(0xff3f301a)),
    danger: (ink: Color(0xffffadb3), surface: Color(0xff432229)),
    information: (ink: Color(0xff9bc7ff), surface: Color(0xff1d324b)),
    neutral: (ink: Color(0xffbecbd8), surface: Color(0xff303c49)),
    chart: [
      Color(0xff8cc1ff),
      Color(0xffeca7d5),
      Color(0xff70dab4),
      Color(0xfff4c170),
      Color(0xffbcafff),
    ],
  );

  final StatusColors success, warning, danger, information, neutral;
  final List<Color> chart;

  static SkyBeeColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<SkyBeeColors>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  SkyBeeColors copyWith({
    StatusColors? success,
    StatusColors? warning,
    StatusColors? danger,
    StatusColors? information,
    StatusColors? neutral,
    List<Color>? chart,
  }) => SkyBeeColors._(
    success: success ?? this.success,
    warning: warning ?? this.warning,
    danger: danger ?? this.danger,
    information: information ?? this.information,
    neutral: neutral ?? this.neutral,
    chart: chart ?? this.chart,
  );

  @override
  SkyBeeColors lerp(covariant SkyBeeColors? other, double t) {
    if (other == null || identical(this, other)) return this;
    StatusColors blend(StatusColors a, StatusColors b) => (
      ink: Color.lerp(a.ink, b.ink, t)!,
      surface: Color.lerp(a.surface, b.surface, t)!,
    );
    return SkyBeeColors._(
      success: blend(success, other.success),
      warning: blend(warning, other.warning),
      danger: blend(danger, other.danger),
      information: blend(information, other.information),
      neutral: blend(neutral, other.neutral),
      chart: [
        for (var index = 0; index < chart.length; index++)
          Color.lerp(chart[index], other.chart[index], t)!,
      ],
    );
  }
}

typedef StatusColors = ({Color ink, Color surface});

/// A labelled status remains understandable without its color or icon.
class SkyBeeStatus extends StatelessWidget {
  const SkyBeeStatus({
    super.key,
    required this.label,
    required this.colors,
    required this.icon,
  });

  final String label;
  final StatusColors colors;
  final IconData icon;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: colors.surface,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(child: Icon(icon, size: 20, color: colors.ink)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(label, style: TextStyle(color: colors.ink)),
          ),
        ],
      ),
    ),
  );
}
