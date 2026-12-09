import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smoke2tuff/app.dart';
import 'package:smoke2tuff/data/pack.dart';
import 'package:smoke2tuff/data/storage/pack_storage.dart';
import 'package:smoke2tuff/features/inventory/pack_crate.dart';
import 'package:smoke2tuff/features/pack_viewer/pack_box.dart';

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

  Future<void> pumpApp(WidgetTester tester, List<Pack> packs) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          packStorageProvider.overrideWithValue(MemoryPackStorage(packs)),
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

  testWidgets('view toggle switches to the crate', (tester) async {
    await pumpApp(tester, shelf);

    await tester.tap(find.byIcon(CupertinoIcons.square_stack));
    await tester.pumpAndSettle();

    final crate = tester.widget<IgnorePointer>(
      find
          .ancestor(
            of: find.byType(PackCrate),
            matching: find.byType(IgnorePointer),
          )
          .first,
    );
    expect(crate.ignoring, isFalse);
  });
}
