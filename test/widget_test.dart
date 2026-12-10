import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smoke2tuff/app.dart';
import 'package:smoke2tuff/data/account.dart';
import 'package:smoke2tuff/data/pack.dart';
import 'package:smoke2tuff/data/storage/pack_storage.dart';
import 'package:smoke2tuff/data/table_layout.dart';
import 'package:smoke2tuff/features/account/account_screen.dart';
import 'package:smoke2tuff/features/inventory/pack_table.dart';
import 'package:smoke2tuff/features/pack_viewer/pack_box.dart';
import 'package:smoke2tuff/features/pack_viewer/pack_face_view.dart';

Pack testPack(String id, String brand, DateTime addedAt, {String? country}) =>
    Pack(
      id: id,
      brand: brand,
      variant: 'Red',
      country: country,
      size: PackSize.kingSize,
      addedAt: addedAt,
      palette: const PackPalette(
        base: Color(0xFFF5F1EA),
        accent: Color(0xFFC8102E),
      ),
    );

final signedIn = currentUserProvider.overrideWith(
  (ref) => Stream.value(
    const AppUser(uid: 'u1', email: 'sam@example.com', name: 'Sam'),
  ),
);

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
  });

  tearDown(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher
        .clearAccessibilityFeaturesTestValue();
  });

  Future<void> pumpApp(
    WidgetTester tester,
    List<Pack> packs, {
    bool signedOut = false,
    TableLayoutStore? layouts,
  }) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          signedOut
              ? currentUserProvider.overrideWith((ref) => Stream.value(null))
              : signedIn,
          packStorageProvider.overrideWithValue(MemoryPackStorage(packs)),
          tableLayoutStoreProvider.overrideWithValue(
            layouts ?? MemoryTableLayoutStore(),
          ),
        ],
        child: const Smoke2TuffApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  final shelf = [
    testPack('a', 'OLDER', DateTime(2026, 1, 1), country: 'Norway'),
    testPack('b', 'NEWER', DateTime(2026, 6, 1), country: 'Germany'),
  ];

  testWidgets('signed out, the app asks to sign in', (tester) async {
    await pumpApp(tester, const [], signedOut: true);

    expect(find.text('SIGN IN'), findsOneWidget);
    expect(find.text('FORGOT?'), findsOneWidget);
    expect(find.byType(CupertinoTextField), findsNWidgets(2));

    await tester.tap(find.text('NEW? CREATE ACCOUNT'));
    await tester.pumpAndSettle();
    expect(find.text('CREATE ACCOUNT'), findsOneWidget);
    expect(find.text('FORGOT?'), findsNothing);
    expect(find.byType(CupertinoTextField), findsNWidgets(3));
  });

  testWidgets('the me tab shows the shelf and can sign out', (tester) async {
    await pumpApp(tester, shelf);

    await tester.tap(find.bySemanticsLabel('me'));
    await tester.pumpAndSettle();
    expect(find.text('Sam'), findsOneWidget);
    expect(find.text('collecting since jan 2026'), findsOneWidget);
    expect(find.text('packs on\nthe shelf'), findsOneWidget);
    expect(find.text('older'), findsOneWidget);
    expect(find.text('newer'), findsOneWidget);
    expect(find.text('tap the star on a pack to keep it here'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('settings'));
    await tester.pumpAndSettle();
    expect(find.text('sam@example.com'), findsOneWidget);
    expect(find.text('sign out'), findsOneWidget);
  });

  testWidgets('the star on a pack puts it on the me tab', (tester) async {
    await pumpApp(tester, shelf);

    await tester.tap(find.byType(PackBox).first);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('add to favorites'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('remove from favorites'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('back'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('me'));
    await tester.pumpAndSettle();
    expect(find.byType(FavoritePacks), findsOneWidget);
    expect(find.text('tap the star on a pack to keep it here'), findsNothing);

    await tester.ensureVisible(find.byType(FavoritePacks));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(FavoritePacks),
        matching: find.byType(PackBox),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('drag to rotate'), findsOneWidget);
    expect(find.bySemanticsLabel('remove from favorites'), findsOneWidget);
  });

  testWidgets('an empty shelf asks for the first pack', (tester) async {
    await pumpApp(tester, const []);

    expect(find.text('0 packs'), findsOneWidget);
    expect(find.text('your shelf is empty'), findsOneWidget);
    expect(find.byType(PackBox), findsNothing);
  });

  testWidgets('inventory shows the newest pack and opens it', (tester) async {
    await pumpApp(tester, shelf);

    expect(find.text('sorted by newest first'), findsOneWidget);
    expect(find.text('2 packs'), findsOneWidget);
    expect(find.text('red · germany'), findsOneWidget);

    await tester.tap(find.byType(PackBox).first);
    await tester.pumpAndSettle();

    expect(find.text('drag to rotate'), findsOneWidget);
    expect(find.text('Germany'), findsOneWidget);
  });

  testWidgets('view toggle switches to the table', (tester) async {
    await pumpApp(tester, shelf);
    expect(find.byType(PackTable), findsNothing);

    await tester.tap(find.bySemanticsLabel('table'));
    await tester.pumpAndSettle();

    expect(find.byType(PackTable), findsOneWidget);
    expect(find.text('shuffle the table'), findsOneWidget);
    expect(find.text('2 packs · drag to move'), findsOneWidget);
    expect(find.text('sorted by newest first'), findsNothing);

    await tester.tap(find.bySemanticsLabel('one at a time'));
    await tester.pumpAndSettle();
    expect(find.text('sorted by newest first'), findsOneWidget);
    expect(find.text('2 packs'), findsOneWidget);
  });

  testWidgets('the table is the same after closing the app', (tester) async {
    final phone = MemoryTableLayoutStore();
    Offset place(String id) => tester.getCenter(
      find.descendant(
        of: find.byType(PackTable),
        matching: find.byWidgetPredicate(
          (w) =>
              w is PackFaceView && w.pack.id == id && w.face == PackFace.front,
        ),
      ),
    );

    await pumpApp(tester, shelf, layouts: phone);
    await tester.tap(find.bySemanticsLabel('table'));
    await tester.pumpAndSettle();
    final start = place('b');
    await tester.timedDragFrom(
      start,
      Offset(start.dx < 195 ? 90 : -90, 60),
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();
    final left = {
      for (final id in ['a', 'b']) id: place(id),
    };
    expect((left['b']! - start).distance, greaterThan(40));

    await tester.pumpWidget(const SizedBox());
    await pumpApp(tester, shelf, layouts: phone);
    await tester.tap(find.bySemanticsLabel('table'));
    await tester.pumpAndSettle();
    for (final id in ['a', 'b']) {
      expect((place(id) - left[id]!).distance, lessThan(0.5));
    }
  });
}
