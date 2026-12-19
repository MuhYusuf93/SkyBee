import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'product_photos.dart';

ProductPhotos? activeProductPhotos(BuildContext context) {
  if (!photoExperiment) return null;
  final source = context.watch<ProductPhotos?>();
  return source?.enabled == true ? source : null;
}

Widget? productPhoto(
  BuildContext context,
  String id, {
  double size = 40,
  bool master = false,
  bool searchResult = false,
}) {
  final photos = activeProductPhotos(context);
  return photos == null || (searchResult && photos.textOnlySearch)
      ? null
      : ProductPhotoSlot(
          key: ValueKey('photo-$id-${photos.revision}'),
          photos: photos,
          id: id,
          size: size,
          master: master,
        );
}

class ProductPhotoSlot extends StatefulWidget {
  const ProductPhotoSlot({
    super.key,
    required this.photos,
    required this.id,
    required this.size,
    required this.master,
  });
  final ProductPhotos photos;
  final String id;
  final double size;
  final bool master;

  @override
  State<ProductPhotoSlot> createState() => _ProductPhotoSlotState();
}

class _ProductPhotoSlotState extends State<ProductPhotoSlot> {
  ui.Image? decoded;

  @override
  void initState() {
    super.initState();
    // The text and its action paint before any photo request is enqueued.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(load());
    });
  }

  Future<void> load() async {
    final revision = widget.photos.revision;
    bool current() =>
        mounted && widget.photos.enabled && revision == widget.photos.revision;
    ui.Image? result;
    if (widget.master) {
      ui.Codec? codec;
      try {
        final data = await widget.photos.bytes(widget.id, master: true);
        if (data != null && current()) {
          codec = await ui.instantiateImageCodec(
            data,
            targetWidth: 360,
            allowUpscaling: false,
          );
          result = (await codec.getNextFrame()).image;
        }
      } on Exception {
        // The detail and editor remain usable with a missing attachment.
      } finally {
        codec?.dispose();
      }
    } else {
      result = (await widget.photos.thumbnail(widget.id, current)).image;
    }
    if (!current()) {
      result?.dispose();
    } else if (result != null) {
      setState(() => decoded = result);
    }
  }

  @override
  void dispose() {
    decoded?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: widget.size,
    child: decoded == null
        ? const Icon(Icons.image_outlined, size: 21)
        : RawImage(
            key: ValueKey('photo-visible-${widget.id}'),
            image: decoded,
            fit: BoxFit.contain,
          ),
  );
}
