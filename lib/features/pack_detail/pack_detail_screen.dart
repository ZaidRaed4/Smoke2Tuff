import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/glass.dart';
import '../../core/glass_dialog.dart';
import '../../core/glass_menu.dart';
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
    await showNote(
      context,
      title: 'you already have $maxFavorites favorites',
      message: 'remove one first to add this pack.',
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final sure = await askFirst(
      context,
      title: 'delete this pack?',
      message: "its photos are removed too. this can't be undone.",
      confirm: 'delete',
    );
    if (!sure || !context.mounted) return;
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
      backgroundColor: context.colors.background,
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
                GlassMenuButton(
                  icon: AppIcon.more,
                  label: 'more',
                  items: [
                    GlassMenuItem(
                      icon: AppIcon.delete,
                      label: 'delete pack',
                      danger: true,
                      onTap: () => _delete(context, ref),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Center(child: PackBox(pack: pack, height: 300, autoSpin: true)),
            Center(child: Text('drag to rotate', style: context.text.caption)),
            const SizedBox(height: 28),
            Text(pack.brand, style: context.text.title),
            if (pack.variant != null) ...[
              const SizedBox(height: 2),
              Text(pack.variant!, style: context.text.secondary),
            ],
            const SizedBox(height: 22),
            for (final (label, value) in rows) _DetailRow(label, value),
            if (pack.notes != null) ...[
              const SizedBox(height: 22),
              Text(pack.notes!, style: context.text.secondary),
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
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: context.colors.hairline, width: 0.5),
        ),
      ),
      child: Row(
        children: [
          Text(label, style: context.text.caption),
          const Spacer(),
          Text(value, style: context.text.captionInk),
        ],
      ),
    );
  }
}
