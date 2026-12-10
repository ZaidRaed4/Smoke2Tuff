import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_icons.dart';
import '../../core/glass.dart';
import '../../core/glass_dialog.dart';
import '../../core/glass_menu.dart';
import '../../core/months.dart';
import '../../core/theme.dart';
import '../../data/account.dart';
import '../../data/dark_mode.dart';
import '../../data/pack.dart';
import '../../data/pack_repository.dart';
import '../../data/shelf_stats.dart';
import '../pack_detail/pack_detail_screen.dart';
import '../pack_viewer/pack_box.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  static const _shownBrands = 5;

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final sure = await askFirst(
      context,
      title: 'sign out?',
      message: 'your shelf stays saved to your account.',
      confirm: 'sign out',
    );
    if (sure) await ref.read(accountProvider).signOut();
  }

  String _bestMonth(MonthCount? best, DateTime now) {
    if (best == null) return '–';
    final name = monthNames[best.month - 1];
    return best.year == now.year ? name : '$name ${best.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    final now = DateTime.now();
    final stats = ShelfStats.of(ref.watch(collectionProvider), now);
    final favorites = ref.watch(favoritePacksProvider);
    final name = user?.name?.trim() ?? '';
    final since = stats.since;
    final best = stats.bestMonth;
    final hidden = stats.brands.length - _shownBrands;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 140),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? 'Profile' : name,
                      style: context.text.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (since != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'collecting since '
                        '${monthNames[since.month - 1]} ${since.year}',
                        style: context.text.caption,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              GlassMenuButton(
                icon: AppIcon.menu,
                label: 'menu',
                items: [
                  const _DarkModeItem(),
                  GlassMenuItem(
                    icon: AppIcon.signOut,
                    label: 'sign out',
                    danger: true,
                    onTap: () => _signOut(context, ref),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 26),
          _Total(stats.total),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  value: '${stats.thisMonth}',
                  label: 'this month',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatTile(
                  value: _bestMonth(best, now),
                  label: best == null
                      ? 'best month'
                      : 'best month · ${best.count}',
                ),
              ),
            ],
          ),
          if (stats.total > 0) ...[
            const SizedBox(height: 28),
            Text('by brand', style: context.text.caption),
            const SizedBox(height: 10),
            for (final (:brand, :count) in stats.brands.take(_shownBrands))
              _BrandBar(
                brand: brand,
                count: count,
                share: count / stats.brands.first.count,
              ),
            if (hidden > 0)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  hidden == 1 ? '+ 1 more brand' : '+ $hidden more brands',
                  style: context.text.caption,
                ),
              ),
            const SizedBox(height: 24),
            Text('favorites', style: context.text.caption),
            const SizedBox(height: 8),
            if (favorites.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'tap the star on a pack to keep it here',
                    style: context.text.caption,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              FavoritePacks(packs: favorites.take(maxFavorites).toList()),
          ],
        ],
      ),
    );
  }
}

class _DarkModeItem extends ConsumerWidget {
  const _DarkModeItem();

  @override
  Widget build(BuildContext context, WidgetRef ref) => GlassMenuItem(
    icon: AppIcon.darkMode,
    label: 'dark mode',
    toggled: ref.watch(darkModeProvider),
    onTap: ref.read(darkModeProvider.notifier).toggle,
  );
}

class FavoritePacks extends StatelessWidget {
  const FavoritePacks({super.key, required this.packs});

  final List<Pack> packs;

  static const _packHeight = 92.0;
  static const _cell = Size(80, 122);

  @override
  Widget build(BuildContext context) {
    final full = packs.length == maxFavorites;
    return Row(
      mainAxisAlignment: full
          ? MainAxisAlignment.spaceBetween
          : MainAxisAlignment.center,
      children: [
        for (final (i, pack) in packs.indexed) ...[
          if (i > 0 && !full) const SizedBox(width: 22),
          Flexible(
            child: Semantics(
              container: true,
              button: true,
              label: pack.brand,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => openPackDetail(context, pack),
                child: SizedBox.fromSize(
                  size: _cell,
                  child: OverflowBox(
                    minWidth: 0,
                    minHeight: 0,
                    maxWidth: double.infinity,
                    maxHeight: double.infinity,
                    child: PackBox(
                      pack: pack,
                      height: _packHeight,
                      interactive: false,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Total extends StatelessWidget {
  const _Total(this.total);

  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.bottomLeft,
            child: Text(
              '$total',
              style: context.text.title.copyWith(
                fontSize: 116,
                height: 0.95,
                letterSpacing: -8,
              ),
            ),
          ),
        ),
        const SizedBox(width: 18),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            total == 1 ? 'pack on\nthe shelf' : 'packs on\nthe shelf',
            style: context.text.secondary,
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Glass(
      radius: 20,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: context.text.title),
          const SizedBox(height: 4),
          Text(label, style: context.text.caption),
        ],
      ),
    );
  }
}

class _BrandBar extends StatelessWidget {
  const _BrandBar({
    required this.brand,
    required this.count,
    required this.share,
  });

  final String brand;
  final int count;
  final double share;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5.5),
      child: Row(
        children: [
          SizedBox(
            width: 104,
            child: Text(
              brand.toLowerCase(),
              style: context.text.body,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: share,
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: context.colors.ink,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 36,
            child: Text(
              '$count',
              textAlign: TextAlign.right,
              style: context.text.secondary,
            ),
          ),
        ],
      ),
    );
  }
}
