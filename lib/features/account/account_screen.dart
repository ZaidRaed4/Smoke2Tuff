import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/glass.dart';
import '../../core/theme.dart';
import '../../data/account.dart';
import '../../data/pack_repository.dart';
import '../../core/app_icons.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        message: const Text('your shelf stays saved to your account.'),
        actions: [
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('sign out'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('cancel'),
        ),
      ),
    );
    if (confirmed == true) await ref.read(accountProvider).signOut();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    final count = ref.watch(collectionProvider).length;
    final name = user?.name?.trim();
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 140),
        children: [
          Text(
            name == null || name.isEmpty ? 'me' : name,
            style: AppText.title,
          ),
          const SizedBox(height: 4),
          Text(user?.email ?? '', style: AppText.caption),
          const SizedBox(height: 28),
          Glass(
            radius: 22,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
              children: [
                _Row(
                  icon: AppIcon.shelf,
                  label: 'on my shelf',
                  value: count == 1 ? '1 pack' : '$count packs',
                  last: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _signOut(context, ref),
            child: Glass(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'sign out',
                  style: AppText.body.copyWith(color: AppColors.danger),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.label,
    required this.value,
    this.last = false,
  });

  final AppIcon icon;
  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 15),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(
                bottom: BorderSide(color: AppColors.hairline, width: 0.5),
              ),
      ),
      child: Row(
        children: [
          Icon(icon.line, size: 20, color: AppColors.ink),
          const SizedBox(width: 12),
          Text(label, style: AppText.body),
          const Spacer(),
          Text(value, style: AppText.secondary),
        ],
      ),
    );
  }
}
