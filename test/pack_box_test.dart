import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smoke2tuff/data/pack.dart';
import 'package:smoke2tuff/data/storage/pack_storage.dart';
import 'package:smoke2tuff/features/pack_viewer/pack_box.dart';
import 'package:smoke2tuff/features/pack_viewer/pack_face_view.dart';

double signedArea(List<Offset> points) {
  var sum = 0.0;
  for (var i = 0; i < points.length; i++) {
    final a = points[i];
    final b = points[(i + 1) % points.length];
    sum += a.dx * b.dy - b.dx * a.dy;
  }
  return sum / 2;
}

double outlineArea(List<Offset> points) {
  final sorted = [
    ...points,
  ]..sort((a, b) => a.dx == b.dx ? a.dy.compareTo(b.dy) : a.dx.compareTo(b.dx));
  List<Offset> half(Iterable<Offset> input) {
    final chain = <Offset>[];
    for (final p in input) {
      while (chain.length > 1 &&
          signedArea([chain[chain.length - 2], chain.last, p]) <= 0) {
        chain.removeLast();
      }
      chain.add(p);
    }
    return chain..removeLast();
  }

  return signedArea([...half(sorted), ...half(sorted.reversed)]).abs();
}

void main() {
  for (final size in PackSize.values) {
    testWidgets('${size.label}: no side shows through another at any angle', (
      tester,
    ) async {
      final pack = Pack(
        id: 'p1',
        brand: 'Test',
        size: size,
        addedAt: DateTime(2026),
        palette: const PackPalette(
          base: Color(0xFFF5F1EA),
          accent: Color(0xFFC8102E),
        ),
      );

      for (final height in [140.0, 300.0]) {
        for (var pitch = -1.3; pitch <= 1.3; pitch += 0.13) {
          for (var yaw = -math.pi; yaw < math.pi; yaw += math.pi / 18) {
            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  packStorageProvider.overrideWithValue(
                    MemoryPackStorage([pack]),
                  ),
                ],
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Center(
                    child: PackBox(
                      pack: pack,
                      height: height,
                      pitch: pitch,
                      yaw: yaw,
                    ),
                  ),
                ),
              ),
            );

            final at = 'height $height, pitch $pitch, yaw $yaw';
            final corners = <Offset>[];
            var sides = 0.0;
            for (final element in find.byType(PackFaceView).evaluate()) {
              final box = element.renderObject! as RenderBox;
              final quad = [
                for (final corner in [
                  Offset.zero,
                  Offset(box.size.width, 0),
                  Offset(box.size.width, box.size.height),
                  Offset(0, box.size.height),
                ])
                  box.localToGlobal(corner),
              ];
              final face = (element.widget as PackFaceView).face;
              final area = signedArea(quad);
              expect(area, greaterThan(-1), reason: '$face is hidden at $at');
              sides += area;
              corners.addAll(quad);
            }
            final outline = outlineArea(corners);
            expect(
              sides / outline,
              closeTo(1, 0.04),
              reason: 'sides overlap or leave a gap at $at',
            );
          }
        }
      }
    });
  }
}
