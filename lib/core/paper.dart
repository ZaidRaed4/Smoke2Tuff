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
          Text(left, style: AppText.tag),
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
            color: AppColors.ink,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Text(
                    label,
                    style: AppText.heading.copyWith(
                      color: AppColors.background,
                    ),
                  ),
                ),
                const Spacer(),
                busy
                    ? const CupertinoActivityIndicator(
                        color: AppColors.background,
                      )
                    : Icon(
                        AppIcon.arrow.line,
                        size: 20,
                        color: AppColors.background,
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
          style: AppText.label.copyWith(
            fontSize: 12,
            fontWeight: bold ? FontWeight.w700 : null,
            color: dim ? AppColors.secondary : AppColors.ink,
          ),
        ),
      ),
    );
  }
}
