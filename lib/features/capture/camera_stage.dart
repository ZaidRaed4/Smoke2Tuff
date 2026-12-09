import 'dart:math' as math;
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/cupertino.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/glass.dart';
import '../../core/theme.dart';
import '../../data/pack.dart';
import '../../core/app_icons.dart';

class Shot {
  const Shot(this.bytes, {this.box, this.guide});

  final Uint8List bytes;

  final Size? box;
  final Rect? guide;
}

Rect guideRect(Size box, PackSize size, PackFace face) {
  final mm = size.faceMm(face);
  final aspect = mm.width / mm.height;
  final maxW = box.width * 0.78;
  final maxH = box.height * 0.74;
  final w = math.min(maxW, maxH * aspect);
  final h = w / aspect;
  return Rect.fromCenter(center: box.center(Offset.zero), width: w, height: h);
}

class CameraStage extends StatefulWidget {
  const CameraStage({
    super.key,
    required this.size,
    required this.face,
    required this.onShot,
    this.onSkip,
    this.sizeChooser,
  });

  final PackSize size;
  final PackFace face;
  final ValueChanged<Shot> onShot;

  final VoidCallback? onSkip;

  final Widget? sizeChooser;

  @override
  State<CameraStage> createState() => _CameraStageState();
}

class _CameraStageState extends State<CameraStage> with WidgetsBindingObserver {
  CameraController? _controller;
  String? _error;
  bool _shooting = false;
  Size _box = Size.zero;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) {
      final c = _controller;
      _controller = null;
      c?.dispose();
      if (mounted) setState(() {});
    } else if (state == AppLifecycleState.resumed && _controller == null) {
      _start();
    }
  }

  Future<void> _start() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw CameraException('none', 'No camera found');
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.veryHigh,
        enableAudio: false,
      );
      await controller.initialize();
      await controller.setFlashMode(FlashMode.off).catchError((_) {});
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _error = error is CameraException && error.code.contains('Access')
            ? 'camera access is off. allow it in settings, or use a photo '
                  'from your library.'
            : 'no camera here. use a photo from your library instead.',
      );
    }
  }

  Future<void> _takePicture() async {
    final c = _controller;
    if (c == null || _shooting || !c.value.isInitialized) return;
    setState(() => _shooting = true);
    try {
      final file = await c.takePicture();
      final bytes = await file.readAsBytes();
      widget.onShot(
        Shot(
          bytes,
          box: _box,
          guide: guideRect(_box, widget.size, widget.face),
        ),
      );
    } catch (_) {
    } finally {
      if (mounted) setState(() => _shooting = false);
    }
  }

  Future<void> _pickFromLibrary() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null) return;
    widget.onShot(Shot(await file.readAsBytes()));
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              _box = box.biggest;
              final guide = guideRect(_box, widget.size, widget.face);
              return Stack(
                fit: StackFit.expand,
                children: [
                  if (c != null && c.value.isInitialized)
                    _CoverPreview(controller: c)
                  else
                    const ColoredBox(color: Color(0xFF0B0B0B)),
                  CustomPaint(painter: _GuidePainter(guide)),
                  if (_error != null)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 48),
                        child: Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: AppText.caption.copyWith(
                            color: const Color(0xCCFFFFFF),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        if (widget.sizeChooser != null) ...[
          const SizedBox(height: 14),
          widget.sizeChooser!,
        ],
        const SizedBox(height: 14),
        SizedBox(
          height: 80,
          child: Row(
            children: [
              Expanded(
                child: Center(
                  child: GlassIconButton(
                    icon: AppIcon.photo,
                    onTap: _pickFromLibrary,
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: 'take photo',
                child: GestureDetector(
                  onTap: _error == null ? _takePicture : null,
                  child: _Shutter(
                    enabled: _error == null && c != null && !_shooting,
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: widget.onSkip == null
                      ? const SizedBox.shrink()
                      : CupertinoButton(
                          onPressed: widget.onSkip,
                          child: Text(
                            'skip',
                            style: AppText.body.copyWith(
                              color: const Color(0xFFFFFFFF),
                            ),
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CoverPreview extends StatelessWidget {
  const _CoverPreview({required this.controller});

  final CameraController controller;

  @override
  Widget build(BuildContext context) {
    final ratio = controller.value.aspectRatio;
    final portrait = ratio > 1 ? 1 / ratio : ratio;
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: 1000,
          height: 1000 / portrait,
          child: CameraPreview(controller),
        ),
      ),
    );
  }
}

class _GuidePainter extends CustomPainter {
  _GuidePainter(this.guide);

  final Rect guide;

  @override
  void paint(Canvas canvas, Size size) {
    final rounded = RRect.fromRectAndRadius(guide, const Radius.circular(8));
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRRect(rounded),
      Paint()..color = const Color(0x8C000000),
    );
    canvas.drawRRect(
      rounded,
      Paint()
        ..color = const Color(0xE6FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_GuidePainter old) => old.guide != guide;
}

class _Shutter extends StatelessWidget {
  const _Shutter({required this.enabled});

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 150),
      opacity: enabled ? 1 : 0.35,
      child: Container(
        width: 72,
        height: 72,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFFFFFFF), width: 3),
        ),
        child: const DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFFFFFFFF),
          ),
        ),
      ),
    );
  }
}
