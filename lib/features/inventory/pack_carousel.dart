import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import '../../core/theme.dart';
import '../../data/pack.dart';
import '../pack_viewer/pack_box.dart';

extension PageControllerPosition on PageController {
  double get pageOrInitial => hasClients && position.haveDimensions
      ? (page ?? initialPage.toDouble())
      : initialPage.toDouble();
}

class PackCarousel extends StatelessWidget {
  const PackCarousel({
    super.key,
    required this.packs,
    required this.controller,
    required this.currentIndex,
    required this.onPageChanged,
    required this.onOpen,
  });

  final List<Pack> packs;
  final PageController controller;
  final int currentIndex;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<Pack> onOpen;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final packHeight = math.min(box.maxHeight * 0.52, 270.0);
        final pageWidth = box.maxWidth * controller.viewportFraction;
        return PageView.builder(
          controller: controller,
          clipBehavior: Clip.none,
          onPageChanged: onPageChanged,
          itemCount: packs.length,
          itemBuilder: (context, i) => AnimatedBuilder(
            animation: controller,
            builder: (context, child) {
              final delta = i - controller.pageOrInitial;
              final dist = delta.abs().clamp(0.0, 1.0);
              final dx = -delta.clamp(-1.5, 1.5) * pageWidth * 0.12;
              return Transform.translate(
                offset: Offset(dx, 0),
                child: Transform.scale(
                  scale: 1 - 0.6 * dist,
                  child: Opacity(opacity: 1 - 0.2 * dist, child: child),
                ),
              );
            },
            child: Center(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onOpen(packs[i]),
                child: PackBox(
                  pack: packs[i],
                  height: packHeight,
                  interactive: false,
                  autoSpin: i == currentIndex,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class CarouselProgress extends StatelessWidget {
  const CarouselProgress({
    super.key,
    required this.controller,
    required this.count,
  });

  final PageController controller;
  final int count;

  static const _width = 120.0;
  static const _segment = 22.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _width,
      height: 2,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final t = count <= 1
              ? 0.0
              : (controller.pageOrInitial / (count - 1)).clamp(0.0, 1.0);
          return Stack(
            children: [
              const Positioned.fill(
                child: ColoredBox(color: AppColors.hairline),
              ),
              Positioned(
                left: t * (_width - _segment),
                width: _segment,
                top: 0,
                bottom: 0,
                child: const ColoredBox(color: AppColors.ink),
              ),
            ],
          );
        },
      ),
    );
  }
}
