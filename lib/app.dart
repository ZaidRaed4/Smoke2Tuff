import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router.dart';
import 'core/theme.dart';
import 'data/pack_repository.dart';

class Smoke2TuffApp extends ConsumerWidget {
  const Smoke2TuffApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(sortedPacksProvider, (_, _) {});

    return CupertinoApp.router(
      title: 'Smoke2Tuff',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.cupertino,
      scrollBehavior: const AppScrollBehavior(),
      routerConfig: appRouter,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: child!,
      ),
    );
  }
}
