import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import '../../core/theme.dart';
import 'photo_processing.dart';

class CornerEditor extends StatefulWidget {
  const CornerEditor({
    super.key,
    required this.photo,
    required this.initialCorners,
    required this.onUse,
    required this.onRetake,
  });

  final PreparedPhoto photo;

  final List<Offset> initialCorners;
  final ValueChanged<List<Offset>> onUse;
  final VoidCallback onRetake;

  @override
  State<CornerEditor> createState() => _CornerEditorState();
}

class _CornerEditorState extends State<CornerEditor> {
  late final List<Offset> _corners = [...widget.initialCorners];
  int? _dragging;

  static const _loupeLift = 96.0;

  @override
  Widget build(BuildContext context) {
    final photoSize = Size(
      widget.photo.width.toDouble(),
      widget.photo.height.toDouble(),
    );
    final safe = MediaQuery.paddingOf(context);
    return Container(
      color: const Color(0xFF000000),
      padding: EdgeInsets.only(top: safe.top + 60, bottom: safe.bottom + 6),
      child: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                final area = (Offset.zero & box.biggest).deflate(20);
                final scale = math.min(
                  area.width / photoSize.width,
                  area.height / photoSize.height,
                );
                final shown = photoSize * scale;
                final origin = area.center - shown.center(Offset.zero);
                Offset toScreen(Offset p) => origin + p * scale;
                final handles = [for (final c in _corners) toScreen(c)];

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanStart: (d) {
                    var best = 0;
                    for (var i = 1; i < 4; i++) {
                      if ((handles[i] - d.localPosition).distance <
                          (handles[best] - d.localPosition).distance) {
                        best = i;
                      }
                    }
                    if ((handles[best] - d.localPosition).distance < 60) {
                      setState(() => _dragging = best);
                    }
                  },
                  onPanUpdate: (d) {
                    final i = _dragging;
                    if (i == null) return;
                    final moved = _corners[i] + d.delta / scale;
                    setState(
                      () => _corners[i] = Offset(
                        moved.dx.clamp(0, photoSize.width),
                        moved.dy.clamp(0, photoSize.height),
                      ),
                    );
                  },
                  onPanEnd: (_) => setState(() => _dragging = null),
                  onPanCancel: () => setState(() => _dragging = null),
                  child: Stack(
                    children: [
                      Positioned.fromRect(
                        rect: origin & shown,
                        child: Image.memory(
                          widget.photo.jpeg,
                          fit: BoxFit.fill,
                          gaplessPlayback: true,
                        ),
                      ),
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _QuadPainter(handles, _dragging),
                        ),
                      ),
                      if (_dragging != null)
                        Positioned(
                          left: handles[_dragging!].dx - 48,
                          top: handles[_dragging!].dy - _loupeLift - 48,
                          child: const RawMagnifier(
                            size: Size(96, 96),
                            magnificationScale: 2.2,
                            focalPointOffset: Offset(0, _loupeLift),
                            decoration: MagnifierDecoration(
                              shape: CircleBorder(
                                side: BorderSide(
                                  color: Color(0xFFFFFFFF),
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Text(
            "drag the corners onto the pack's edges",
            style: context.text.caption.copyWith(
              color: const Color(0xB3FFFFFF),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 80,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                CupertinoButton(
                  onPressed: widget.onRetake,
                  child: Text(
                    'retake',
                    style: context.text.body.copyWith(
                      color: const Color(0xFFFFFFFF),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => widget.onUse(_corners),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 26,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFFFF),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'use photo',
                      style: context.text.body.copyWith(
                        color: AppPalette.light.ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuadPainter extends CustomPainter {
  _QuadPainter(this.points, this.active);

  final List<Offset> points;
  final int? active;

  @override
  void paint(Canvas canvas, Size size) {
    final quad = Path()..addPolygon(points, true);
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addPath(quad, Offset.zero),
      Paint()..color = const Color(0x8C000000),
    );
    canvas.drawPath(
      quad,
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    for (final (i, p) in points.indexed) {
      final r = i == active ? 7.0 : 11.0;
      canvas.drawCircle(p, r + 2, Paint()..color = const Color(0x66000000));
      canvas.drawCircle(
        p,
        r,
        Paint()
          ..color = i == active
              ? const Color(0x00000000)
              : const Color(0xFFFFFFFF)
          ..style = i == active ? PaintingStyle.stroke : PaintingStyle.fill
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_QuadPainter old) =>
      old.active != active || !_listEquals(old.points, points);

  static bool _listEquals(List<Offset> a, List<Offset> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
