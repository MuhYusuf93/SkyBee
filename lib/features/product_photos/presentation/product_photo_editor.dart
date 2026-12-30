import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../l10n/localization.dart';
import '../../inventory/domain/receipt_photo.dart';
import '../../inventory/presentation/receipt_photo_screen.dart';
import '../../management/domain/management_role.dart';
import '../application/photo_encoding.dart';
import '../application/product_photo_service.dart';
import 'product_photo_view.dart';

class ProductPhotoEditor extends StatefulWidget {
  const ProductPhotoEditor({
    super.key,
    required this.product,
    required this.onChanged,
    required this.onBusyChanged,
    this.change,
    this.enabled = true,
  });

  final String? product;
  final PhotoEdit? change;
  final ValueChanged<PhotoEdit?> onChanged;
  final ValueChanged<bool> onBusyChanged;
  final bool enabled;

  @override
  State<ProductPhotoEditor> createState() => _ProductPhotoEditorState();
}

class _ProductPhotoEditorState extends State<ProductPhotoEditor> {
  bool _busy = false;
  String? _error;
  ImageProvider? _preview;

  Future<void> _choose({required bool camera}) async {
    if (_busy) return;
    widget.onBusyChanged(true);
    setState(() {
      _busy = true;
      _error = null;
    });
    final app = context.read<AppServices>();
    final grant = app.management.generation;
    final generation = app.database.generation;
    try {
      await app.management.authorizeCurrent(
        capability: ManagementCapability.inventory,
      );
      if (!mounted) return;
      final Uint8List? bytes;
      if (camera) {
        final photo = await Navigator.of(context).push<ReceiptPhotoAsset>(
          MaterialPageRoute(
            builder: (_) => const InternalPhotoCaptureScreen(product: true),
          ),
        );
        bytes = photo?.jpeg;
      } else {
        bytes = await app.management.systemInteraction(
          () => app.backupPlatform.callNullable<Uint8List>('pickProductPhoto'),
        );
      }
      if (!mounted || bytes == null) return;
      final prepared = await prepareProductPhoto(bytes);
      await app.management.authorizeCurrent(
        capability: ManagementCapability.inventory,
      );
      if (!mounted ||
          grant != app.management.generation ||
          generation != app.database.generation ||
          app.productPhotos?.enabled.value != true) {
        return;
      }
      _preview?.evict();
      _preview = ResizeImage(
        MemoryImage(prepared.jpeg),
        width: 320,
        allowUpscaling: false,
      );
      widget.onChanged((replacement: prepared, remove: false));
    } on AppError catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'productPhotoImportFailed');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        widget.onBusyChanged(false);
      }
    }
  }

  void _remove() {
    _preview?.evict();
    _preview = null;
    widget.onChanged(
      widget.product == null ? null : (replacement: null, remove: true),
    );
  }

  @override
  void dispose() {
    _preview?.evict();
    if (_busy) {
      final onBusyChanged = widget.onBusyChanged;
      // ManagementGate can remove this editor while the parent form survives.
      WidgetsBinding.instance.addPostFrameCallback((_) => onBusyChanged(false));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photos = context.read<AppServices>().productPhotos;
    if (photos == null) return const SizedBox.shrink();
    return ValueListenableBuilder<bool>(
      valueListenable: photos.enabled,
      builder: (context, visible, _) {
        if (!visible) return const SizedBox.shrink();
        final preview = _preview;
        final canEdit = !_busy && widget.enabled;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(context, 'productPhoto'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (preview != null)
              SizedBox.square(
                dimension: 160,
                child: Image(
                  image: preview,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
              )
            else
              ProductPhotoView(
                widget.change?.remove == true ? null : widget.product,
                size: 160,
                detail: true,
              ),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton(
                  onPressed: canEdit ? () => _choose(camera: true) : null,
                  child: Text(tr(context, 'productPhotoTake')),
                ),
                OutlinedButton(
                  onPressed: canEdit ? () => _choose(camera: false) : null,
                  child: Text(tr(context, 'productPhotoChoose')),
                ),
                if ((widget.product != null && widget.change?.remove != true) ||
                    widget.change?.replacement != null)
                  TextButton(
                    onPressed: canEdit ? _remove : null,
                    child: Text(tr(context, 'productPhotoRemove')),
                  ),
                if (widget.change?.remove == true)
                  TextButton(
                    onPressed: canEdit ? () => widget.onChanged(null) : null,
                    child: Text(tr(context, 'cancel')),
                  ),
              ],
            ),
            if (_busy)
              LinearProgressIndicator(semanticsLabel: tr(context, 'loading')),
            if (_error case final error?)
              Semantics(liveRegion: true, child: Text(message(context, error))),
          ],
        );
      },
    );
  }
}
