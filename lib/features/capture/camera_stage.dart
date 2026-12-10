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

Rect guideRect(
  Size box,
  PackSize size,
  PackFace face, {
  double heightShare = 0.74,
}) {
  final mm = size.faceMm(face);
  final aspect = mm.width / mm.height;
  final maxW = box.width * 0.78;
  final maxH = box.height * heightShare;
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
    required this.sides,
    this.onSkip,
    this.sizeChooser,
  });

  final PackSize size;
  final PackFace face;
  final ValueChanged<Shot> onShot;

  final VoidCallback? onSkip;

  final Widget? sizeChooser;

  final Widget sides;

  static const headerHeight = 90.0;
  static const _chooserHeight = 40.0;
  static const _shutterHeight = 76.0;
  static const _sidesHeight = 70.0;
  static const _gap = 16.0;
  static const _controlsHeight =
      _chooserHeight + _shutterHeight + _sidesHeight + _gap * 3 + 6;

  @override
  State<CameraStage> createState() => _CameraStageState();
}

class _CameraStageState extends State<CameraStage> with WidgetsBindingObserver {
  CameraController? _controller;
  String? _error;
  bool _shooting = false;
  Size _box = Size.zero;
  Rect _guide = Rect.zero;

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
      widget.onShot(Shot(bytes, box: _box, guide: _guide));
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

  Rect _findGuide(Size box, EdgeInsets safe) {
    final area = Rect.fromLTRB(
      0,
      safe.top + CameraStage.headerHeight,
      box.width,
      math.max(
        safe.top + CameraStage.headerHeight,
        box.height - safe.bottom - CameraStage._controlsHeight,
      ),
    );
    return guideRect(
      area.size,
      widget.size,
      widget.face,
      heightShare: 1,
    ).shift(area.topLeft);
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final ready = c != null && c.value.isInitialized;
    final safe = MediaQuery.paddingOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        _box = box.biggest;
        _guide = _findGuide(_box, safe);
        return Stack(
          fit: StackFit.expand,
          children: [
            if (ready)
              _CoverPreview(controller: c)
            else
              const ColoredBox(color: Color(0xFF0B0B0B)),
            CustomPaint(painter: _GuidePainter(_guide)),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x80000000),
                    Color(0x00000000),
                    Color(0x00000000),
                    Color(0x99000000),
                  ],
                  stops: [0, 0.2, 0.62, 0.86],
                ),
              ),
            ),
            if (_error != null)
              Positioned(
                left: 64,
                right: 64,
                top: _guide.top,
                height: _guide.height,
                child: Center(
                  child: Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: context.text.caption.copyWith(
                      color: const Color(0xFFFFFFFF),
                    ),
                  ),
                ),
              ),
            Positioned(
              left: 20,
              right: 20,
              bottom: safe.bottom + 6,
              child: _controls(ready),
            ),
          ],
        );
      },
    );
  }

  Widget _controls(bool ready) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.sizeChooser != null) ...[
          SizedBox(
            height: CameraStage._chooserHeight,
            child: Center(child: widget.sizeChooser),
          ),
          const SizedBox(height: CameraStage._gap),
        ],
        SizedBox(
          height: CameraStage._shutterHeight,
          child: Row(
            children: [
              Expanded(
                child: Center(
                  child: GlassIconButton(
                    icon: AppIcon.photo,
                    label: 'choose from library',
                    dark: true,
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
                    enabled: _error == null && ready && !_shooting,
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: widget.onSkip == null
                      ? const SizedBox.shrink()
                      : GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: widget.onSkip,
                          child: GlassPress(
                            child: Glass(
                              dark: true,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 13,
                              ),
                              child: Text(
                                'skip',
                                style: context.text.body.copyWith(
                                  color: const Color(0xFFFFFFFF),
                                ),
                              ),
                            ),
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: CameraStage._gap),
        SizedBox(
          height: CameraStage._sidesHeight,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Glass(
              dark: true,
              radius: 22,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: widget.sides,
            ),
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
    final rounded = RRect.fromRectAndRadius(guide, const Radius.circular(14));
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRRect(rounded),
      Paint()..color = const Color(0x59000000),
    );

    final reach = math.min(34.0, guide.shortestSide / 3);
    final corners = Path();
    for (final corner in [
      guide.topLeft,
      guide.topRight,
      guide.bottomLeft,
      guide.bottomRight,
    ]) {
      corners.addRect(Rect.fromCircle(center: corner, radius: reach));
    }
    canvas.save();
    canvas.clipPath(corners);
    canvas.drawRRect(
      rounded,
      Paint()
        ..color = const Color(0x66000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5,
    );
    canvas.drawRRect(
      rounded,
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );
    canvas.restore();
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
