import 'package:flutter/cupertino.dart';

class StickerLogo extends StatelessWidget {
  const StickerLogo({super.key, this.height = 68});

  final double height;

  static const designSize = Size(236, 68);

  @override
  Widget build(BuildContext context) {
    final scale = height / designSize.height;
    return Semantics(
      label: '2tuff',
      child: CustomPaint(
        size: designSize * scale,
        painter: const _StickerPainter(),
      ),
    );
  }
}

class _StickerPainter extends CustomPainter {
  const _StickerPainter();

  static const _stripes = [
    Color(0xFFE49A05),
    Color(0xFFDB6903),
    Color(0xFFD00511),
    Color(0xFFD60073),
    Color(0xFF762D85),
    Color(0xFF1C5AA6),
    Color(0xFF0396D8),
    Color(0xFF018F38),
    Color(0xFF8CB41A),
  ];

  static const _scratches = [
    [52.0, 9.0, 88.0, 31.0],
    [118.0, 56.0, 171.0, 40.0],
    [181.0, 6.0, 197.0, 21.0],
    [16.0, 47.0, 31.0, 62.0],
    [146.0, 12.0, 160.0, 30.0],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.height / StickerLogo.designSize.height);
    final body = RRect.fromRectAndRadius(
      Offset.zero & StickerLogo.designSize,
      const Radius.circular(15),
    );

    canvas.drawRRect(
      body.shift(const Offset(0, 1.5)),
      Paint()
        ..color = const Color(0x59000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFD2D1CD), Color(0xFFDAD9D5), Color(0xFFE2E1DD)],
          stops: [0, 0.45, 1],
        ).createShader(body.outerRect),
    );
    canvas.drawRRect(
      body.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x59FFFFFF),
    );

    canvas.save();
    canvas.clipRRect(body);
    final scratch = Paint()
      ..strokeWidth = 0.4
      ..color = const Color(0x40FFFFFF);
    for (final s in _scratches) {
      canvas.drawLine(Offset(s[0], s[1]), Offset(s[2], s[3]), scratch);
    }
    canvas.restore();

    TextPainter word(Paint paint) => TextPainter(
      text: TextSpan(
        text: '2tuff',
        style: TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w500,
          fontSize: 42.4,
          height: 1,
          foreground: paint,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    const ink = Color(0xFF353432);
    final fill = word(Paint()..color = ink);
    final edge = word(
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..strokeJoin = StrokeJoin.round,
    );
    const baseline = 50.0;
    canvas.save();
    canvas.translate(25.5, baseline);
    canvas.scale(99.5 / fill.width, 1);
    for (final painter in [fill, edge]) {
      painter.paint(
        canvas,
        Offset(
          0,
          -painter.computeDistanceToActualBaseline(TextBaseline.alphabetic),
        ),
      );
      painter.dispose();
    }
    canvas.restore();

    const left = 134.0;
    const width = 78.5;
    const top = 24.5;
    final stripe = width / _stripes.length;
    for (final (i, color) in _stripes.indexed) {
      canvas.drawRect(
        Rect.fromLTWH(left + i * stripe, top, stripe + 0.3, baseline - top),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_StickerPainter oldDelegate) => false;
}

class StickerAppIcon extends StatelessWidget {
  const StickerAppIcon({super.key, this.size = 1024, this.sticker = 0.24});

  final double size;
  final double sticker;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.2),
            radius: 0.9,
            colors: [Color(0xFF1C1C1B), Color(0xFF070707)],
          ),
        ),
        child: Center(child: StickerLogo(height: size * sticker)),
      ),
    );
  }
}
