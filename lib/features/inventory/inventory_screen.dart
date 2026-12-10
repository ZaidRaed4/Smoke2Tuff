import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../data/pack.dart';
import '../../data/pack_repository.dart';
import '../../data/table_layout.dart';
import '../capture/capture_screen.dart';
import '../pack_detail/pack_detail_screen.dart';
import 'pack_carousel.dart';
import 'pack_table.dart';
import 'shuffle_pill.dart';
import 'sort_wheel.dart';
import '../../core/app_icons.dart';

enum InventoryView { single, table }

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key, required this.view});

  final InventoryView view;

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  final _pageController = PageController(viewportFraction: 0.5);
  int _index = 0;
  int _shuffles = 0;
  late bool _tableSeen = widget.view == InventoryView.table;

  @override
  void didUpdateWidget(InventoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.view == InventoryView.table) _tableSeen = true;
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openPack(Pack pack) => openPackDetail(context, pack);

  @override
  Widget build(BuildContext context) {
    final packs = ref.watch(sortedPacksProvider);

    final layoutLoaded = ref.watch(
      tableLayoutProvider.select(
        (layout) => layout.hasValue && !layout.isLoading,
      ),
    );

    ref.listen(packSortProvider, (_, _) {
      setState(() => _index = 0);
      if (_pageController.hasClients) _pageController.jumpToPage(0);
    });

    final onTable = widget.view == InventoryView.table && packs.isNotEmpty;
    final count = packs.length == 1 ? '1 pack' : '${packs.length} packs';
    final current = packs.isEmpty
        ? null
        : packs[_index.clamp(0, packs.length - 1)];

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: onTable
                  ? ShufflePill(onTap: () => setState(() => _shuffles++))
                  : const SortWheel(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(30, 12, 30, 0),
            child: Row(
              children: [
                Text(
                  onTable ? '$count · drag to move' : count,
                  style: context.text.caption,
                ),
                const Spacer(),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => openCapture(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          AppIcon.add.line,
                          size: 13,
                          color: context.colors.ink,
                        ),
                        const SizedBox(width: 5),
                        Text('add', style: context.text.captionInk),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: packs.isEmpty
                ? const EmptyShelf()
                : Stack(
                    children: [
                      _FadeSwitch(
                        visible: widget.view == InventoryView.single,
                        child: Column(
                          children: [
                            Expanded(
                              child: PackCarousel(
                                packs: packs,
                                controller: _pageController,
                                currentIndex: _index,
                                onPageChanged: (i) =>
                                    setState(() => _index = i),
                                onOpen: _openPack,
                              ),
                            ),
                            _PackCaption(pack: current!),
                            const SizedBox(height: 16),
                            CarouselProgress(
                              controller: _pageController,
                              count: packs.length,
                            ),
                            const SizedBox(height: 118),
                          ],
                        ),
                      ),
                      _FadeSwitch(
                        visible: widget.view == InventoryView.table,
                        child: _tableSeen && layoutLoaded
                            ? PackTable(
                                packs: packs,
                                onOpen: _openPack,
                                shuffles: _shuffles,
                                layout: ref
                                    .read(tableLayoutProvider)
                                    .requireValue,
                                onLayout: ref
                                    .read(tableLayoutProvider.notifier)
                                    .save,
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _PackCaption extends StatelessWidget {
  const _PackCaption({required this.pack});
  final Pack pack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: Column(
          key: ValueKey(pack.id),
          children: [
            Text(pack.brand, style: context.text.body),
            const SizedBox(height: 3),
            Text(
              [
                pack.variant,
                pack.country,
              ].whereType<String>().join(' · ').toLowerCase(),
              style: context.text.caption,
            ),
          ],
        ),
      ),
    );
  }
}

class _FadeSwitch extends StatelessWidget {
  const _FadeSwitch({required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        ignoring: !visible,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
          child: TickerMode(enabled: visible, child: child),
        ),
      ),
    );
  }
}

class EmptyShelf extends StatelessWidget {
  const EmptyShelf({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 118),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(AppIcon.shelf.line, size: 44, color: context.colors.secondary),
            const SizedBox(height: 14),
            Text('your shelf is empty', style: context.text.body),
            const SizedBox(height: 4),
            Text(
              'tap add to scan your first pack',
              style: context.text.caption,
            ),
          ],
        ),
      ),
    );
  }
}
