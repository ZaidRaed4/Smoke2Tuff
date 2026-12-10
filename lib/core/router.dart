import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/account.dart';
import '../features/account/sign_in_screen.dart';
import '../features/root/root_screen.dart';
import 'theme.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [GoRoute(path: '/', builder: (context, state) => const HomeGate())],
);

class HomeGate extends ConsumerWidget {
  const HomeGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: switch (user) {
        AsyncData(value: final user?) => RootScreen(key: ValueKey(user.uid)),
        AsyncData() || AsyncError() => CupertinoTheme(
          data: AppTheme.of(AppPalette.light),
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: AppPalette.light.statusBar,
            child: const SignInScreen(),
          ),
        ),
        _ => CupertinoPageScaffold(
          backgroundColor: context.colors.background,
          child: const Center(child: CupertinoActivityIndicator()),
        ),
      },
    );
  }
}
