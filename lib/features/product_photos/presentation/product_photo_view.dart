import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../application/product_photo_loader.dart';

/// Keeps its exact footprint from placeholder through decode. List forms use
/// a leading row slot to keep ListTile's default text position when switched off.
class ProductPhotoView extends StatelessWidget {
  const ProductPhotoView(
    this.product, {
    super.key,
    this.size = 44,
    this.detail = false,
    this.inline = false,
    this.loader,
  });

  final String? product;
  final double size;
  final bool detail, inline;
  final ProductPhotoLoader? loader;

  @override
  Widget build(BuildContext context) {
    final source = loader ?? context.read<AppServices?>()?.photoLoader;
    if (source == null) return const SizedBox.shrink();
    return ValueListenableBuilder<bool>(
      valueListenable: source.photos.enabled,
      builder: (context, enabled, _) {
        if (!enabled) return const SizedBox.shrink();
        return Padding(
          padding: inline
              ? const EdgeInsetsDirectional.only(end: 8)
              : EdgeInsets.zero,
          child: SizedBox.square(
            dimension: size,
            child: product == null
                ? const _Placeholder()
                : _ImageSlot(
                    key: ValueKey((product, detail)),
                    product: product!,
                    detail: detail,
                    loader: source,
                  ),
          ),
        );
      },
    );
  }
}

class ProductPhotoTitle extends StatelessWidget {
  const ProductPhotoTitle(
    this.product, {
    super.key,
    required this.child,
    this.size = 44,
    this.searchResult = false,
  });
  final String product;
  final Widget child;
  final double size;
  final bool searchResult;

  @override
  Widget build(BuildContext context) {
    final loader = context.read<AppServices?>()?.photoLoader;
    if (loader == null || (searchResult && loader.fixtureTextSearch)) {
      return child;
    }
    return ValueListenableBuilder<bool>(
      valueListenable: loader.photos.enabled,
      child: child,
      builder: (_, enabled, title) => !enabled
          ? title!
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ProductPhotoView(
                  product,
                  size: size,
                  inline: true,
                  loader: loader,
                ),
                Flexible(child: title!),
              ],
            ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        Icons.image_outlined,
        size: 20,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

class _ImageSlot extends StatefulWidget {
  const _ImageSlot({
    super.key,
    required this.product,
    required this.detail,
    required this.loader,
  });
  final String product;
  final bool detail;
  final ProductPhotoLoader loader;

  @override
  State<_ImageSlot> createState() => _ImageSlotState();
}

class _ImageSlotState extends State<_ImageSlot> {
  ScrollPosition? _position;
  StreamSubscription<String>? _changes;
  PhotoImage? _image;
  Timer? _timer;
  bool _present = true, _resolved = false, _working = false;
  int _epoch = 0;

  @override
  void initState() {
    super.initState();
    _changes = widget.loader.photos.changes.listen((id) {
      if (id == widget.product) _reset();
    });
    widget.loader.pressure.addListener(_reset);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _present = ModalRoute.isCurrentOf(context) ?? true;
    final position = Scrollable.maybeOf(context)?.position;
    if (_position != position) {
      _position?.removeListener(_scroll);
      _position?.isScrollingNotifier.removeListener(_scroll);
      _position = position;
      _position?.addListener(_scroll);
      _position?.isScrollingNotifier.addListener(_scroll);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scroll();
    });
  }

  bool get _intersects {
    final position = _position;
    final target = context.findRenderObject();
    if (position == null) return true;
    if (target is! RenderBox || !target.attached || !target.hasSize) {
      return false;
    }
    final viewport = RenderAbstractViewport.maybeOf(target);
    if (viewport == null || !position.hasContentDimensions) return true;
    final offsets = (
      viewport.getOffsetToReveal(target, 0).offset,
      viewport.getOffsetToReveal(target, 1).offset,
    );
    final prefetch = widget.loader.prefetch;
    final extent = axisDirectionToAxis(position.axisDirection) == Axis.vertical
        ? target.size.height
        : target.size.width;
    return position.pixels >= offsets.$2 - extent - prefetch &&
        position.pixels <= offsets.$1 + extent + prefetch;
  }

  void _scroll() {
    if (!_present || !_intersects) {
      if (_image != null || _resolved || _working) _reset(schedule: false);
      return;
    }
    if (!_resolved && !_working) _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 120), () => unawaited(_load()));
  }

  void _reset({bool schedule = true}) {
    if (!mounted) return;
    _epoch++;
    _timer?.cancel();
    final old = _image;
    _resolved = false;
    _image = null;
    if (old != null) setState(old.dispose);
    if (schedule && _present) _schedule();
  }

  Future<void> _load() async {
    if (!mounted ||
        !_present ||
        !_intersects ||
        _resolved ||
        _working ||
        (_position?.isScrollingNotifier.value ?? false)) {
      return;
    }
    final epoch = _epoch;
    _working = true;
    bool current() =>
        mounted &&
        _present &&
        epoch == _epoch &&
        !(_position?.isScrollingNotifier.value ?? false);
    final result = await widget.loader.load(
      widget.product,
      widget.detail,
      current,
    );
    _working = false;
    if (current() && !result.retry) {
      setState(() {
        _image = result.image;
        _resolved = true;
      });
    } else {
      result.image?.dispose();
      if (mounted) _scroll();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _position?.removeListener(_scroll);
    _position?.isScrollingNotifier.removeListener(_scroll);
    widget.loader.pressure.removeListener(_reset);
    unawaited(_changes?.cancel());
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    return image == null
        ? const _Placeholder()
        : ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: RawImage(
                key: ValueKey('product-photo-${widget.product}'),
                image: image.image,
                fit: BoxFit.contain,
              ),
            ),
          );
  }
}
