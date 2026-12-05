import 'package:flutter/material.dart';
import 'package:qr/qr.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/pin_boxes.dart';
import 'appearance_screen.dart';

/// Clearly labelled, nonfunctional public samples. Never reads a credential,
/// recovery enrollment or host invitation. The QR is not a valid pairing code.
class DocumentationSamplesScreen extends StatefulWidget {
  const DocumentationSamplesScreen({super.key});
  @override
  State<DocumentationSamplesScreen> createState() =>
      _DocumentationSamplesScreenState();
}

class _DocumentationSamplesScreenState
    extends State<DocumentationSamplesScreen> {
  final pin = TextEditingController(text: '0000'), focus = FocusNode();
  late final allowed = isDocumentationBuild();
  @override
  void dispose() {
    pin.dispose();
    focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(context, 'documentationSamples'))),
    body: FutureBuilder<bool>(
      future: allowed,
      builder: (context, snapshot) => snapshot.data != true
          ? Center(child: Text(tr(context, 'documentationDisabled')))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  tr(context, 'documentationDemoOnly'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 20),
                PinBoxes(
                  controller: pin,
                  focusNode: focus,
                  label: 'PIN (DEMO)',
                  enabled: false,
                  visible: false,
                  onChanged: (_) {},
                  onSubmitted: (_) {},
                ),
                const SizedBox(height: 20),
                Text(tr(context, 'm5RecoveryCode')),
                const SelectableText(
                  '01. DEMO  02. DEMO  03. DEMO  04. DEMO\n05. DEMO  06. DEMO  07. DEMO  08. DEMO\n09. DEMO  10. DEMO  11. DEMO  12. DEMO\n13. DEMO  14. DEMO  15. DEMO  16. DEMO\n17. DEMO  18. DEMO  19. DEMO  20. DEMO\n21. DEMO  22. DEMO  23. DEMO  24. DEMO',
                ),
                const SizedBox(height: 20),
                Text(tr(context, 'm55Invite')),
                Center(
                  child: CustomPaint(
                    size: const Size.square(240),
                    painter: _DemoQr(),
                  ),
                ),
                Text(tr(context, 'documentationDemoOnly')),
              ],
            ),
    ),
  );
}

class _DemoQr extends CustomPainter {
  final image = QrImage(
    QrCode(
      payload: QrPayload.fromString(
        'SKYBEE-DOCUMENTATION-DEMO-NOT-AN-INVITATION',
      ),
      errorCorrectLevel: QrErrorCorrectLevel.medium,
    ),
  );
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final cell = size.shortestSide / (image.moduleCount + 8),
        paint = Paint()..color = Colors.black;
    for (var y = 0; y < image.moduleCount; y++) {
      for (var x = 0; x < image.moduleCount; x++) {
        if (image.isDark(y, x)) {
          canvas.drawRect(
            Rect.fromLTWH((x + 4) * cell, (y + 4) * cell, cell, cell),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_DemoQr oldDelegate) => false;
}
