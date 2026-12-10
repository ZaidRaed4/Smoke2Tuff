import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import 'app_icons.dart';
import 'glass.dart';
import 'theme.dart';

class GlassMenuButton extends StatelessWidget {
  const GlassMenuButton({
    super.key,
    required this.icon,
    required this.label,
    required this.items,
  });

  final AppIcon icon;
  final String label;
  final List<Widget> items;

  void _open(BuildContext context) {
    final button = context.findRenderObject()! as RenderBox;
    final navigator = Navigator.of(context);
    final screen = navigator.context.findRenderObject()! as RenderBox;
    HapticFeedback.selectionClick();
    navigator.push(
      _GlassMenuRoute(
        button:
            button.localToGlobal(Offset.zero, ancestor: screen) & button.size,
        items: items,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GlassIconButton(
      icon: icon,
      label: label,
      onTap: () => _open(context),
    );
  }
}

class _GlassMenuRoute extends PopupRoute<void> {
  _GlassMenuRoute({required this.button, required this.items});

  final Rect button;
  final List<Widget> items;

  static const _width = 224.0;
  static const _margin = 16.0;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  String get barrierLabel => 'close menu';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 300);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 160);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return LayoutBuilder(
      builder: (context, screen) => Stack(
        children: [
          Positioned(
            top: button.bottom + 10,
            right: math.max(_margin, screen.maxWidth - button.right),
            width: _width,
            child: ScaleTransition(
              alignment: Alignment.topRight,
              scale: CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutBack,
                reverseCurve: Curves.easeInCubic,
              ),
              child: Glass(
                thick: true,
                radius: 24,
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final (i, item) in items.indexed) ...[
                      if (i > 0)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          child: SizedBox(
                            width: double.infinity,
                            height: 0.5,
                            child: ColoredBox(color: AppColors.hairline),
                          ),
                        ),
                      item,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class GlassMenuItem extends StatefulWidget {
  const GlassMenuItem({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final AppIcon icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  State<GlassMenuItem> createState() => _GlassMenuItemState();
}

class _GlassMenuItemState extends State<GlassMenuItem> {
  bool _down = false;

  void _tap() {
    Navigator.of(context).pop();
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.danger ? AppColors.danger : AppColors.ink;
    return Semantics(
      container: true,
      button: true,
      label: widget.label,
      onTap: _tap,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _tap,
          onTapDown: (_) => setState(() => _down = true),
          onTapUp: (_) => setState(() => _down = false),
          onTapCancel: () => setState(() => _down = false),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 120),
            opacity: _down ? 0.5 : 1,
            child: SizedBox(
              height: 50,
              child: Row(
                children: [
                  const SizedBox(width: 18),
                  Icon(widget.icon.line, size: 20, color: color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.label,
                      style: AppText.body.copyWith(color: color),
                    ),
                  ),
                  const SizedBox(width: 14),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
