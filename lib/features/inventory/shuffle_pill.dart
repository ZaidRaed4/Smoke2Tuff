import 'package:flutter/cupertino.dart';

import '../../core/app_icons.dart';
import '../../core/glass.dart';
import '../../core/theme.dart';

class ShufflePill extends StatelessWidget {
  const ShufflePill({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: GlassPress(
          child: Glass(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SizedBox(
              height: 50,
              child: Row(
                children: [
                  Text('shuffle the table', style: context.text.body),
                  const Spacer(),
                  Icon(
                    AppIcon.shuffle.line,
                    size: 19,
                    color: context.colors.secondary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
