import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart';

AudioContext? _feedbackAudio;

/// Browser policies can suspend audio or omit vibration entirely.
Future<void> playBrowserOperationalFeedback({
  required int vibrationMs,
  required int? frequency,
}) async {
  if (vibrationMs > 0) {
    try {
      window.navigator.vibrate(vibrationMs.toJS);
    } on Object {
      // Vibration is optional and independent of audio.
    }
  }
  if (frequency == null) return;
  final audio = _feedbackAudio ??= AudioContext();
  if (audio.state != 'running') {
    await audio.resume().toDart.timeout(const Duration(milliseconds: 250));
  }
  if (audio.state != 'running') return;
  final oscillator = audio.createOscillator();
  final gain = audio.createGain();
  final start = audio.currentTime;
  oscillator.frequency.value = frequency;
  gain.gain.setValueAtTime(0.09, start);
  gain.gain.exponentialRampToValueAtTime(0.001, start + 0.12);
  oscillator.connect(gain);
  gain.connect(audio.destination);
  oscillator.onended = ((Event _) {
    oscillator.disconnect();
    gain.disconnect();
  }).toJS;
  oscillator.start();
  oscillator.stop(start + 0.12);
}

void reloadBrowserWorkspace() => window.location.reload();

String? readBrowserPreference(String key) =>
    window.localStorage.getItem('skybee-m56-test:$key');

void writeBrowserPreference(String key, String value) =>
    window.localStorage.setItem('skybee-m56-test:$key', value);

Future<Uint8List?> pickBrowserFile(String accept, int limit) async {
  final input = HTMLInputElement()
    ..type = 'file'
    ..accept = accept;
  input.style.display = 'none';
  final picked = Completer<File?>();
  final changed = ((Event _) => picked.complete(input.files?.item(0))).toJS;
  final cancelled = ((Event _) => picked.complete(null)).toJS;
  input.addEventListener('change', changed);
  input.addEventListener('cancel', cancelled);
  document.body!.appendChild(input);
  try {
    input.click();
    final file = await picked.future;
    if (file == null) return null;
    if (file.size > limit) throw const FormatException('fileTooLarge');
    return (await file.arrayBuffer().toDart).toDart.asUint8List();
  } finally {
    input.removeEventListener('change', changed);
    input.removeEventListener('cancel', cancelled);
    input.remove();
  }
}

void downloadBrowserFile(String filename, String mime, Uint8List bytes) {
  final blob = Blob([bytes.toJS].toJS, BlobPropertyBag(type: mime));
  final url = URL.createObjectURL(blob);
  final link = HTMLAnchorElement()
    ..href = url
    ..download = filename;
  document.body!.appendChild(link);
  try {
    link.click();
  } finally {
    link.remove();
    // Browsers can open the blob asynchronously after click returns.
    Timer(const Duration(seconds: 30), () => URL.revokeObjectURL(url));
  }
}
