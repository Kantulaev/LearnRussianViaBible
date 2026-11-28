import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// 100% Pure-Dart generator creating crisp warm Human Design PNG icons
/// (`favicon.png`, `apple-touch-icon.png`, PWA `Icon-*.png`, and
/// `og-preview.png` 1200x630) with zero external image libraries or Python.
void main() {
  Directory('web/icons').createSync(recursive: true);

  _writePng('web/favicon.png', _renderIcon(64, maskable: false));
  _writePng('web/apple-touch-icon.png', _renderIcon(180, maskable: false));
  _writePng('web/icons/Icon-192.png', _renderIcon(192, maskable: false));
  _writePng('web/icons/Icon-512.png', _renderIcon(512, maskable: false));
  _writePng('web/icons/Icon-maskable-192.png', _renderIcon(192, maskable: true));
  _writePng('web/icons/Icon-maskable-512.png', _renderIcon(512, maskable: true));
  _writePng('web/og-preview.png', _renderOgPreview(1200, 630));

  stdout.writeln('Generated all Warm Human Design web icons & og-preview.png cleanly.');
}

class _RgbaCanvas {
  _RgbaCanvas(this.width, this.height) : pixels = Uint8List(width * height * 4);

  final int width;
  final int height;
  final Uint8List pixels;

  void blendPixel(int x, int y, int r, int g, int b, double alpha) {
    if (x < 0 || x >= width || y < 0 || y >= height || alpha <= 0) return;
    final i = (y * width + x) * 4;
    final a = alpha.clamp(0.0, 1.0);
    final inv = 1.0 - a;
    pixels[i] = (pixels[i] * inv + r * a).round().clamp(0, 255);
    pixels[i + 1] = (pixels[i + 1] * inv + g * a).round().clamp(0, 255);
    pixels[i + 2] = (pixels[i + 2] * inv + b * a).round().clamp(0, 255);
    pixels[i + 3] = math.max(pixels[i + 3], (a * 255).round().clamp(0, 255));
  }

  void setPixel(int x, int y, int r, int g, int b, int a) {
    if (x < 0 || x >= width || y < 0 || y >= height) return;
    final i = (y * width + x) * 4;
    pixels[i] = r;
    pixels[i + 1] = g;
    pixels[i + 2] = b;
    pixels[i + 3] = a;
  }
}

_RgbaCanvas _renderIcon(int size, {required bool maskable}) {
  final c = _RgbaCanvas(size, size);
  final radius = maskable ? 0.0 : size * 0.24;

  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      // Rounded-rect SDF for warm honey-amber badge
      if (!maskable && !_insideRoundedRect(x + 0.5, y + 0.5, size.toDouble(), size.toDouble(), radius)) {
        continue;
      }
      final t = (x + y) / (2.0 * size);
      final r = (232 + (217 - 232) * t).round();
      final g = (155 + (130 - 155) * t).round();
      final b = (72 + (43 - 72) * t).round();
      c.setPixel(x, y, r, g, b, 255);
    }
  }

  _drawOpenBookEmblem(c, size / 2, size / 2, size * (maskable ? 0.54 : 0.64));
  return c;
}

_RgbaCanvas _renderOgPreview(int w, int h) {
  final c = _RgbaCanvas(w, h);
  for (var y = 0; y < h; y++) {
    final ty = y / h;
    final r = (255 + (245 - 255) * ty).round();
    final g = (253 + (237 - 253) * ty).round();
    final b = (249 + (226 - 249) * ty).round();
    for (var x = 0; x < w; x++) {
      c.setPixel(x, y, r, g, b, 255);
    }
  }

  // Soft warm honey sun glow in center
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final dx = x - w / 2;
      final dy = y - h / 2;
      final dist = math.sqrt(dx * dx + dy * dy);
      if (dist < 280) {
        final glow = (1.0 - dist / 280) * 0.22;
        c.blendPixel(x, y, 217, 130, 43, glow);
      }
    }
  }

  // Centered warm honey-amber emblem card
  final badgeSize = 240.0;
  final bx = (w - badgeSize) / 2;
  final by = (h - badgeSize) / 2;
  for (var y = by.floor(); y < (by + badgeSize).ceil(); y++) {
    for (var x = bx.floor(); x < (bx + badgeSize).ceil(); x++) {
      if (_insideRoundedRect(x - bx, y - by, badgeSize, badgeSize, 58)) {
        final t = ((x - bx) + (y - by)) / (2 * badgeSize);
        c.blendPixel(
          x,
          y,
          (232 + (217 - 232) * t).round(),
          (155 + (130 - 155) * t).round(),
          (72 + (43 - 72) * t).round(),
          1.0,
        );
      }
    }
  }
  _drawOpenBookEmblem(c, w / 2, h / 2, 165);
  return c;
}

void _drawOpenBookEmblem(_RgbaCanvas c, double cx, double cy, double scale) {
  // Two cream pages (#FFFBF4)
  final halfW = scale * 0.44;
  final pageTop = cy - scale * 0.08;
  final pageBot = cy + scale * 0.34;
  for (var y = (pageTop - scale * 0.14).floor(); y <= (pageBot + 6).ceil(); y++) {
    for (var x = (cx - halfW).floor(); x <= (cx + halfW).ceil(); x++) {
      final dx = (x - cx).abs();
      if (dx < scale * 0.03) continue; // central spine gap
      final u = dx / halfW; // 0..1 from center outward
      final curveTop = pageTop - math.sin(u * math.pi) * scale * 0.09;
      final curveBot = pageBot - math.sin(u * math.pi) * scale * 0.07;
      if (y >= curveTop && y <= curveBot) {
        c.blendPixel(x, y, 255, 251, 244, 0.98);
      }
    }
  }

  // Three warm morning sunbeams above book
  const angles = [-math.pi * 0.72, -math.pi * 0.5, -math.pi * 0.28];
  final originY = cy - scale * 0.12;
  for (final a in angles) {
    for (var r = scale * 0.16; r <= scale * 0.34; r += 0.6) {
      final px = cx + math.cos(a) * r;
      final py = originY + math.sin(a) * r;
      _fillCircle(c, px, py, scale * 0.035, 255, 248, 236, 0.92);
    }
  }

  // Olive-emerald bookmark ribbon
  for (var y = (pageBot - 2).round(); y <= (pageBot + scale * 0.14).round(); y++) {
    for (var x = (cx - scale * 0.04).round(); x <= (cx + scale * 0.04).round(); x++) {
      c.blendPixel(x, y, 47, 143, 107, 1.0);
    }
  }
}

void _fillCircle(
  _RgbaCanvas c,
  double cx,
  double cy,
  double radius,
  int r,
  int g,
  int b,
  double alpha,
) {
  final r2 = radius * radius;
  for (var y = (cy - radius - 1).floor(); y <= (cy + radius + 1).ceil(); y++) {
    for (var x = (cx - radius - 1).floor(); x <= (cx + radius + 1).ceil(); x++) {
      final dx = x + 0.5 - cx;
      final dy = y + 0.5 - cy;
      if (dx * dx + dy * dy <= r2) {
        c.blendPixel(x, y, r, g, b, alpha);
      }
    }
  }
}

bool _insideRoundedRect(double x, double y, double w, double h, double r) {
  if (x < 0 || y < 0 || x > w || y > h) return false;
  if (r <= 0) return true;
  final rx = x < r ? r : (x > w - r ? w - r : x);
  final ry = y < r ? r : (y > h - r ? h - r : y);
  final dx = x - rx;
  final dy = y - ry;
  return dx * dx + dy * dy <= r * r;
}

void _writePng(String path, _RgbaCanvas canvas) {
  final rawRows = BytesBuilder(copy: false);
  final rowStride = canvas.width * 4;
  for (var y = 0; y < canvas.height; y++) {
    rawRows.addByte(0); // filter type 0 (None)
    final start = y * rowStride;
    rawRows.add(canvas.pixels.sublist(start, start + rowStride));
  }
  final compressed = zlib.encode(rawRows.toBytes());

  final out = BytesBuilder(copy: false);
  out.add(const [137, 80, 78, 71, 13, 10, 26, 10]); // PNG signature

  void addChunk(String type, List<int> data) {
    final len = ByteData(4)..setUint32(0, data.length);
    out.add(len.buffer.asUint8List());
    final body = BytesBuilder(copy: false)
      ..add(type.codeUnits)
      ..add(data);
    final bodyBytes = body.toBytes();
    out.add(bodyBytes);
    final crc = ByteData(4)..setUint32(0, _crc32(bodyBytes));
    out.add(crc.buffer.asUint8List());
  }

  final ihdr = ByteData(13)
    ..setUint32(0, canvas.width)
    ..setUint32(4, canvas.height)
    ..setUint8(8, 8) // bit depth
    ..setUint8(9, 6) // RGBA
    ..setUint8(10, 0)
    ..setUint8(11, 0)
    ..setUint8(12, 0);
  addChunk('IHDR', ihdr.buffer.asUint8List());
  addChunk('IDAT', compressed);
  addChunk('IEND', const []);

  File(path).writeAsBytesSync(out.toBytes());
}

int _crc32(List<int> bytes) {
  var crc = 0xFFFFFFFF;
  for (final b in bytes) {
    crc ^= b;
    for (var k = 0; k < 8; k++) {
      crc = (crc & 1) != 0 ? (crc >>> 1) ^ 0xEDB88320 : (crc >>> 1);
    }
  }
  return (~crc) & 0xFFFFFFFF;
}
