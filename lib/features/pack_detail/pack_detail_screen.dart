import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/glass.dart';
import '../../core/months.dart';
import '../../core/theme.dart';
import '../../data/pack.dart';
import '../../data/pack_repository.dart';
import '../pack_viewer/pack_box.dart';
import '../../core/app_icons.dart';

Future<void> openPackDetail(BuildContext context, Pack pack) {
  return Navigator.of(context).push(
    CupertinoPageRoute<void>(builder: (_) => PackDetailScreen(pack: pack)),
  );
}

class PackDetailScreen extends ConsumerWidget {
  const PackDetailScreen({super.key, required this.pack});

  final Pack pack;

  String _date(DateTime d) => '${d.day} ${monthNames[d.month - 1]} ${d.year}';

  Future<void> _toggleFavorite(
    BuildContext context,
    WidgetRef ref,
    bool favorite,
  ) async {
    final saved = await ref
        .read(collectionProvider.notifier)
        .setFavorite(pack.id, favorite);
    if (saved || !context.mounted) return;
    await showCupertinoDialog<void>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('you already have $maxFavorites favorites'),
        content: const Text('remove one first to add this pack.'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('ok'),
          ),
        ],
      ),
    );
  }

  Future<void> _showActions(BuildContext context, WidgetRef ref) async {
    final delete = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: Text(pack.brand),
        actions: [
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('delete pack'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('cancel'),
        ),
      ),
    );
    if (delete != true || !context.mounted) return;
    final sure = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('delete this pack?'),
        content: const Text(
          "its photos are removed too. this can't be undone.",
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('delete'),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;
    await ref.read(collectionProvider.notifier).remove(pack);
    if (context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorite = ref.watch(
      favoritePacksProvider.select((all) => all.any((p) => p.id == pack.id)),
    );
    final rows = <(String, String)>[
      if (pack.country != null) ('country', pack.country!),
      if (pack.year != null) ('year', '${pack.year}'),
      ('size', pack.size.label.toLowerCase()),
      if (pack.tags.isNotEmpty) ('tags', pack.tags.join(', ')),
      ('added', _date(pack.addedAt)),
    ];

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            Row(
              children: [
                GlassIconButton(
                  icon: AppIcon.back,
                  label: 'back',
                  onTap: () => Navigator.of(context).pop(),
                ),
                const Spacer(),
                GlassIconButton(
                  icon: AppIcon.favorite,
                  label: favorite
                      ? 'remove from favorites'
                      : 'add to favorites',
                  active: favorite,
                  onTap: () => _toggleFavorite(context, ref, !favorite),
                ),
                const SizedBox(width: 10),
                GlassIconButton(
                  icon: AppIcon.more,
                  label: 'more',
                  onTap: () => _showActions(context, ref),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Center(child: PackBox(pack: pack, height: 300, autoSpin: true)),
            const Center(child: Text('drag to rotate', style: AppText.caption)),
            const SizedBox(height: 28),
            Text(pack.brand, style: AppText.title),
            if (pack.variant != null) ...[
              const SizedBox(height: 2),
              Text(pack.variant!, style: AppText.secondary),
            ],
            const SizedBox(height: 22),
            for (final (label, value) in rows) _DetailRow(label, value),
            if (pack.notes != null) ...[
              const SizedBox(height: 22),
              Text(pack.notes!, style: AppText.secondary),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.hairline, width: 0.5),
        ),
      ),
      child: Row(
        children: [
          Text(label, style: AppText.caption),
          const Spacer(),
          Text(value, style: AppText.captionInk),
        ],
      ),
    );
  }
}
