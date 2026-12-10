import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:smoke2tuff/data/account.dart';
import 'package:smoke2tuff/data/pack.dart';
import 'package:smoke2tuff/data/pack_repository.dart';
import 'package:smoke2tuff/app.dart';
import 'package:smoke2tuff/core/glass.dart';
import 'package:smoke2tuff/data/storage/pack_storage.dart';
import 'package:smoke2tuff/features/capture/camera_stage.dart';
import 'package:smoke2tuff/features/capture/capture_screen.dart';
import 'package:smoke2tuff/features/capture/photo_processing.dart';

img.Image testFront(int w, int h) {
  final face = img.Image(width: w, height: h);
  img.fill(face, color: img.ColorRgb8(245, 245, 240));
  img.fillRect(
    face,
    x1: 0,
    y1: 0,
    x2: w - 1,
    y2: (h * 0.22).round(),
    color: img.ColorRgb8(200, 16, 46),
  );
  img.fillRect(
    face,
    x1: (w * 0.25).round(),
    y1: (h * 0.45).round(),
    x2: (w * 0.75).round(),
    y2: (h * 0.65).round(),
    color: img.ColorRgb8(20, 20, 20),
  );
  return face;
}

img.Image photoOf(img.Image face, List<Offset> quad, int w, int h) {
  final photo = img.Image(width: w, height: h);
  img.fill(photo, color: img.ColorRgb8(90, 95, 100));
  final m = homography(
    from: [
      for (final p in quad) ...[p.dx, p.dy],
    ],
    to: [
      0,
      0,
      face.width.toDouble(),
      0,
      face.width.toDouble(),
      face.height.toDouble(),
      0,
      face.height.toDouble(),
    ],
  );
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final d = m[6] * x + m[7] * y + 1;
      final u = (m[0] * x + m[1] * y + m[2]) / d;
      final v = (m[3] * x + m[4] * y + m[5]) / d;
      if (u < 0 || v < 0 || u >= face.width || v >= face.height) continue;
      final p = face.getPixel(u.toInt(), v.toInt());
      photo.setPixelRgb(x, y, p.r, p.g, p.b);
    }
  }
  return photo;
}

final signedIn = currentUserProvider.overrideWith(
  (ref) => Stream.value(const AppUser(uid: 'u1', email: 'sam@example.com')),
);

void main() {
  test('homography maps each corner onto its partner', () {
    const from = <double>[0, 0, 100, 0, 100, 160, 0, 160];
    const to = <double>[12, 30, 140, 22, 150, 210, 5, 190];
    final m = homography(from: from, to: to);
    for (var i = 0; i < 4; i++) {
      final x = from[2 * i], y = from[2 * i + 1];
      final d = m[6] * x + m[7] * y + 1;
      expect((m[0] * x + m[1] * y + m[2]) / d, closeTo(to[2 * i], 1e-6));
      expect((m[3] * x + m[4] * y + m[5]) / d, closeTo(to[2 * i + 1], 1e-6));
    }
  });

  test('a front shot at an angle comes back flat and upright', () async {
    final face = testFront(550, 880);
    const quad = [
      Offset(260, 210),
      Offset(760, 260),
      Offset(720, 1120),
      Offset(220, 1050),
    ];
    final photoJpeg = img.encodeJpg(photoOf(face, quad, 1000, 1300));

    final photo = await preparePhoto(photoJpeg);
    expect((photo.width, photo.height), (1000, 1300));

    final flat = img.decodeImage(
      await straightenFace(
        photo: photo,
        corners: quad,
        size: PackSize.kingSize,
        face: PackFace.front,
      ),
    )!;
    expect((flat.width, flat.height), (550, 880));

    void expectColor(double fx, double fy, List<int> rgb) {
      final p = flat.getPixel((fx * 550).round(), (fy * 880).round());
      expect(
        [p.r.toInt(), p.g.toInt(), p.b.toInt()],
        [for (final c in rgb) inInclusiveRange(c - 30, c + 30)],
        reason: 'at ($fx, $fy)',
      );
    }

    expectColor(0.5, 0.1, [200, 16, 46]);
    expectColor(0.1, 0.9, [245, 245, 240]);
    expectColor(0.5, 0.55, [20, 20, 20]);
    expectColor(0.05, 0.4, [245, 245, 240]);
    expectColor(0.95, 0.4, [245, 245, 240]);

    final palette = await paletteFromFaces({
      PackFace.front: img.encodeJpg(flat),
    });
    expect(palette.accent.r * 255, closeTo(200, 30));
  });

  test('packs survive a save and load as JSON', () {
    final pack = Pack(
      id: 'p1',
      brand: 'TEST',
      variant: 'Red',
      country: 'Jordan',
      year: 2024,
      notes: 'note',
      tags: const ['a'],
      size: PackSize.slim,
      addedAt: DateTime(2026, 12, 9, 10, 30),
      palette: const PackPalette(
        base: Color(0xFF112233),
        accent: Color(0xFF445566),
      ),
      faceImages: const {PackFace.front: 'p1/front'},
    );
    final back = Pack.fromJson(pack.toJson());
    expect(back.toJson(), pack.toJson());
    expect(back.faceImages[PackFace.front], 'p1/front');
  });

  test('added packs are saved and removed again', () async {
    final storage = MemoryPackStorage();
    final container = ProviderContainer(
      overrides: [packStorageProvider.overrideWithValue(storage)],
    );
    addTearDown(container.dispose);

    expect(container.read(collectionProvider), isEmpty);

    final key = await storage.writeFace(
      'p1',
      PackFace.front,
      Uint8List.fromList(img.encodeJpg(testFront(10, 16))),
    );
    final pack = Pack(
      id: 'p1',
      brand: 'MINE',
      size: PackSize.kingSize,
      addedAt: DateTime(2026, 12, 9),
      palette: const PackPalette(
        base: Color(0xFFFFFFFF),
        accent: Color(0xFFFF0000),
      ),
      faceImages: {PackFace.front: key},
    );
    await container.read(collectionProvider.notifier).add(pack);

    expect(container.read(sortedPacksProvider).map((p) => p.brand), ['MINE']);
    expect(storage.packs.single.id, 'p1');

    await container.read(collectionProvider.notifier).remove(pack);
    expect(container.read(collectionProvider), isEmpty);
    expect(storage.packs, isEmpty);
  });

  testWidgets('capture starts on the front, with sizes to pick', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const ProviderScope(child: CupertinoApp(home: CaptureFlow())),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();

    expect(find.text('front'), findsOneWidget);
    expect(find.text('1/6'), findsOneWidget);
    expect(find.text(captureHints[PackFace.front]!), findsOneWidget);
    expect(find.textContaining('no camera here'), findsOneWidget);
    expect(find.text('king size'), findsOneWidget);
    expect(find.text('skip'), findsNothing);

    for (final label in ['close', 'choose from library']) {
      final icon = tester.widget<Icon>(
        find.descendant(
          of: find.byWidgetPredicate(
            (w) => w is GlassIconButton && w.label == label,
          ),
          matching: find.byType(Icon),
        ),
      );
      expect(icon.color, const Color(0xFFFFFFFF), reason: label);
    }

    await tester.tap(find.text('slim'));
    await tester.pump();
    expect(find.bySemanticsLabel('left side'), findsOneWidget);
  });

  testWidgets('a photographed front becomes a pack on the shelf', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final guide = guideRect(
      const Size(1080, 1440),
      PackSize.kingSize,
      PackFace.front,
    );
    final photo = img.Image(width: 1080, height: 1440);
    img.fill(photo, color: img.ColorRgb8(150, 120, 90));
    img.compositeImage(
      photo,
      testFront(guide.width.round(), guide.height.round()),
      dstX: guide.left.round(),
      dstY: guide.top.round(),
    );

    final storage = MemoryPackStorage();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [signedIn, packStorageProvider.overrideWithValue(storage)],
        child: const Smoke2TuffApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('add'));
    await tester.pumpAndSettle();

    Future<void> settle() async {
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
    }

    tester
        .widget<CameraStage>(find.byType(CameraStage))
        .onShot(Shot(img.encodeJpg(photo)));
    await settle();
    expect(find.text("drag the corners onto the pack's edges"), findsOneWidget);

    await tester.tap(find.text('use photo'));
    await settle();
    expect(find.text('back'), findsOneWidget);
    expect(find.text('2/6'), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text('skip'));
      await tester.pumpAndSettle();
    }

    expect(find.text('details'), findsOneWidget);
    await tester.enterText(find.byType(CupertinoTextField).first, 'HARBOR');
    await tester.pump();
    await tester.tap(find.text('save to shelf'));
    await settle();

    expect(find.text('1 pack'), findsOneWidget);
    expect(find.text('HARBOR'), findsWidgets);
    final saved = storage.packs.single;
    expect(saved.faceImages.keys, [PackFace.front]);
    expect(saved.palette.accent.r * 255, closeTo(200, 40));
  });
}
