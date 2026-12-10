import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/glass.dart';
import '../../core/theme.dart';
import '../../data/pack.dart';
import '../../data/pack_repository.dart';
import '../../data/storage/pack_storage.dart';
import 'camera_stage.dart';
import 'corner_editor.dart';
import 'pack_details_form.dart';
import 'photo_processing.dart';
import '../../core/app_icons.dart';

Future<void> openCapture(BuildContext context) {
  return Navigator.of(context).push(
    CupertinoPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => const CaptureFlow(),
    ),
  );
}

const captureHints = {
  PackFace.front: 'the main side, lid at the top',
  PackFace.back: 'turn it around, lid still at the top',
  PackFace.left: 'the narrow side on the left, lid at the top',
  PackFace.right: 'the narrow side on the right, lid at the top',
  PackFace.top: 'look down at the lid, front facing you',
  PackFace.bottom: 'turn it upside down, back facing you',
};

class CaptureFlow extends ConsumerStatefulWidget {
  const CaptureFlow({super.key});

  @override
  ConsumerState<CaptureFlow> createState() => _CaptureFlowState();
}

class _CaptureFlowState extends ConsumerState<CaptureFlow> {
  final _id = 'p${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';
  final _keys = <PackFace, String>{};
  final _jpegs = <PackFace, Uint8List>{};

  PackSize _size = PackSize.kingSize;
  PackFace _face = PackFace.front;
  PackPalette _palette = blankPalette;

  PreparedPhoto? _photo;
  List<Offset>? _corners;

  bool _busy = false;
  bool _details = false;
  bool _saved = false;

  PackStorage get _storage => ref.read(packStorageProvider);

  Future<void> _onShot(Shot shot) async {
    setState(() => _busy = true);
    try {
      final photo = await preparePhoto(shot.bytes);
      if (!mounted) return;
      setState(() {
        _photo = photo;
        _corners = _startingCorners(photo, shot);
      });
    } on Object {
      _showError("that photo couldn't be opened.");
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<Offset> _startingCorners(PreparedPhoto photo, Shot shot) {
    final p = Size(photo.width.toDouble(), photo.height.toDouble());
    Rect rect;
    final box = shot.box, guide = shot.guide;
    if (box != null && guide != null && !box.isEmpty) {
      final s = math.max(box.width / p.width, box.height / p.height);
      final offset = Offset(
        (box.width - p.width * s) / 2,
        (box.height - p.height * s) / 2,
      );
      Offset map(Offset q) => (q - offset) / s;
      rect = Rect.fromPoints(map(guide.topLeft), map(guide.bottomRight));
    } else {
      rect = guideRect(p, _size, _face);
    }
    rect = rect.intersect(Offset.zero & p);
    return [rect.topLeft, rect.topRight, rect.bottomRight, rect.bottomLeft];
  }

  Future<void> _onCornersSet(List<Offset> corners) async {
    final photo = _photo;
    if (photo == null) return;
    setState(() => _busy = true);
    try {
      final jpeg = await straightenFace(
        photo: photo,
        corners: corners,
        size: _size,
        face: _face,
      );
      final key = await _storage.writeFace(_id, _face, jpeg);
      _jpegs[_face] = jpeg;
      _keys[_face] = key;
      if (_face == PackFace.front || _face == PackFace.top) {
        _palette = await paletteFromFaces(_jpegs);
      }
      if (!mounted) return;
      setState(() {
        _photo = null;
        _corners = null;
      });
      _next();
    } on Object {
      _showError('those corners make no shape. try moving them apart.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _next() {
    final sides = PackFace.values;
    for (var i = sides.indexOf(_face) + 1; i < sides.length; i++) {
      if (!_keys.containsKey(sides[i])) {
        setState(() => _face = sides[i]);
        return;
      }
    }
    setState(() => _details = true);
  }

  void _retake(PackFace face) => setState(() {
    _face = face;
    _photo = null;
    _corners = null;
    _details = false;
  });

  Future<void> _close() async {
    if (_keys.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    final discard = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('discard this pack?'),
        message: const Text('the photos you took will be deleted.'),
        actions: [
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('discard'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('keep going'),
        ),
      ),
    );
    if (discard != true || !mounted) return;
    await _storage.deletePack(_id);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _save(PackDetails details) async {
    final pack = _draft(details);
    await ref.read(collectionProvider.notifier).add(pack);
    _saved = true;
    if (mounted) Navigator.of(context).pop();
  }

  Pack _draft(PackDetails details) => Pack(
    id: _id,
    brand: details.brand,
    variant: details.variant,
    country: details.country,
    year: details.year,
    notes: details.notes,
    size: _size,
    addedAt: DateTime.now(),
    palette: _palette,
    faceImages: Map.of(_keys),
  );

  void _showError(String message) {
    if (!mounted) return;
    showCupertinoDialog<void>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('ok'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _keys.isEmpty || _saved,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: _details
          ? PackDetailsForm(
              draft: _draft,
              onSave: _save,
              onBack: () => _retake(PackFace.values.last),
              onClose: _close,
            )
          : _shootingStage(),
    );
  }

  Widget _shootingStage() {
    const white = Color(0xFFFFFFFF);
    final step = PackFace.values.indexOf(_face) + 1;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: CupertinoPageScaffold(
        backgroundColor: const Color(0xFF000000),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CameraStage(
              size: _size,
              face: _face,
              onShot: _onShot,
              onSkip: _face == PackFace.front ? null : _next,
              sizeChooser: _keys.isEmpty
                  ? _SizeChooser(
                      value: _size,
                      onChanged: (s) => setState(() => _size = s),
                    )
                  : null,
              sides: FaceStrip(
                size: _size,
                keys: _keys,
                current: _face,
                onTap: _busy ? null : _retake,
                dark: true,
              ),
            ),
            if (_photo != null)
              CornerEditor(
                key: ValueKey(_photo),
                photo: _photo!,
                initialCorners: _corners!,
                onUse: _onCornersSet,
                onRetake: () => setState(() {
                  _photo = null;
                  _corners = null;
                }),
              ),
            if (_busy)
              const ColoredBox(
                color: Color(0x66000000),
                child: Center(
                  child: CupertinoActivityIndicator(color: white, radius: 14),
                ),
              ),
            Positioned(
              left: 20,
              right: 20,
              top: MediaQuery.paddingOf(context).top + 8,
              child: _header(step),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(int step) {
    const white = Color(0xFFFFFFFF);
    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: GlassIconButton(
                icon: AppIcon.close,
                label: 'close',
                dark: true,
                onTap: _close,
              ),
            ),
            Glass(
              dark: true,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_face.name, style: AppText.body.copyWith(color: white)),
                  const SizedBox(width: 10),
                  Text(
                    '$step/${PackFace.values.length}',
                    style: AppText.body.copyWith(
                      color: const Color(0xB3FFFFFF),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (_photo == null) ...[
          const SizedBox(height: 8),
          Text(
            captureHints[_face]!,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption.copyWith(
              color: white,
              shadows: const [Shadow(color: Color(0x99000000), blurRadius: 6)],
            ),
          ),
        ],
      ],
    );
  }
}

class _SizeChooser extends StatelessWidget {
  const _SizeChooser({required this.value, required this.onChanged});

  final PackSize value;
  final ValueChanged<PackSize> onChanged;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Glass(
        dark: true,
        padding: const EdgeInsets.all(4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final size in PackSize.values)
              GestureDetector(
                onTap: () => onChanged(size),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: size == value
                        ? const Color(0xFFFFFFFF)
                        : const Color(0x00FFFFFF),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    size.label.toLowerCase(),
                    style: AppText.caption.copyWith(
                      color: size == value
                          ? AppColors.ink
                          : const Color(0xCCFFFFFF),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class FaceStrip extends ConsumerWidget {
  const FaceStrip({
    super.key,
    required this.size,
    required this.keys,
    required this.onTap,
    this.current,
    this.dark = false,
  });

  final PackSize size;
  final Map<PackFace, String> keys;
  final PackFace? current;
  final ValueChanged<PackFace>? onTap;
  final bool dark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storage = ref.watch(packStorageProvider);
    const scale = 0.5;
    final line = dark ? const Color(0x99FFFFFF) : const Color(0x33000000);
    return SizedBox(
      height: 54,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (final face in PackFace.values)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Semantics(
                button: onTap != null,
                label: '${face.name} side',
                child: GestureDetector(
                  onTap: onTap == null ? null : () => onTap!(face),
                  child: Container(
                    width: size.faceMm(face).width * scale,
                    height: size.faceMm(face).height * scale,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      border: Border.all(
                        color: face == current
                            ? (dark ? const Color(0xFFFFFFFF) : AppColors.ink)
                            : line,
                        width: face == current ? 1.5 : 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: keys[face] == null
                        ? null
                        : Image(
                            image: storage.face(keys[face]!),
                            fit: BoxFit.fill,
                            gaplessPlayback: true,
                          ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
