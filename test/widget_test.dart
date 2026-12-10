import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smoke2tuff/app.dart';
import 'package:smoke2tuff/core/theme.dart';
import 'package:smoke2tuff/data/account.dart';
import 'package:smoke2tuff/data/dark_mode.dart';
import 'package:smoke2tuff/data/pack.dart';
import 'package:smoke2tuff/data/storage/pack_storage.dart';
import 'package:smoke2tuff/data/table_layout.dart';
import 'package:smoke2tuff/features/account/account_screen.dart';
import 'package:smoke2tuff/features/pack_detail/pack_detail_screen.dart';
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

class FakeAccount implements Account {
  int signOuts = 0;

  @override
  Future<void> signOut() async => signOuts++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeDarkModeStore implements DarkModeStore {
  bool dark = false;

  @override
  Future<bool> load() async => dark;

  @override
  Future<void> save(bool dark) async => this.dark = dark;
}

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
    Account? account,
    DarkModeStore? darkMode,
    AppUser? user,
  }) async {
    final darkModes = darkMode ?? FakeDarkModeStore();
    final startsDark = await darkModes.load();
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          signedOut
              ? currentUserProvider.overrideWith((ref) => Stream.value(null))
              : user != null
              ? currentUserProvider.overrideWith((ref) => Stream.value(user))
              : signedIn,
          accountProvider.overrideWithValue(account ?? FakeAccount()),
          darkModeStoreProvider.overrideWithValue(darkModes),
          startsDarkProvider.overrideWithValue(startsDark),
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

  testWidgets('the profile tab shows the shelf', (tester) async {
    await pumpApp(tester, shelf);

    await tester.tap(find.bySemanticsLabel('profile'));
    await tester.pumpAndSettle();
    expect(find.text('Sam'), findsOneWidget);
    expect(find.text('collecting since jan 2026'), findsOneWidget);
    expect(find.text('packs on\nthe shelf'), findsOneWidget);
    expect(find.text('older'), findsOneWidget);
    expect(find.text('newer'), findsOneWidget);
    expect(find.text('tap the star on a pack to keep it here'), findsOneWidget);
  });

  testWidgets('the star on a pack puts it on the profile tab', (tester) async {
    await pumpApp(tester, shelf);

    await tester.tap(find.byType(PackBox).first);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('add to favorites'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('remove from favorites'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('back'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('profile'));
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

  AppPalette colorsOf(WidgetTester tester, Type page) =>
      tester.element(find.byType(page)).colors;

  testWidgets('without a name the profile page says Profile', (tester) async {
    await pumpApp(
      tester,
      shelf,
      user: const AppUser(uid: 'u1', email: 'sam@example.com'),
    );
    await tester.tap(find.bySemanticsLabel('profile'));
    await tester.pumpAndSettle();
    expect(find.text('Profile'), findsOneWidget);
  });

  testWidgets('dark mode switches every page and is remembered', (
    tester,
  ) async {
    final phone = FakeDarkModeStore();
    await pumpApp(tester, shelf, darkMode: phone);
    await tester.tap(find.bySemanticsLabel('profile'));
    await tester.pumpAndSettle();
    expect(colorsOf(tester, AccountScreen).isDark, isFalse);

    await tester.tap(find.bySemanticsLabel('menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('dark mode'));
    await tester.pumpAndSettle();
    expect(colorsOf(tester, AccountScreen).isDark, isTrue);
    expect(find.text('dark mode'), findsOneWidget);
    expect(phone.dark, isTrue);

    await tester.tapAt(const Offset(40, 700));
    await tester.pumpAndSettle();
    expect(find.text('dark mode'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await pumpApp(tester, shelf, darkMode: phone);
    await tester.tap(find.byType(PackBox).first);
    await tester.pumpAndSettle();
    expect(colorsOf(tester, PackDetailScreen).isDark, isTrue);
  });

  testWidgets('the sign in page keeps its paper look in dark mode', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const [],
      signedOut: true,
      darkMode: FakeDarkModeStore()..dark = true,
    );
    expect(tester.element(find.text('SIGN IN')).colors.isDark, isFalse);
  });

  testWidgets('signing out asks first', (tester) async {
    final account = FakeAccount();
    await pumpApp(tester, shelf, account: account);
    await tester.tap(find.bySemanticsLabel('profile'));
    await tester.pumpAndSettle();

    Future<void> choose(String answer) async {
      await tester.tap(find.bySemanticsLabel('menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('sign out'));
      await tester.pumpAndSettle();
      expect(find.text('sign out?'), findsOneWidget);
      await tester.tap(find.text(answer));
      await tester.pumpAndSettle();
      expect(find.text('sign out?'), findsNothing);
    }

    await choose('cancel');
    expect(account.signOuts, 0);
    await choose('sign out');
    expect(account.signOuts, 1);
  });

  testWidgets('deleting a pack asks first', (tester) async {
    await pumpApp(tester, shelf);
    await tester.tap(find.byType(PackBox).first);
    await tester.pumpAndSettle();

    Future<void> choose(String answer) async {
      await tester.tap(find.bySemanticsLabel('more'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('delete pack'));
      await tester.pumpAndSettle();
      expect(find.text('delete this pack?'), findsOneWidget);
      await tester.tap(find.text(answer));
      await tester.pumpAndSettle();
    }

    await choose('cancel');
    expect(find.byType(PackDetailScreen), findsOneWidget);
    await choose('delete');
    expect(find.byType(PackDetailScreen), findsNothing);
    expect(find.text('1 pack'), findsWidgets);
    expect(find.text('NEWER'), findsNothing);
  });
}
