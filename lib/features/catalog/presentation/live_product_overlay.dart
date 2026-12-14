import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../l10n/localization.dart';

/// Geometry is resolved in the root overlay against the keyboard and safe
/// area. TextFieldTapRegion owns pointer events inside the panel, including
/// drag-to-scroll, so losing focus cannot swallow a product tap.
class LiveProductOverlay extends StatefulWidget {
  const LiveProductOverlay({
    super.key,
    required this.focus,
    required this.anchor,
    required this.active,
    required this.loading,
    required this.panel,
    required this.session,
    this.restoreOnFocus = false,
  });

  final FocusNode focus;
  final Widget anchor, panel;
  final bool active, loading;
  final bool restoreOnFocus;
  final Object session;

  @override
  State<LiveProductOverlay> createState() => _LiveProductOverlayState();
}

class _LiveProductOverlayState extends State<LiveProductOverlay>
    with WidgetsBindingObserver {
  final _portal = OverlayPortalController();
  Timer? _skeletonTimer;
  bool _skeleton = false, _foreground = true, _scheduled = false;
  Object? _dismissedSession;

  bool get _eligible =>
      widget.active &&
      widget.focus.hasFocus &&
      _foreground &&
      _dismissedSession != widget.session &&
      (ModalRoute.of(context)?.isCurrent ?? true);

  void _focusChanged() {
    if (!widget.restoreOnFocus && !widget.focus.hasFocus) {
      _dismissedSession = widget.session;
    }
    _schedule();
  }

  @override
  void initState() {
    super.initState();
    widget.focus.addListener(_focusChanged);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _schedule();
  }

  @override
  void didUpdateWidget(LiveProductOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focus != widget.focus) {
      oldWidget.focus.removeListener(_focusChanged);
      widget.focus.addListener(_focusChanged);
    }
    _schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) return;
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) widget.focus.unfocus();
    _schedule();
  }

  void _schedule() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted) return;
      if (!_eligible || !widget.loading) {
        _skeletonTimer?.cancel();
        _skeletonTimer = null;
        if (_skeleton) setState(() => _skeleton = false);
      } else {
        _skeletonTimer ??= Timer(const Duration(milliseconds: 460), () {
          if (mounted && _eligible && widget.loading) {
            setState(() => _skeleton = true);
            _portal.show();
          }
        });
      }
      final show = _eligible && (!widget.loading || _skeleton);
      if (show && !_portal.isShowing) _portal.show();
      if (!show && _portal.isShowing) _portal.hide();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) => OverlayPortal.overlayChildLayoutBuilder(
    controller: _portal,
    overlayChildBuilder: (context, layout) {
      if (!_eligible || (widget.loading && !_skeleton)) {
        return const SizedBox.shrink();
      }
      final anchor = MatrixUtils.transformRect(
        layout.childPaintTransform,
        Offset.zero & layout.childSize,
      );
      final media = MediaQuery.of(context);
      final bottom =
          layout.overlaySize.height -
          math.max(media.viewInsets.bottom, media.padding.bottom);
      final below = bottom - anchor.bottom - 4;
      final above = anchor.top - media.padding.top - 4;
      final openBelow = below >= 140 || below >= above;
      final height = math.min(280.0, openBelow ? below : above);
      if (height < 48 ||
          anchor.width <= 0 ||
          anchor.bottom < media.padding.top ||
          anchor.top >= bottom) {
        return const SizedBox.shrink();
      }
      final width = math.min(anchor.width, layout.overlaySize.width);
      return Positioned(
        left: anchor.left.clamp(0, layout.overlaySize.width - width).toDouble(),
        top: openBelow ? anchor.bottom + 4 : null,
        bottom: openBelow ? null : layout.overlaySize.height - anchor.top + 4,
        width: width,
        child: TextFieldTapRegion(
          child: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(12),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: height),
              child: widget.loading
                  ? const ProductSearchSkeleton()
                  : widget.panel,
            ),
          ),
        ),
      );
    },
    child: widget.anchor,
  );

  @override
  void dispose() {
    widget.focus.removeListener(_focusChanged);
    WidgetsBinding.instance.removeObserver(this);
    _skeletonTimer?.cancel();
    super.dispose();
  }
}

/// Emphasize a literal complete word or literal slice, never an inferred edit.
Widget highlightedProductName(BuildContext context, String name, String query) {
  final token = query.trim();
  if (token.length < 2) return Text(name);
  final match = RegExp(
    RegExp.escape(token),
    caseSensitive: false,
  ).firstMatch(name);
  if (match == null) return Text(name);
  final matched = name.substring(match.start, match.end);
  final hasNumber = RegExp(r'\d').hasMatch(matched);
  bool adjacentToWord(int offset) =>
      offset >= 0 &&
      offset < name.length &&
      RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(name[offset]);
  if (hasNumber &&
      (adjacentToWord(match.start - 1) || adjacentToWord(match.end))) {
    return Text(name);
  }
  return Text.rich(
    TextSpan(
      children: [
        TextSpan(text: name.substring(0, match.start)),
        TextSpan(
          text: matched,
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        TextSpan(text: name.substring(match.end)),
      ],
    ),
  );
}

class ProductSearchSkeleton extends StatelessWidget {
  const ProductSearchSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: tr(context, 'loading'),
    child: ExcludeSemantics(
      child: ListView(
        primary: false,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (final width in [.73, .55, .64])
            SizedBox(
              height: 56,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FractionallySizedBox(
                    widthFactor: width,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const SizedBox(height: 12),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
