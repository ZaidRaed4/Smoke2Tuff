import 'dart:ui' show Color, Offset;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import '../../data/pack.dart';

const maxFaceBytes = 700000;
const facePixelsPerMm = 10.0;

class PreparedPhoto {
  const PreparedPhoto(this.jpeg, this.width, this.height);

  final Uint8List jpeg;
  final int width;
  final int height;
}

Future<PreparedPhoto> preparePhoto(Uint8List raw) => compute(_prepare, raw);

PreparedPhoto _prepare(Uint8List raw) {
  final decoded = img.decodeImage(raw);
  if (decoded == null) throw const FormatException('Not an image');
  var image = img.bakeOrientation(decoded);
  const maxSide = 2200;
  if (image.width > maxSide || image.height > maxSide) {
    image = image.width >= image.height
        ? img.copyResize(image, width: maxSide)
        : img.copyResize(image, height: maxSide);
  }
  return PreparedPhoto(
    img.encodeJpg(image, quality: 92),
    image.width,
    image.height,
  );
}

Future<Uint8List> straightenFace({
  required PreparedPhoto photo,
  required List<Offset> corners,
  required PackSize size,
  required PackFace face,
}) {
  final mm = size.faceMm(face);
  return compute(
    _straighten,
    _StraightenJob(
      photo.jpeg,
      [
        for (final c in corners) ...[c.dx, c.dy],
      ],
      (mm.width * facePixelsPerMm).round(),
      (mm.height * facePixelsPerMm).round(),
    ),
  );
}

class _StraightenJob {
  const _StraightenJob(this.jpeg, this.corners, this.width, this.height);

  final Uint8List jpeg;
  final List<double> corners;
  final int width;
  final int height;
}

Uint8List _straighten(_StraightenJob job) {
  final src = img.decodeImage(job.jpeg)!;
  final w = job.width.toDouble();
  final h = job.height.toDouble();
  final c = job.corners;
  final m = homography(
    from: [0, 0, w, 0, w, h, 0, h],
    to: [c[0], c[1], c[2], c[3], c[4], c[5], c[6], c[7]],
  );

  final out = img.Image(width: job.width, height: job.height);
  for (var y = 0; y < job.height; y++) {
    final v = y + 0.5;
    for (var x = 0; x < job.width; x++) {
      final u = x + 0.5;
      final d = m[6] * u + m[7] * v + 1;
      final sx = (m[0] * u + m[1] * v + m[2]) / d - 0.5;
      final sy = (m[3] * u + m[4] * v + m[5]) / d - 0.5;
      final p = src.getPixelLinear(
        sx.clamp(0, src.width - 1),
        sy.clamp(0, src.height - 1),
      );
      out.setPixelRgb(x, y, p.r, p.g, p.b);
    }
  }
  var quality = 88;
  var jpeg = img.encodeJpg(out, quality: quality);
  while (jpeg.length > maxFaceBytes && quality > 40) {
    quality -= 12;
    jpeg = img.encodeJpg(out, quality: quality);
  }
  return jpeg;
}

@visibleForTesting
List<double> homography({
  required List<double> from,
  required List<double> to,
}) {
  final a = List.generate(8, (_) => List<double>.filled(9, 0));
  for (var i = 0; i < 4; i++) {
    final x = from[2 * i], y = from[2 * i + 1];
    final X = to[2 * i], Y = to[2 * i + 1];
    a[2 * i].setAll(0, [x, y, 1, 0, 0, 0, -x * X, -y * X, X]);
    a[2 * i + 1].setAll(0, [0, 0, 0, x, y, 1, -x * Y, -y * Y, Y]);
  }
  for (var col = 0; col < 8; col++) {
    var pivot = col;
    for (var r = col + 1; r < 8; r++) {
      if (a[r][col].abs() > a[pivot][col].abs()) pivot = r;
    }
    final tmp = a[col];
    a[col] = a[pivot];
    a[pivot] = tmp;
    final p = a[col][col];
    if (p.abs() < 1e-12) throw StateError('Corners are degenerate');
    for (var k = col; k < 9; k++) {
      a[col][k] /= p;
    }
    for (var r = 0; r < 8; r++) {
      if (r == col) continue;
      final f = a[r][col];
      if (f == 0) continue;
      for (var k = col; k < 9; k++) {
        a[r][k] -= f * a[col][k];
      }
    }
  }
  return [for (var r = 0; r < 8; r++) a[r][8]];
}

Future<PackPalette> paletteFromFaces(Map<PackFace, Uint8List> faces) async {
  final front = faces[PackFace.front];
  if (front == null) return blankPalette;
  final colors = await compute(_averages, (front, faces[PackFace.top]));
  return PackPalette(base: Color(colors.$1), accent: Color(colors.$2));
}

const blankPalette = PackPalette(
  base: Color(0xFFE8E8E5),
  accent: Color(0xFFBDBDBA),
);

(int, int) _averages((Uint8List, Uint8List?) faces) {
  final front = img.decodeImage(faces.$1)!;
  final top = faces.$2 == null ? null : img.decodeImage(faces.$2!);
  final lid =
      top ??
      img.copyCrop(
        front,
        x: 0,
        y: 0,
        width: front.width,
        height: (front.height * 0.2).round(),
      );
  return (_average(front), _average(lid));
}

int _average(img.Image image) {
  final small = img.copyResize(image, width: 24);
  var r = 0.0, g = 0.0, b = 0.0;
  for (final p in small) {
    r += p.r;
    g += p.g;
    b += p.b;
  }
  final n = small.width * small.height;
  return 0xFF000000 |
      ((r / n).round() << 16) |
      ((g / n).round() << 8) |
      (b / n).round();
}
