import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smoke2tuff/data/pack.dart';
import 'package:smoke2tuff/data/pack_repository.dart';
import 'package:smoke2tuff/data/shelf_stats.dart';
import 'package:smoke2tuff/data/storage/pack_storage.dart';
import 'package:smoke2tuff/features/account/account_screen.dart';
import 'package:smoke2tuff/features/pack_viewer/pack_box.dart';

Pack pack(String id, {String brand = 'Test', DateTime? added, int? starred}) =>
    Pack(
      id: id,
      brand: brand,
      size: PackSize.kingSize,
      addedAt: added ?? DateTime(2026, 1, 1),
      palette: const PackPalette(
        base: Color(0xFFF5F1EA),
        accent: Color(0xFFC8102E),
      ),
      favoritedAt: starred == null ? null : DateTime(2026, 2, starred),
    );

void main() {
  test('stats count the months and group the same brand together', () {
    final stats = ShelfStats.of([
      pack('1', brand: 'Winston', added: DateTime(2026, 12, 9)),
      pack('2', brand: 'winston ', added: DateTime(2026, 12, 1)),
      pack('3', brand: 'Chapman', added: DateTime(2026, 11, 3)),
      pack('4', brand: 'Camel', added: DateTime(2025, 12, 3)),
      pack('5', brand: 'Camel', added: DateTime(2026, 11, 8)),
    ], DateTime(2026, 12, 10));

    expect(stats.total, 5);
    expect(stats.thisMonth, 2);
    expect(stats.bestMonth, (year: 2026, month: 12, count: 2));
    expect(stats.since, DateTime(2025, 12, 3));
    expect(stats.brands, [
      (brand: 'Camel', count: 2),
      (brand: 'Winston', count: 2),
      (brand: 'Chapman', count: 1),
    ]);
  });

  test('an empty shelf has no best month', () {
    final stats = ShelfStats.of(const [], DateTime(2026, 12, 10));
    expect(stats.total, 0);
    expect(stats.bestMonth, isNull);
    expect(stats.brands, isEmpty);
  });

  test('a favorite is saved with the pack, and older packs still load', () {
    final saved = Pack.fromJson(pack('1', starred: 3).toJson());
    expect(saved.favoritedAt, DateTime(2026, 2, 3));
    expect(Pack.fromJson(pack('1').toJson()).isFavorite, isFalse);
    expect(
      Pack.fromJson(pack('1').toJson()..remove('favoritedAt')).isFavorite,
      isFalse,
    );
  });

  test('only four packs can be favorites', () async {
    final storage = MemoryPackStorage([for (var i = 0; i < 5; i++) pack('$i')]);
    final container = ProviderContainer(
      overrides: [packStorageProvider.overrideWithValue(storage)],
    );
    addTearDown(container.dispose);
    container.listen(favoritePacksProvider, (_, _) {});
    await pumpEventQueue();
    final shelf = container.read(collectionProvider.notifier);

    for (var i = 0; i < 4; i++) {
      expect(await shelf.setFavorite('$i', true), isTrue);
    }
    expect(await shelf.setFavorite('4', true), isFalse);
    expect(container.read(favoritePacksProvider), hasLength(4));

    expect(await shelf.setFavorite('0', false), isTrue);
    expect(await shelf.setFavorite('4', true), isTrue);
    expect(
      storage.packs.where((p) => p.isFavorite).map((p) => p.id),
      unorderedEquals(['1', '2', '3', '4']),
    );
  });

  for (var count = 1; count <= 4; count++) {
    testWidgets('$count favorites sit evenly around the middle', (
      tester,
    ) async {
      final packs = [
        for (var i = 0; i < count; i++) pack('$i', starred: i + 1),
      ];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            packStorageProvider.overrideWithValue(MemoryPackStorage(packs)),
          ],
          child: CupertinoApp(
            home: Center(
              child: SizedBox(width: 342, child: FavoritePacks(packs: packs)),
            ),
          ),
        ),
      );

      final middle = tester.getCenter(find.byType(FavoritePacks)).dx;
      final centers = [
        for (var i = 0; i < count; i++)
          tester.getCenter(find.byType(PackBox).at(i)).dx - middle,
      ];
      for (var i = 0; i < count; i++) {
        expect(centers[i], closeTo(-centers[count - 1 - i], 0.01));
        if (i > 0) expect(centers[i] - centers[i - 1], greaterThan(80));
      }
      if (count.isOdd) expect(centers[count ~/ 2], closeTo(0, 0.01));
    });
  }
}
