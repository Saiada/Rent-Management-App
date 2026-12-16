import 'dart:typed_data';
import 'dart:ui' as ui;

// NEW UPDATE (Final Sync & Image Compression - Spark <= 750 KB across Web & Mobile)
class ImageCompressor {
  static const int defaultMaxBytes = 700 * 1024;

  /// Compresses [input] to fit within [maxBytes] (Firestore Spark Blob cap).
  /// Returns [input] unchanged if it already fits within [maxBytes].
  /// On Flutter Web (where `image_picker_web` ignores `imageQuality`/`maxWidth`)
  /// and large Android PNG screenshots, progressively scales down via `dart:ui`.
  static Future<Uint8List> compressToLimit(
    Uint8List input, {
    int maxBytes = defaultMaxBytes,
  }) async {
    if (input.isEmpty || input.length <= maxBytes) {
      return input;
    }

    var best = input;
    for (final width in const [960, 720, 560, 420, 320, 240]) {
      try {
        final codec = await ui.instantiateImageCodec(
          input,
          targetWidth: width,
        );
        final frame = await codec.getNextFrame();
        final byteData =
            await frame.image.toByteData(format: ui.ImageByteFormat.png);
        frame.image.dispose();
        codec.dispose();
        if (byteData != null) {
          final candidate = byteData.buffer.asUint8List();
          if (candidate.isNotEmpty && candidate.length < best.length) {
            best = candidate;
          }
          if (best.length <= maxBytes) {
            return best;
          }
        }
      } catch (_) {
        // Fallback to next smaller target width or original bytes.
      }
    }
    return best;
  }
}
