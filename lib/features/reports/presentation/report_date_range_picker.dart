import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../../l10n/localization.dart';

/// The calendar owns an uncommitted selection. A horizontal swipe still wins
/// when the finger moves before the long-press recognizer starts a range.
class ReportDateRangePicker extends StatefulWidget {
  const ReportDateRangePicker({
    super.key,
    required this.first,
    required this.last,
    required this.initial,
  });

  final DateTime first, last;
  final DateTimeRange initial;

  @override
  State<ReportDateRangePicker> createState() => _ReportDateRangePickerState();
}

class _ReportDateRangePickerState extends State<ReportDateRangePicker> {
  late DateTime _start = widget.initial.start;
  late DateTime? _end = widget.initial.end;
  DateTime? _anchor, _preview;
  late final int _lastPage = _monthIndex(widget.last);
  late int _month = _monthIndex(_start);
  late final _pages = PageController(initialPage: _month);

  int _monthIndex(DateTime date) =>
      (date.year - widget.first.year) * 12 + date.month - widget.first.month;

  DateTime _monthAt(int index) =>
      DateTime(widget.first.year, widget.first.month + index);

  bool _enabled(DateTime date) =>
      !date.isBefore(widget.first) && !date.isAfter(widget.last);

  DateTimeRange _range(DateTime first, DateTime last) => first.isAfter(last)
      ? DateTimeRange(start: last, end: first)
      : DateTimeRange(start: first, end: last);

  DateTimeRange get _highlight =>
      _range(_anchor ?? _start, _preview ?? _end ?? _start);

  void _tap(DateTime date) => setState(() {
    if (_end == null) {
      final next = _range(_start, date);
      _start = next.start;
      _end = next.end;
    } else {
      _start = date;
      _end = null;
    }
  });

  void _finishDrag() => setState(() {
    final anchor = _anchor;
    if (anchor == null) return;
    final next = _range(anchor, _preview ?? anchor);
    _start = next.start;
    _end = next.end;
    _anchor = _preview = null;
  });

  Future<void> _enterDates() async {
    final result = await showDateRangePicker(
      context: context,
      firstDate: widget.first,
      lastDate: widget.last,
      initialDateRange: _end == null ? null : _range(_start, _end!),
      initialEntryMode: DatePickerEntryMode.inputOnly,
      saveText: tr(context, 'm57ApplyDateRange'),
    );
    if (!mounted || result == null) return;
    setState(() {
      _start = result.start;
      _end = result.end;
    });
    _pages.jumpToPage(_monthIndex(_start));
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final labels = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final month = _monthAt(_month);
    final availableWidth = MediaQuery.sizeOf(context).width;
    final cellHeight = math.max(
      40.0,
      MediaQuery.textScalerOf(context).scale(15) + 15,
    );
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: labels.cancelButtonLabel,
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(labels.dateRangePickerHelpText),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_calendar_outlined),
            tooltip: labels.inputDateModeButtonLabel,
            onPressed: _anchor == null ? _enterDates : null,
          ),
          TextButton(
            onPressed: _end == null || _anchor != null
                ? null
                : () => Navigator.pop(context, _range(_start, _end!)),
            child: Text(tr(context, 'm57ApplyDateRange')),
          ),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            child: SizedBox(
              width: math.min(availableWidth, 560),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        '${labels.formatMediumDate(_highlight.start)} – '
                        '${_end == null && _anchor == null ? labels.dateRangeEndLabel : labels.formatMediumDate(_highlight.end)}',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        tooltip: labels.previousMonthTooltip,
                        onPressed: _month == 0
                            ? null
                            : () => _pages.previousPage(
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeOut,
                              ),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            labels.formatMonthYear(month),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: labels.nextMonthTooltip,
                        onPressed: _month == _lastPage
                            ? null
                            : () => _pages.nextPage(
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeOut,
                              ),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      for (var day = 0; day < 7; day++)
                        Expanded(
                          child: Text(
                            labels.narrowWeekdays[(day +
                                    labels.firstDayOfWeekIndex) %
                                7],
                            textAlign: TextAlign.center,
                          ),
                        ),
                    ],
                  ),
                  SizedBox(
                    height: cellHeight * 6,
                    child: PageView.builder(
                      controller: _pages,
                      itemCount: _lastPage + 1,
                      onPageChanged: (month) => setState(() => _month = month),
                      itemBuilder: (context, index) =>
                          _grid(context, _monthAt(index), cellHeight),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _grid(BuildContext context, DateTime month, double height) {
    final labels = MaterialLocalizations.of(context);
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final offset = DateUtils.firstDayOffset(month.year, month.month, labels);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth / 7;
        DateTime? hit(Offset position) {
          final row = (position.dy / height).floor();
          final column = (position.dx / width).floor();
          if (row < 0 || row > 5 || column < 0 || column > 6) return null;
          final day = row * 7 + (rtl ? 6 - column : column) - offset + 1;
          if (day < 1 || day > days) return null;
          final date = DateTime(month.year, month.month, day);
          return _enabled(date) ? date : null;
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onLongPressStart: (event) {
            final date = hit(event.localPosition);
            if (date != null) setState(() => _anchor = _preview = date);
          },
          onLongPressMoveUpdate: (event) {
            final date = hit(event.localPosition);
            if (_anchor != null && date != null) {
              setState(() => _preview = date);
            }
          },
          onLongPressEnd: (_) => _finishDrag(),
          onLongPressCancel: () {
            if (_anchor != null) setState(() => _anchor = _preview = null);
          },
          child: Column(
            children: [
              for (var row = 0; row < 6; row++)
                SizedBox(
                  height: height,
                  child: Row(
                    children: [
                      for (var column = 0; column < 7; column++)
                        Expanded(
                          child: _cell(
                            context,
                            month,
                            row * 7 + column - offset + 1,
                            days,
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _cell(BuildContext context, DateTime month, int day, int days) {
    if (day < 1 || day > days) return const SizedBox.expand();
    final date = DateTime(month.year, month.month, day);
    final range = _highlight;
    final enabled = _enabled(date);
    final selected = !date.isBefore(range.start) && !date.isAfter(range.end);
    final first = date == range.start, last = date == range.end;
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: MaterialLocalizations.of(context).formatFullDate(date),
      onTap: enabled ? () => _tap(date) : null,
      excludeSemantics: true,
      child: DecoratedBox(
        key: ValueKey(('range-day', date)),
        decoration: BoxDecoration(
          color: selected ? colors.primaryContainer : null,
          borderRadius: BorderRadiusDirectional.horizontal(
            start: Radius.circular(first ? 24 : 0),
            end: Radius.circular(last ? 24 : 0),
          ),
        ),
        child: InkWell(
          onTap: enabled ? () => _tap(date) : null,
          child: Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: first || last ? colors.primary : null,
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: Text(
                  MaterialLocalizations.of(context).formatDecimal(day),
                  style: TextStyle(
                    color: !enabled
                        ? colors.onSurface.withValues(alpha: 0.38)
                        : first || last
                        ? colors.onPrimary
                        : selected
                        ? colors.onPrimaryContainer
                        : colors.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
