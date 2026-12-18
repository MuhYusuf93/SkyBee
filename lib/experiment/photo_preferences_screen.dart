import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/app_services.dart';
import '../features/management/presentation/management_gate.dart';
import '../l10n/localization.dart';
import 'product_photos.dart';

class PhotoPreferencesScreen extends StatelessWidget {
  const PhotoPreferencesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final photos = context.watch<ProductPhotos?>();
    return ManagementGate(
      child: Scaffold(
        appBar: AppBar(title: Text(tr(context, 'm5132PhotoTitle'))),
        body: SwitchListTile(
          key: const ValueKey('photo-settings-enabled'),
          title: Text(tr(context, 'm5132PhotoEnabled')),
          subtitle: Text(tr(context, 'm5132PhotoHelp')),
          value: photos?.enabled ?? false,
          onChanged: photos == null
              ? null
              : (value) async {
                  final management = context.read<AppServices>().management;
                  final generation = management.generation;
                  try {
                    await management.authorizeCurrent();
                    if (context.mounted &&
                        management.generation == generation) {
                      await photos.persistEnabled(
                        value,
                        () =>
                            context.mounted &&
                            management.isUnlocked &&
                            management.generation == generation,
                      );
                    }
                  } on Object {
                    // The existing owner gate handles a revoked grant.
                  }
                },
        ),
      ),
    );
  }
}
