import 'dart:ui';

import 'package:flutter/cupertino.dart';

import 'theme.dart';
import 'app_icons.dart';

List<double> _saturate(double s, double lift) {
  const r = 0.2126, g = 0.7152, b = 0.0722;
  final i = 1 - s;
  return [
    i * r + s, i * g, i * b, 0, lift, //
    i * r, i * g + s, i * b, 0, lift,
    i * r, i * g, i * b + s, 0, lift,
    0, 0, 0, 1, 0,
  ];
}

ImageFilter _lensOf(double blur) => ImageFilter.compose(
  outer: ColorFilter.matrix(_saturate(1.8, 8)),
  inner: ImageFilter.blur(
    sigmaX: blur,
    sigmaY: blur,
    tileMode: TileMode.mirror,
  ),
);

final _lens = _lensOf(5);
final _thickLens = _lensOf(22);

class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.dark = false,
    this.thick = false,
    this.radius = 999,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final bool dark;
  final bool thick;
  final double radius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    final darkPage = context.colors.isDark;
    final dim = dark || darkPage;
    final fill = switch ((thick, darkPage)) {
      _ when dark => const [Color(0xB32A2927), Color(0xCC121211)],
      (true, true) => const [Color(0xD93A3936), Color(0xE62A2926)],
      (true, false) => const [Color(0xD9FAF9F6), Color(0xCCF0EEE9)],
      (false, true) => const [Color(0x24FFFFFF), Color(0x0FFFFFFF)],
      (false, false) => const [Color(0x33FFFFFF), Color(0x0DFFFFFF)],
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF000000).withValues(alpha: dim ? 0.28 : 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: const Color(0xFF000000).withValues(alpha: dim ? 0.2 : 0.06),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter(
          filter: thick ? _thickLens : _lens,
          child: CustomPaint(
            foregroundPainter: _GlassLight(
              radius: radius,
              dark: dim,
              shine: thick ? 0 : 1,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: fill,
                ),
              ),
              child: Padding(padding: padding, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassLight extends CustomPainter {
  const _GlassLight({
    required this.radius,
    required this.dark,
    required this.shine,
  });

  final double radius;
  final bool dark;
  final double shine;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = Radius.circular(radius.clamp(0, size.shortestSide / 2));
    final shape = RRect.fromRectAndRadius(rect, r);
    final white = const Color(0xFFFFFFFF);
    final k = dark ? 0.35 : 1.0;

    canvas.drawRRect(
      shape,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            white.withValues(alpha: 0.42 * k * shine),
            white.withValues(alpha: 0),
            white.withValues(alpha: 0),
            white.withValues(alpha: 0.22 * k * shine),
          ],
          stops: const [0, 0.42, 0.7, 1],
        ).createShader(rect),
    );

    if (!dark) {
      canvas.drawRRect(
        shape.deflate(0.25),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.5
          ..color = const Color(0x1F000000),
      );
    }

    canvas.drawRRect(
      shape.deflate(1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            white.withValues(alpha: 0.95 * k),
            white.withValues(alpha: 0.18 * k),
            white.withValues(alpha: 0.08 * k),
            white.withValues(alpha: 0.7 * k),
          ],
          stops: const [0, 0.32, 0.68, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_GlassLight old) =>
      old.radius != radius || old.dark != dark || old.shine != shine;
}

class GlassPress extends StatefulWidget {
  const GlassPress({super.key, required this.child});

  final Widget child;

  @override
  State<GlassPress> createState() => _GlassPressState();
}

class _GlassPressState extends State<GlassPress> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? 1.07 : 1,
        duration: Duration(milliseconds: _down ? 140 : 520),
        curve: _down ? Curves.easeOutCubic : Curves.elasticOut,
        child: widget.child,
      ),
    );
  }
}

class GlassSegments<T> extends StatelessWidget {
  const GlassSegments({
    super.key,
    required this.values,
    required this.icons,
    required this.labels,
    required this.current,
    required this.onSelect,
  });

  final List<T> values;
  final Map<T, AppIcon> icons;
  final Map<T, String> labels;
  final T current;
  final ValueChanged<T> onSelect;

  static const _cell = Size(52, 44);

  @override
  Widget build(BuildContext context) {
    final index = values.indexOf(current);
    return GlassPress(
      child: Glass(
        padding: const EdgeInsets.all(4),
        child: SizedBox(
          width: _cell.width * values.length,
          height: _cell.height,
          child: Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutBack,
                left: index * _cell.width,
                top: 0,
                width: _cell.width,
                height: _cell.height,
                child: const _Droplet(),
              ),
              Row(
                children: [
                  for (final value in values)
                    Semantics(
                      button: true,
                      selected: value == current,
                      label: labels[value],
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onSelect(value),
                        child: SizedBox.fromSize(
                          size: _cell,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: Icon(
                              value == current
                                  ? icons[value]!.solid
                                  : icons[value]!.line,
                              key: ValueKey(value == current),
                              size: 22,
                              color: value == current
                                  ? context.colors.ink
                                  : context.colors.secondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Droplet extends StatelessWidget {
  const _Droplet();

  @override
  Widget build(BuildContext context) {
    final dark = context.colors.isDark;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0x2EFFFFFF), Color(0x17FFFFFF)]
              : const [Color(0x14000000), Color(0x0A000000)],
        ),
        border: Border.all(
          color: dark ? const Color(0x2EFFFFFF) : const Color(0x99FFFFFF),
        ),
      ),
    );
  }
}

class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.label,
    this.active = false,
    this.dark = false,
  });

  final AppIcon icon;
  final String? label;
  final bool active;
  final bool dark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: GlassPress(
          child: Glass(
            dark: dark,
            padding: const EdgeInsets.all(12),
            child: Icon(
              active ? icon.solid : icon.line,
              size: 20,
              color: dark ? const Color(0xFFFFFFFF) : context.colors.ink,
            ),
          ),
        ),
      ),
    );
  }
}
