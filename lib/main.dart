import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/storage/pack_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await openPackStorage();
  runApp(
    ProviderScope(
      overrides: [packStorageProvider.overrideWithValue(storage)],
      child: const Smoke2TuffApp(),
    ),
  );
}
