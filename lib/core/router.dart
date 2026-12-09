import 'package:flutter/cupertino.dart';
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
        AsyncData() || AsyncError() => const SignInScreen(),
        _ => const CupertinoPageScaffold(
          backgroundColor: AppColors.background,
          child: Center(child: CupertinoActivityIndicator()),
        ),
      },
    );
  }
}
