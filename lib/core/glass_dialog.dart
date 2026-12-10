import 'package:flutter/cupertino.dart';

import 'glass.dart';
import 'theme.dart';

Future<bool> askFirst(
  BuildContext context, {
  required String title,
  required String message,
  required String confirm,
  String cancel = 'cancel',
}) async {
  final sure = await _show<bool>(
    context,
    title: title,
    message: message,
    buttons: (context) => [
      _DialogButton(
        label: cancel,
        onTap: () => Navigator.of(context).pop(false),
      ),
      _DialogButton(
        label: confirm,
        fill: context.colors.danger,
        onTap: () => Navigator.of(context).pop(true),
      ),
    ],
  );
  return sure ?? false;
}

Future<void> showNote(
  BuildContext context, {
  required String title,
  String? message,
}) => _show<void>(
  context,
  title: title,
  message: message,
  buttons: (context) => [
    _DialogButton(label: 'ok', onTap: () => Navigator.of(context).pop()),
  ],
);

Future<T?> _show<T>(
  BuildContext context, {
  required String title,
  String? message,
  required List<Widget> Function(BuildContext context) buttons,
}) => showGeneralDialog<T>(
  context: context,
  barrierDismissible: true,
  barrierLabel: 'close',
  barrierColor: const Color(0x59000000),
  transitionDuration: const Duration(milliseconds: 240),
  transitionBuilder: (context, animation, _, child) => FadeTransition(
    opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
    child: ScaleTransition(
      scale: Tween(begin: 0.92, end: 1.0).animate(
        CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeIn,
        ),
      ),
      child: child,
    ),
  ),
  pageBuilder: (context, _, _) => SafeArea(
    minimum: const EdgeInsets.all(32),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Semantics(
          scopesRoute: true,
          explicitChildNodes: true,
          namesRoute: true,
          label: title,
          child: Glass(
            thick: true,
            radius: 30,
            padding: const EdgeInsets.fromLTRB(16, 26, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: context.text.body.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (message != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: context.text.body.copyWith(
                      fontSize: 13,
                      height: 1.45,
                      color: context.colors.ink.withValues(alpha: 0.7),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                Row(
                  children: [
                    for (final (i, button) in buttons(context).indexed) ...[
                      if (i > 0) const SizedBox(width: 10),
                      Expanded(child: button),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  ),
);

class _DialogButton extends StatelessWidget {
  const _DialogButton({required this.label, required this.onTap, this.fill});

  final String label;
  final VoidCallback onTap;
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    final ink = context.colors.ink;
    return Semantics(
      container: true,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: GlassPress(
          child: Container(
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: fill ?? ink.withValues(alpha: 0.09),
            ),
            child: Text(
              label,
              style: context.text.body.copyWith(
                fontWeight: FontWeight.w700,
                color: fill == null ? ink : const Color(0xFFFFFFFF),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
