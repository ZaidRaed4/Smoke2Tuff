import 'package:flutter/cupertino.dart';

import 'theme.dart';
import 'app_icons.dart';

class TopBar extends StatelessWidget {
  const TopBar({super.key, required this.left, required this.right});

  final String left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 32,
      child: Row(
        children: [
          Text(left, style: context.text.tag),
          const Spacer(),
          right,
        ],
      ),
    );
  }
}

class InkButton extends StatelessWidget {
  const InkButton({
    super.key,
    required this.label,
    required this.onTap,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: onTap != null || busy ? 1 : 0.4,
          child: Container(
            height: 58,
            color: context.colors.ink,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Text(
                    label,
                    style: context.text.heading.copyWith(
                      color: context.colors.background,
                    ),
                  ),
                ),
                const Spacer(),
                busy
                    ? CupertinoActivityIndicator(
                        color: context.colors.background,
                      )
                    : Icon(
                        AppIcon.arrow.line,
                        size: 20,
                        color: context.colors.background,
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TextAction extends StatelessWidget {
  const TextAction({
    super.key,
    required this.label,
    this.onTap,
    this.dim = false,
    this.bold = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool dim;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          label,
          style: context.text.label.copyWith(
            fontSize: 12,
            fontWeight: bold ? FontWeight.w700 : null,
            color: dim ? context.colors.secondary : context.colors.ink,
          ),
        ),
      ),
    );
  }
}
