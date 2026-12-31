import 'dart:async';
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
  late final AppServices _app;
  late final StreamSubscription<int> _session;
  late final StreamSubscription<Object?> _replacements;
  late final VoidCallback _photoSettingChanged;
  ({Uint8List bytes, int grant, int store, ManagementRole role})? _selected;
  Timer? _selectionExpiry;
  bool _busy = false;
  String? _error;
  ImageProvider? _preview;

  @override
  void initState() {
    super.initState();
    _app = context.read<AppServices>();
    _session = _app.management.sessionChanges.listen((grant) {
      final selection = _selected;
      if (selection != null &&
          (grant != selection.grant || !_app.management.isUnlocked)) {
        setState(_discardSelection);
      }
    });
    _replacements = _app.database.replacements.listen((_) {
      if (_selected != null) setState(_discardSelection);
    });
    _photoSettingChanged = () {
      if (_app.productPhotos?.enabled.value == false && _selected != null) {
        setState(_discardSelection);
      }
    };
    _app.productPhotos?.enabled.addListener(_photoSettingChanged);
  }

  void _discardSelection() {
    _selectionExpiry?.cancel();
    _selectionExpiry = null;
    _selected = null;
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    widget.onBusyChanged(true);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _app.management.authorizeCurrent(
        capability: ManagementCapability.inventory,
      );
      if (!mounted) return;
      await action();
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

  bool _current(int grant, int store, ManagementRole role) =>
      mounted &&
      grant == _app.management.generation &&
      store == _app.database.generation &&
      role == _app.management.lastRole &&
      _app.productPhotos?.enabled.value == true;

  Future<void> _choose({required bool camera}) => _run(() async {
    final grant = _app.management.generation;
    final store = _app.database.generation;
    final role = _app.management.lastRole;
    final Uint8List? bytes;
    if (camera) {
      final photo = await Navigator.of(context).push<ReceiptPhotoAsset>(
        MaterialPageRoute(
          builder: (_) => const InternalPhotoCaptureScreen(product: true),
        ),
      );
      bytes = photo?.jpeg;
    } else {
      bytes = await _app.management.systemInteraction(
        () => _app.backupPlatform.callNullable<Uint8List>('pickProductPhoto'),
      );
    }
    if (bytes == null || !_current(grant, store, role)) return;
    if (!camera && !_app.management.isUnlocked) {
      // The document activity can suspend the authorized session. Retain
      // only bounded input and require authorization before decoding it.
      if (bytes.isEmpty || bytes.length > maxPhotoInputBytes) {
        throw const AppError('productPhotoImportFailed');
      }
      _discardSelection();
      _selected = (bytes: bytes, grant: grant, store: store, role: role);
      _selectionExpiry = Timer(const Duration(minutes: 2), () {
        if (mounted) setState(_discardSelection);
      });
    } else {
      await _showPreview(bytes, grant, store, role);
    }
  });

  Future<void> _reviewSelection() => _run(() async {
    final selected = _selected;
    _discardSelection();
    if (selected == null ||
        !_current(selected.grant, selected.store, selected.role)) {
      return;
    }
    await _showPreview(
      selected.bytes,
      selected.grant,
      selected.store,
      selected.role,
    );
  });

  Future<void> _showPreview(
    Uint8List bytes,
    int grant,
    int store,
    ManagementRole role,
  ) async {
    final prepared = await prepareProductPhoto(bytes);
    await _app.management.authorizeCurrent(
      capability: ManagementCapability.inventory,
    );
    if (!_current(grant, store, role)) return;
    _discardSelection();
    _preview?.evict();
    _preview = ResizeImage(
      MemoryImage(prepared.jpeg),
      width: 320,
      allowUpscaling: false,
    );
    widget.onChanged((replacement: prepared, remove: false));
  }

  void _remove() {
    _discardSelection();
    _preview?.evict();
    _preview = null;
    widget.onChanged(
      widget.product == null ? null : (replacement: null, remove: true),
    );
  }

  @override
  void dispose() {
    _app.productPhotos?.enabled.removeListener(_photoSettingChanged);
    unawaited(_session.cancel());
    unawaited(_replacements.cancel());
    _discardSelection();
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
                if (_selected != null)
                  OutlinedButton(
                    onPressed: canEdit ? _reviewSelection : null,
                    child: Text(tr(context, 'm59OpenSelection')),
                  ),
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
