import 'package:flutter/cupertino.dart';

import '../../core/glass.dart';
import '../../core/theme.dart';
import '../account/account_screen.dart';
import '../collections/collections_screen.dart';
import '../inventory/inventory_screen.dart';
import '../../core/app_icons.dart';

enum RootTab { inventory, collections, profile }

class RootScreen extends StatefulWidget {
  const RootScreen({super.key});

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  RootTab _tab = RootTab.inventory;
  InventoryView _view = InventoryView.single;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      InventoryScreen(view: _view),
      const CollectionsScreen(),
      const AccountScreen(),
    ];

    return CupertinoPageScaffold(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              context.colors.background,
              context.colors.backgroundBottom,
            ],
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: IndexedStack(
                index: _tab.index,
                children: [
                  for (final (i, page) in pages.indexed)
                    TickerMode(enabled: i == _tab.index, child: page),
                ],
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 0,
              child: SafeArea(
                top: false,
                minimum: const EdgeInsets.only(bottom: 18),
                child: Row(
                  children: [
                    GlassSegments(
                      values: RootTab.values,
                      icons: const {
                        RootTab.inventory: AppIcon.shelf,
                        RootTab.collections: AppIcon.collection,
                        RootTab.profile: AppIcon.profile,
                      },
                      labels: {for (final t in RootTab.values) t: t.name},
                      current: _tab,
                      onSelect: (t) => setState(() => _tab = t),
                    ),
                    const Spacer(),
                    AnimatedOpacity(
                      opacity: _tab == RootTab.inventory ? 1 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: IgnorePointer(
                        ignoring: _tab != RootTab.inventory,
                        child: GlassSegments(
                          values: InventoryView.values,
                          icons: const {
                            InventoryView.single: AppIcon.one,
                            InventoryView.table: AppIcon.table,
                          },
                          labels: const {
                            InventoryView.single: 'one at a time',
                            InventoryView.table: 'table',
                          },
                          current: _view,
                          onSelect: (v) => setState(() => _view = v),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
