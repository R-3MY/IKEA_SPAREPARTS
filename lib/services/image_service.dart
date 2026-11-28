import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Handles image transformations for part thumbnails.
class ImageService {
  const ImageService();

  /// Adds a white margin and rounded corners to encoded image [bytes].
  /// Returns `null` if [bytes] cannot be decoded.
  Uint8List? addRoundedWhitePadding(Uint8List bytes) {
    final src = img.decodeImage(bytes);
    if (src == null) return null;

    final pad = math.max(12, (math.max(src.width, src.height) * 0.1).round());
    final outW = src.width + pad * 2;
    final outH = src.height + pad * 2;
    final radius = math.max(12, (math.min(outW, outH) * 0.08).round());

    final canvas = img.Image(width: outW, height: outH, numChannels: 4);
    img.fill(canvas, color: img.ColorRgba8(255, 255, 255, 255));
    img.compositeImage(canvas, src, dstX: pad, dstY: pad);

    final r2 = radius * radius;
    for (var y = 0; y < outH; y++) {
      for (var x = 0; x < outW; x++) {
        final dx = x < radius
            ? radius - x
            : (x >= outW - radius ? x - (outW - radius - 1) : 0);
        final dy = y < radius
            ? radius - y
            : (y >= outH - radius ? y - (outH - radius - 1) : 0);
        if (dx > 0 && dy > 0 && (dx * dx + dy * dy) > r2) {
          canvas.setPixelRgba(x, y, 0, 0, 0, 0);
        }
      }
    }

    return Uint8List.fromList(img.encodePng(canvas));
  }
}
