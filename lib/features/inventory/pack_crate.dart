import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import '../../data/pack.dart';
import '../pack_viewer/pack_box.dart';

class PackCrate extends StatefulWidget {
  const PackCrate({super.key, required this.packs, required this.onOpen});

  final List<Pack> packs;
  final ValueChanged<Pack> onOpen;

  @override
  State<PackCrate> createState() => _PackCrateState();
}

class _PackCrateState extends State<PackCrate> {
  static const _kingWidthMm = 55.0;
  static const _kingDepthMm = 22.0;

  static const _gap = 18.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final mm = math.min(box.maxWidth * 0.62, 260.0) / _kingWidthMm;
        final extent = _kingDepthMm * mm + _gap;

        return ShaderMask(
          shaderCallback: (rect) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x00000000), Color(0xFF000000)],
            stops: [0, 0.05],
          ).createShader(rect),
          blendMode: BlendMode.dstIn,
          child: ListView.builder(
            padding: const EdgeInsets.only(top: 24, bottom: 130),
            itemExtent: extent,
            itemCount: widget.packs.length,
            itemBuilder: (context, i) {
              final pack = widget.packs[i];
              return OverflowBox(
                maxHeight: double.infinity,
                child: GestureDetector(
                  onTap: () => widget.onOpen(pack),
                  child: PackBox(
                    pack: pack,
                    height: pack.size.heightMm * mm,
                    interactive: false,
                    showShadow: false,
                    pitch: math.pi / 2,
                    yaw: 0,
                    perspective: 0,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
