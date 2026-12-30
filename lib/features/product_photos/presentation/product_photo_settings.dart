import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/management_gate.dart';

class ProductPhotoSettingsScreen extends StatefulWidget {
  const ProductPhotoSettingsScreen({super.key});

  @override
  State<ProductPhotoSettingsScreen> createState() =>
      _ProductPhotoSettingsState();
}

class _ProductPhotoSettingsState extends State<ProductPhotoSettingsScreen> {
  bool _saving = false;
  String? _error;

  Future<void> _set(bool value) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<AppServices>().productPhotos!.setEnabled(value);
    } catch (error) {
      if (mounted) setState(() => _error = safeError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final photos = context.read<AppServices>().productPhotos;
    return ManagementGate(
      child: Scaffold(
        appBar: AppBar(title: Text(tr(context, 'productPhotos'))),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            children: [
              if (photos != null)
                ValueListenableBuilder<bool>(
                  valueListenable: photos.enabled,
                  builder: (context, value, _) => SwitchListTile(
                    title: Text(tr(context, 'productPhotos')),
                    subtitle: Text(tr(context, 'productPhotosDescription')),
                    value: value,
                    onChanged: _saving ? null : _set,
                  ),
                ),
              if (_saving)
                LinearProgressIndicator(semanticsLabel: tr(context, 'loading')),
              if (_error case final error?)
                Semantics(
                  liveRegion: true,
                  child: Text(message(context, error)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
