import 'dart:ui';

import 'package:flutter/cupertino.dart';

class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.dark = false,
    this.radius = 999,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final bool dark;
  final double radius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: [
          BoxShadow(
            color: const Color(
              0xFF000000,
            ).withValues(alpha: dark ? 0.22 : 0.07),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: shape,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: dark
                    ? const [Color(0xE62C2C2C), Color(0xF0111111)]
                    : const [Color(0xC7FFFFFF), Color(0x8CFFFFFF)],
              ),
              border: Border.all(
                color: dark ? const Color(0x1FFFFFFF) : const Color(0xE6FFFFFF),
              ),
            ),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

class GlassIconButton extends StatelessWidget {
  const GlassIconButton({super.key, required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Glass(
        padding: const EdgeInsets.all(11),
        child: Icon(icon, size: 18, color: const Color(0xFF111111)),
      ),
    );
  }
}
