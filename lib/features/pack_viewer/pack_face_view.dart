import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/pack.dart';
import '../../data/storage/pack_storage.dart';

class PackFaceView extends ConsumerWidget {
  const PackFaceView({super.key, required this.pack, required this.face});

  final Pack pack;
  final PackFace face;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = pack.faceImages[face];
    final color = face == PackFace.top
        ? pack.palette.accent
        : pack.palette.base;
    return ColoredBox(
      color: color,
      child: key == null
          ? const SizedBox.expand()
          : Image(
              image: ref.watch(packStorageProvider).face(key),
              fit: BoxFit.fill,
              filterQuality: FilterQuality.medium,
              gaplessPlayback: true,
              width: double.infinity,
              height: double.infinity,
            ),
    );
  }
}
