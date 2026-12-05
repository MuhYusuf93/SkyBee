import 'package:flutter/material.dart';

import '../../l10n/localization.dart';

class NativeFeatureNotice extends StatelessWidget {
  const NativeFeatureNotice(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(context, title))),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [Text(tr(context, 'm56WebNativeOnly'))],
    ),
  );
}
