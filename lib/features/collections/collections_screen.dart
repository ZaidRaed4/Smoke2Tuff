import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../data/pack_repository.dart';
import '../inventory/inventory_screen.dart';
import '../pack_detail/pack_detail_screen.dart';
import '../pack_viewer/pack_box.dart';

class CollectionsScreen extends ConsumerWidget {
  const CollectionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final packs = ref.watch(sortedPacksProvider);
    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('collections', style: context.text.title),
                  const SizedBox(height: 4),
                  Text(
                    packs.length == 1 ? '1 pack' : '${packs.length} packs',
                    style: context.text.caption,
                  ),
                ],
              ),
            ),
          ),
          if (packs.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyShelf(),
            ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 140),
            sliver: SliverGrid.builder(
              itemCount: packs.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 0.62,
                mainAxisSpacing: 18,
                crossAxisSpacing: 8,
              ),
              itemBuilder: (context, i) {
                final pack = packs[i];
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => openPackDetail(context, pack),
                  child: Column(
                    children: [
                      Expanded(
                        child: FittedBox(
                          child: PackBox(
                            pack: pack,
                            height: 140,
                            interactive: false,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        pack.brand,
                        style: context.text.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
