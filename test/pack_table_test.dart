import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smoke2tuff/data/pack.dart';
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

  setUp(opened.clear);

  Future<void> pumpTable(
    WidgetTester tester,
    List<Pack> packs, {
    int shuffles = 0,
  }) async {
    tester.view.physicalSize = table;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      CupertinoApp(
        home: PackTable(
          packs: packs,
          shuffles: shuffles,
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
}
