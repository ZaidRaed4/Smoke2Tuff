import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DarkModeStore {
  const DarkModeStore();

  static const _key = 'dark mode';

  Future<bool> load() async {
    try {
      return await SharedPreferencesAsync().getBool(_key) ?? false;
    } on Object catch (error) {
      debugPrint('dark mode unreadable: $error');
      return false;
    }
  }

  Future<void> save(bool dark) async {
    try {
      await SharedPreferencesAsync().setBool(_key, dark);
    } on Object catch (error) {
      debugPrint('dark mode not saved: $error');
    }
  }
}

final darkModeStoreProvider = Provider<DarkModeStore>(
  (ref) => const DarkModeStore(),
);

final startsDarkProvider = Provider<bool>((ref) => false);

class DarkModeNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(startsDarkProvider);

  void toggle() {
    state = !state;
    unawaited(ref.read(darkModeStoreProvider).save(state));
  }
}

final darkModeProvider = NotifierProvider<DarkModeNotifier, bool>(
  DarkModeNotifier.new,
);
