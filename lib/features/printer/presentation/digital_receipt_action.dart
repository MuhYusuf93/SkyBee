import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../l10n/localization.dart';
import '../application/digital_receipt_service.dart';

class DigitalReceiptAction extends StatefulWidget {
  const DigitalReceiptAction({
    super.key,
    required this.sale,
    required this.history,
  });
  final EntityId sale;
  final bool history;

  @override
  State<DigitalReceiptAction> createState() => _DigitalReceiptActionState();
}

class _DigitalReceiptActionState extends State<DigitalReceiptAction> {
  bool busy = false;
  String? error;

  Future<void> share(DigitalReceiptFormat format) async {
    if (busy) return;
    final sale = widget.sale;
    final route = ModalRoute.of(context);
    setState(() {
      error = null;
      busy = true;
    });
    try {
      await context.read<AppServices>().digitalReceipts.share(
        sale,
        history: widget.history,
        language: Localizations.localeOf(context).languageCode,
        format: format,
        stillOpen: () =>
            mounted && widget.sale == sale && route?.isCurrent != false,
      );
    } on AppError catch (failure) {
      if (mounted) setState(() => error = failure.message);
    } on Object {
      if (mounted) setState(() => error = 'm59ShareFailed');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb && defaultTargetPlatform != TargetPlatform.android) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PopupMenuButton<DigitalReceiptFormat>(
          key: const ValueKey('digital-receipt'),
          enabled: !busy,
          tooltip: tr(
            context,
            kIsWeb ? 'm59DownloadReceipt' : 'm59ShareReceipt',
          ),
          onSelected: share,
          itemBuilder: (context) => [
            PopupMenuItem(
              value: DigitalReceiptFormat.text,
              child: Text(tr(context, 'm59ReceiptText')),
            ),
            PopupMenuItem(
              value: DigitalReceiptFormat.pdf,
              child: Text(tr(context, 'm59ReceiptPdf')),
            ),
          ],
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Wrap(
              spacing: 8,
              children: [
                Icon(kIsWeb ? Icons.download : Icons.share_outlined),
                Text(
                  tr(
                    context,
                    kIsWeb ? 'm59DownloadReceipt' : 'm59ShareReceipt',
                  ),
                ),
              ],
            ),
          ),
        ),
        if (busy) const LinearProgressIndicator(),
        if (error case final message?)
          Text(tr(context, message), semanticsLabel: tr(context, message)),
      ],
    );
  }
}
