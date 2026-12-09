import 'package:flutter/cupertino.dart';

import '../../core/glass.dart';
import '../../core/theme.dart';
import '../account/account_screen.dart';
import '../collections/collections_screen.dart';
import '../inventory/inventory_screen.dart';

enum RootTab { inventory, collections, me }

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
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.background, AppColors.backgroundBottom],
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
                    _TabPill(
                      current: _tab,
                      onSelect: (t) => setState(() => _tab = t),
                    ),
                    const Spacer(),
                    AnimatedOpacity(
                      opacity: _tab == RootTab.inventory ? 1 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: IgnorePointer(
                        ignoring: _tab != RootTab.inventory,
                        child: _ViewToggle(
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

class _TabPill extends StatelessWidget {
  const _TabPill({required this.current, required this.onSelect});

  final RootTab current;
  final ValueChanged<RootTab> onSelect;

  static const _icons = {
    RootTab.inventory: CupertinoIcons.cube,
    RootTab.collections: CupertinoIcons.square_grid_2x2,
    RootTab.me: CupertinoIcons.person,
  };

  @override
  Widget build(BuildContext context) {
    return Glass(
      dark: true,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final tab in RootTab.values)
            Semantics(
              button: true,
              selected: tab == current,
              label: tab.name,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(tab),
                child: SizedBox(
                  width: 46,
                  height: 42,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _icons[tab],
                        size: 20,
                        color: tab == current
                            ? const Color(0xFFFFFFFF)
                            : const Color(0x73FFFFFF),
                      ),
                      const SizedBox(height: 4),
                      AnimatedOpacity(
                        opacity: tab == current ? 1 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Container(
                          width: 4,
                          height: 4,
                          decoration: const BoxDecoration(
                            color: Color(0xFFFFFFFF),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ViewToggle extends StatelessWidget {
  const _ViewToggle({required this.current, required this.onSelect});

  final InventoryView current;
  final ValueChanged<InventoryView> onSelect;

  static const _icons = {
    InventoryView.single: CupertinoIcons.ellipsis,
    InventoryView.crate: CupertinoIcons.square_stack,
  };

  @override
  Widget build(BuildContext context) {
    return Glass(
      padding: const EdgeInsets.all(4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final view in InventoryView.values)
            Semantics(
              button: true,
              selected: view == current,
              label: view == InventoryView.single ? 'one at a time' : 'crate',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(view),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  width: 46,
                  height: 42,
                  decoration: BoxDecoration(
                    color: view == current
                        ? const Color(0xFFFFFFFF)
                        : const Color(0x00FFFFFF),
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: view == current
                        ? const [
                            BoxShadow(
                              color: Color(0x14000000),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(
                    _icons[view],
                    size: 19,
                    color: view == current
                        ? AppColors.ink
                        : AppColors.secondary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
