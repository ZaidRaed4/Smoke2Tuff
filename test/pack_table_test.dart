import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smoke2tuff/data/pack.dart';
import 'package:smoke2tuff/data/table_layout.dart';
import 'package:smoke2tuff/features/inventory/pack_table.dart';
import 'package:smoke2tuff/features/pack_viewer/pack_face_view.dart';

Pack testPack(String id) => Pack(
  id: id,
  brand: 'brand $id',
  size: PackSize.kingSize,
  addedAt: DateTime(2026),
  palette: const PackPalette(
    base: Color(0xFFF5F1EA),
    accent: Color(0xFFC8102E),
  ),
);

List<Pack> somePacks(int count) => [
  for (var i = 0; i < count; i++) testPack('$i'),
];

void main() {
  const table = Size(390, 690);
  final opened = <String>[];
  var saved = <PackSpot>[];

  setUp(() {
    opened.clear();
    saved = [];
  });

  Future<void> pumpTable(
    WidgetTester tester,
    List<Pack> packs, {
    int shuffles = 0,
    List<PackSpot> layout = const [],
  }) async {
    tester.view.physicalSize = table;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      CupertinoApp(
        home: PackTable(
          packs: packs,
          shuffles: shuffles,
          layout: layout,
          onLayout: (spots) => saved = spots,
          onOpen: (pack) => opened.add(pack.id),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder front(String id) => find.byWidgetPredicate(
    (w) => w is PackFaceView && w.pack.id == id && w.face == PackFace.front,
  );

  List<String> stacking(WidgetTester tester) => [
    for (final view in tester.widgetList<PackFaceView>(
      find.byWidgetPredicate(
        (w) => w is PackFaceView && w.face == PackFace.front,
      ),
    ))
      view.pack.id,
  ];

  testWidgets('every pack starts where it can be reached', (tester) async {
    for (final count in [1, 2, 5, 12, 40, 90]) {
      await tester.pumpWidget(const SizedBox());
      await pumpTable(tester, somePacks(count));
      expect(stacking(tester), hasLength(count));
      for (var i = 0; i < count; i++) {
        final center = tester.getCenter(front('$i'));
        expect((Offset.zero & table).contains(center), isTrue);
        expect(center.dy, lessThan(table.height - 100));
      }
    }
  });

  testWidgets('the newest pack starts on top', (tester) async {
    await pumpTable(tester, somePacks(6));
    expect(stacking(tester).last, '0');
  });

  testWidgets('a tap opens the pack under the finger', (tester) async {
    await pumpTable(tester, somePacks(12));
    await tester.tapAt(tester.getCenter(front('0')));
    expect(opened, ['0']);

    opened.clear();
    await tester.tapAt(const Offset(195, 688));
    expect(opened, isEmpty);
  });

  testWidgets('dragging moves one pack and brings it to the top', (
    tester,
  ) async {
    await pumpTable(tester, somePacks(2));
    final under = stacking(tester).first;
    final other = stacking(tester).last;
    final start = tester.getCenter(front(under));
    final still = tester.getCenter(front(other));
    final way = start.dx < table.width / 2 ? 1.0 : -1.0;

    final corner = start - Offset(way * 40, 0);
    await tester.timedDragFrom(
      corner,
      Offset(way * 70, 20),
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();

    expect(opened, isEmpty);
    expect(stacking(tester).last, under);
    expect((tester.getCenter(front(under)) - start).distance, greaterThan(40));
    expect(tester.getCenter(front(other)), still);
  });

  testWidgets('the pack first touched is the one that moves', (tester) async {
    await pumpTable(
      tester,
      somePacks(2),
      layout: const [
        (id: '1', x: 0.5, y: 0.0, angle: 0.0),
        (id: '0', x: 0.5, y: 1.0, angle: 0.0),
      ],
    );
    final start = tester.getCenter(front('0'));
    final other = tester.getCenter(front('1'));

    final finger = await tester.startGesture(start);
    await finger.moveTo(other);
    await tester.pump(const Duration(milliseconds: 100));
    await finger.moveTo(other + const Offset(0, 5));
    await tester.pump(const Duration(milliseconds: 500));
    await finger.up();
    await tester.pumpAndSettle();

    expect(tester.getCenter(front('1')), other);
    expect(
      (tester.getCenter(front('0')) - start).distance,
      greaterThan((other - start).distance * 0.8),
    );
  });

  testWidgets('a hard throw keeps the pack on the table', (tester) async {
    await pumpTable(tester, somePacks(1));
    for (final way in const [
      Offset(300, 0),
      Offset(-380, 0),
      Offset(0, -500),
      Offset(0, 600),
    ]) {
      await tester.flingFrom(tester.getCenter(front('0')), way, 6000);
      await tester.pumpAndSettle();
      final center = tester.getCenter(front('0'));
      expect((Offset.zero & table).contains(center), isTrue);
      expect(center.dy, lessThan(table.height - 100));
    }
  });

  testWidgets('shuffling moves the packs and keeps them all', (tester) async {
    final packs = somePacks(9);
    await pumpTable(tester, packs);
    final before = [for (final p in packs) tester.getCenter(front(p.id))];

    await pumpTable(tester, packs, shuffles: 1);
    final after = [for (final p in packs) tester.getCenter(front(p.id))];

    expect(stacking(tester).toSet(), hasLength(9));
    expect(after, isNot(before));
  });

  testWidgets('packs can be added and deleted', (tester) async {
    await pumpTable(tester, somePacks(3));
    await pumpTable(tester, [testPack('new'), ...somePacks(3)]);
    expect(stacking(tester).last, 'new');

    await pumpTable(tester, [testPack('new'), testPack('2')]);
    expect(stacking(tester).toSet(), {'new', '2'});
  });

  testWidgets('a saved table comes back with the same order and places', (
    tester,
  ) async {
    final packs = somePacks(9);
    await pumpTable(tester, packs);
    await pumpTable(tester, packs, shuffles: 1);
    final order = stacking(tester);
    final places = [for (final p in packs) tester.getCenter(front(p.id))];

    await tester.pumpWidget(const SizedBox());
    await pumpTable(tester, packs, layout: decodeSpots(encodeSpots(saved)));
    expect(stacking(tester), order);
    for (final (i, pack) in packs.indexed) {
      final now = tester.getCenter(front(pack.id));
      expect((now - places[i]).distance, lessThan(0.5));
    }
  });

  testWidgets('a pack scanned later lands on top of a saved table', (
    tester,
  ) async {
    const layout = [
      (id: '1', x: 0.1, y: 0.1, angle: 0.2),
      (id: '0', x: 0.9, y: 0.9, angle: -0.2),
    ];
    await pumpTable(tester, [testPack('new'), ...somePacks(2)], layout: layout);
    expect(stacking(tester), ['1', '0', 'new']);
    expect(tester.getCenter(front('1')).dx, lessThan(table.width / 2));
    expect(tester.getCenter(front('0')).dx, greaterThan(table.width / 2));
  });

  testWidgets('a deleted pack is forgotten', (tester) async {
    await pumpTable(tester, somePacks(3));
    await pumpTable(tester, somePacks(3), shuffles: 1);
    expect({for (final spot in saved) spot.id}, {'0', '1', '2'});

    await pumpTable(tester, somePacks(2), shuffles: 1);
    expect({for (final spot in saved) spot.id}, {'0', '1'});
  });

  test('unreadable entries in a saved table are skipped', () {
    expect(decodeSpots('[["a",0.5,1,0],["b",null,1,0],7,["c"]]'), [
      (id: 'a', x: 0.5, y: 1.0, angle: 0.0),
    ]);
  });
}
