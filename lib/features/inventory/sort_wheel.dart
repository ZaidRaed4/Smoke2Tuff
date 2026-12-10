import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/glass.dart';
import '../../core/theme.dart';
import '../../data/pack_repository.dart';
import '../../core/app_icons.dart';

class SortWheel extends ConsumerStatefulWidget {
  const SortWheel({super.key});

  @override
  ConsumerState<SortWheel> createState() => _SortWheelState();
}

class _SortWheelState extends ConsumerState<SortWheel> {
  late final _controller = FixedExtentScrollController(
    initialItem: ref.read(packSortProvider).index,
  );

  static const _options = PackSort.values;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _stepForward() {
    final next = (_controller.selectedItem + 1) % _options.length;
    _controller.animateToItem(
      next,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _stepForward,
      child: GlassPress(
        child: Glass(
          child: SizedBox(
            height: 50,
            child: Row(
              children: [
                const SizedBox(width: 20),
                Expanded(
                  child: ListWheelScrollView.useDelegate(
                    controller: _controller,
                    itemExtent: 22,
                    diameterRatio: 1.1,
                    perspective: 0.006,
                    overAndUnderCenterOpacity: 0.3,
                    physics: const FixedExtentScrollPhysics(),
                    onSelectedItemChanged: (i) =>
                        ref.read(packSortProvider.notifier).select(_options[i]),
                    childDelegate: ListWheelChildBuilderDelegate(
                      childCount: _options.length,
                      builder: (context, i) => Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'sorted by ${_options[i].label}',
                          style: context.text.body,
                        ),
                      ),
                    ),
                  ),
                ),
                Icon(
                  AppIcon.sort.line,
                  size: 19,
                  color: context.colors.secondary,
                ),
                const SizedBox(width: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
