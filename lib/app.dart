import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router.dart';
import 'core/theme.dart';
import 'data/dark_mode.dart';
import 'data/pack_repository.dart';

class Smoke2TuffApp extends ConsumerWidget {
  const Smoke2TuffApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(sortedPacksProvider, (_, _) {});

    final colors = ref.watch(darkModeProvider)
        ? AppPalette.dark
        : AppPalette.light;

    return CupertinoApp.router(
      title: 'Smoke2Tuff',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.of(colors),
      scrollBehavior: const AppScrollBehavior(),
      routerConfig: appRouter,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: colors.statusBar,
        child: child!,
      ),
    );
  }
}
