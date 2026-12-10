import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:vector_math/vector_math_64.dart' as vm;

import '../../core/theme.dart';
import '../../data/pack.dart';
import 'pack_face_view.dart';

List<(PackFace, Size, Matrix4)> packSides(PackSize size, double scale) {
  final w = size.widthMm * scale;
  final h = size.heightMm * scale;
  final d = size.depthMm * scale;
  return [
    (PackFace.front, Size(w, h), Matrix4.translationValues(0, 0, -d / 2)),
    (
      PackFace.back,
      Size(w, h),
      Matrix4.translationValues(0, 0, d / 2)..rotateY(math.pi),
    ),
    (
      PackFace.right,
      Size(d, h),
      Matrix4.translationValues(w / 2, 0, 0)..rotateY(-math.pi / 2),
    ),
    (
      PackFace.left,
      Size(d, h),
      Matrix4.translationValues(-w / 2, 0, 0)..rotateY(math.pi / 2),
    ),
    (
      PackFace.top,
      Size(w, d),
      Matrix4.translationValues(0, -h / 2, 0)..rotateX(-math.pi / 2),
    ),
    (
      PackFace.bottom,
      Size(w, d),
      Matrix4.translationValues(0, h / 2, 0)..rotateX(math.pi / 2),
    ),
  ];
}

List<Offset> projectedCorners(Matrix4 transform, Size size) => [
  for (final corner in [
    Offset(-size.width / 2, -size.height / 2),
    Offset(size.width / 2, -size.height / 2),
    Offset(size.width / 2, size.height / 2),
    Offset(-size.width / 2, size.height / 2),
  ])
    MatrixUtils.transformPoint(transform, corner),
];

class PackBox extends StatefulWidget {
  const PackBox({
    super.key,
    required this.pack,
    this.height = 260,
    this.interactive = true,
    this.autoSpin = false,
    this.spinSpeed = 0.55,
    this.showShadow = true,
    this.initialPitch = 0.18,
    this.initialYaw = 0.55,
    this.pitch,
    this.yaw,
    this.perspective = 0.0012,
  });

  final Pack pack;

  final double height;
  final bool interactive;
  final bool autoSpin;

  final double spinSpeed;
  final bool showShadow;
  final double initialPitch;
  final double initialYaw;

  final double? pitch;
  final double? yaw;

  final double perspective;

  @override
  State<PackBox> createState() => _PackBoxState();
}

class _PackBoxState extends State<PackBox> with SingleTickerProviderStateMixin {
  late double _pitch = widget.initialPitch;
  late double _yaw = widget.initialYaw;

  late final Ticker _ticker = createTicker(_tick);
  Duration _lastTick = Duration.zero;
  bool _dragging = false;
  DateTime _resumeSpinAt = DateTime.fromMillisecondsSinceEpoch(0);

  static const _dragSpeed = 0.012;
  static const _resumeDelay = Duration(milliseconds: 2500);
  static final _towardViewer = vm.Vector3(0, 0, -1);

  bool get _shouldSpin =>
      widget.autoSpin &&
      !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  void _syncTicker() {
    if (_shouldSpin && !_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    } else if (!_shouldSpin && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTicker();
  }

  @override
  void didUpdateWidget(PackBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTicker();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _tick(Duration elapsed) {
    final dt = (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    if (_dragging || DateTime.now().isBefore(_resumeSpinAt)) return;
    setState(() {
      _yaw -= dt * widget.spinSpeed;
      _pitch += (widget.initialPitch - _pitch) * math.min(1, dt * 1.5);
    });
  }

  void _onDragStart(DragStartDetails _) => _dragging = true;

  void _onDrag(DragUpdateDetails d) {
    setState(() {
      _yaw -= d.delta.dx * _dragSpeed;
      _pitch = (_pitch + d.delta.dy * _dragSpeed).clamp(-1.3, 1.3);
    });
  }

  void _onDragEnd([DragEndDetails? _]) {
    _dragging = false;
    _resumeSpinAt = DateTime.now().add(_resumeDelay);
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.pack.size;
    final scale = widget.height / size.heightMm;
    final w = size.widthMm * scale;
    final h = widget.height;
    final d = size.depthMm * scale;

    final faces = packSides(size, scale);
    final edge = context.colors.packEdge;

    final rotation = Matrix4.identity()
      ..rotateX(widget.pitch ?? _pitch)
      ..rotateY(widget.yaw ?? _yaw);
    final perspective = Matrix4.identity()..setEntry(3, 2, widget.perspective);

    final layers = <Widget>[
      if (widget.showShadow)
        Transform.translate(
          offset: Offset(0, h * 0.53),
          child: Container(
            width: (w + d) * 1.15,
            height: d * 0.9 + 10,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: RadialGradient(
                colors: [
                  const Color(0xFF000000).withValues(alpha: 0.16),
                  const Color(0x00000000),
                ],
              ),
            ),
          ),
        ),
    ];

    for (final (face, faceSize, local) in faces) {
      final model = rotation.clone()..multiply(local);
      final facing = -model.rotated3(_towardViewer).z;
      final distanceFromCenter = local.getTranslation().length;
      if (facing <= distanceFromCenter * widget.perspective + 0.001) continue;

      final shade = (1 - facing) * 0.45;

      layers.add(
        Transform(
          alignment: Alignment.center,
          transform: perspective.clone()..multiply(model),
          child: SizedBox(
            width: faceSize.width + 1.5,
            height: faceSize.height + 1.5,
            child: Stack(
              fit: StackFit.expand,
              children: [
                PackFaceView(pack: widget.pack, face: face),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFF000000).withValues(alpha: shade),
                    border: Border.all(color: edge),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final box = SizedBox.square(
      dimension: h * 1.2,
      child: OverflowBox(
        maxWidth: h * 1.2,
        maxHeight: h * 1.2,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: layers,
        ),
      ),
    );

    if (!widget.interactive) return box;
    return GestureDetector(
      onPanStart: _onDragStart,
      onPanUpdate: _onDrag,
      onPanEnd: _onDragEnd,
      onPanCancel: _onDragEnd,
      child: box,
    );
  }
}
