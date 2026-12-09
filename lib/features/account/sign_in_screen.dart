import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/sticker_logo.dart';
import '../../core/theme.dart';
import '../../data/account.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _creating = false;
  bool _busy = false;
  String? _error;
  String? _notice;

  @override
  void initState() {
    super.initState();
    for (final c in [_name, _email, _password]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _email, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _ready =>
      !_busy &&
      _email.text.trim().isNotEmpty &&
      _password.text.isNotEmpty &&
      (!_creating || _name.text.trim().isNotEmpty);

  Future<void> _run(Future<void> Function(Account account) action) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await action(ref.read(accountProvider));
    } on AccountException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _submit() {
    if (!_ready) return;
    _run(
      (account) => _creating
          ? account.signUp(
              name: _name.text,
              email: _email.text,
              password: _password.text,
            )
          : account.signIn(email: _email.text, password: _password.text),
    );
  }

  void _reset() {
    if (_email.text.trim().isEmpty) {
      setState(() {
        _notice = null;
        _error = 'enter your email first.';
      });
      return;
    }
    _run((account) async {
      await account.sendPasswordReset(_email.text);
      if (mounted) {
        setState(() => _notice = 'check your inbox for a reset link.');
      }
    });
  }

  void _toggleMode() => setState(() {
    _creating = !_creating;
    _error = null;
    _notice = null;
  });

  @override
  Widget build(BuildContext context) {
    final fields = [
      if (_creating)
        (_name, 'NAME', TextInputType.name, AutofillHints.name, false),
      (_email, 'EMAIL', TextInputType.emailAddress, AutofillHints.email, false),
      (
        _password,
        'PASSWORD',
        TextInputType.visiblePassword,
        _creating ? AutofillHints.newPassword : AutofillHints.password,
        true,
      ),
    ];
    final message = _error ?? _notice;

    return CupertinoPageScaffold(
      backgroundColor: AppColors.paper,
      child: SafeArea(
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '2T-SHELF',
                          style: AppText.label.copyWith(
                            fontSize: 11,
                            color: AppColors.paperDim,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'v0.1',
                          style: AppText.label.copyWith(
                            fontSize: 11,
                            color: AppColors.paperDim,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(flex: 3),
                    const StickerLogo(height: 72),
                    const Spacer(flex: 4),
                    for (final (i, f) in fields.indexed)
                      _Field(
                        number: (i + 1).toString().padLeft(2, '0'),
                        label: f.$2,
                        controller: f.$1,
                        keyboardType: f.$3,
                        hint: f.$4,
                        obscure: f.$5,
                        last: i == fields.length - 1,
                        onSubmitted: _submit,
                      ),
                    if (message != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        message.toUpperCase(),
                        style: AppText.label.copyWith(
                          fontSize: 11,
                          letterSpacing: 0.6,
                          color: _error != null
                              ? AppColors.danger
                              : AppColors.paperDim,
                        ),
                      ),
                    ],
                    const SizedBox(height: 28),
                    _SubmitBar(
                      label: _creating ? 'CREATE ACCOUNT' : 'SIGN IN',
                      busy: _busy,
                      onTap: _ready ? _submit : null,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: _TextAction(
                            label: _creating
                                ? 'HAVE AN ACCOUNT? SIGN IN'
                                : 'NEW? CREATE ACCOUNT',
                            onTap: _busy ? null : _toggleMode,
                          ),
                        ),
                        const SizedBox(width: 16),
                        if (!_creating)
                          _TextAction(
                            label: 'FORGOT?',
                            dim: true,
                            onTap: _busy ? null : _reset,
                          ),
                      ],
                    ),
                    const Spacer(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.number,
    required this.label,
    required this.controller,
    required this.keyboardType,
    required this.hint,
    required this.obscure,
    required this.last,
    required this.onSubmitted,
  });

  final String number;
  final String label;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final String hint;
  final bool obscure;
  final bool last;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.paperInk, width: 1)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 38,
            child: Text(
              number,
              style: AppText.label.copyWith(
                fontSize: 12,
                letterSpacing: 0.4,
                color: AppColors.paperDim,
              ),
            ),
          ),
          Expanded(
            child: CupertinoTextField(
              controller: controller,
              placeholder: label,
              placeholderStyle: AppText.label.copyWith(
                fontSize: 15,
                color: AppColors.paperDim,
              ),
              style: AppText.label.copyWith(
                fontSize: 15,
                letterSpacing: 0.4,
                color: AppColors.paperInk,
              ),
              cursorColor: AppColors.paperInk,
              decoration: null,
              padding: const EdgeInsets.symmetric(vertical: 16),
              keyboardType: keyboardType,
              textCapitalization: hint == AutofillHints.name
                  ? TextCapitalization.words
                  : TextCapitalization.none,
              autocorrect: false,
              obscureText: obscure,
              autofillHints: [hint],
              textInputAction: last ? TextInputAction.go : TextInputAction.next,
              onSubmitted: (_) => last ? onSubmitted() : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _SubmitBar extends StatelessWidget {
  const _SubmitBar({
    required this.label,
    required this.busy,
    required this.onTap,
  });

  final String label;
  final bool busy;
  final VoidCallback? onTap;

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
            color: AppColors.paperInk,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Text(
                    label,
                    style: AppText.label.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                      color: AppColors.paper,
                    ),
                  ),
                ),
                const Spacer(),
                busy
                    ? const CupertinoActivityIndicator(color: AppColors.paper)
                    : const Icon(
                        CupertinoIcons.arrow_right,
                        size: 20,
                        color: AppColors.paper,
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TextAction extends StatelessWidget {
  const _TextAction({required this.label, this.onTap, this.dim = false});

  final String label;
  final VoidCallback? onTap;
  final bool dim;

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
            letterSpacing: 1.2,
            color: dim ? AppColors.paperDim : AppColors.paperInk,
          ),
        ),
      ),
    );
  }
}
