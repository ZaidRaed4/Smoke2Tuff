import 'package:flutter/cupertino.dart';

import '../../core/glass.dart';
import '../../core/theme.dart';
import '../../data/pack.dart';
import '../pack_viewer/pack_box.dart';
import 'capture_screen.dart';

class PackDetails {
  const PackDetails({
    required this.brand,
    this.variant,
    this.country,
    this.year,
    this.notes,
  });

  final String brand;
  final String? variant;
  final String? country;
  final int? year;
  final String? notes;
}

class PackDetailsForm extends StatefulWidget {
  const PackDetailsForm({
    super.key,
    required this.draft,
    required this.onSave,
    required this.onBack,
    required this.onClose,
  });

  final Pack Function(PackDetails details) draft;
  final Future<void> Function(PackDetails details) onSave;
  final VoidCallback onBack;
  final VoidCallback onClose;

  @override
  State<PackDetailsForm> createState() => _PackDetailsFormState();
}

class _PackDetailsFormState extends State<PackDetailsForm> {
  final _brand = TextEditingController();
  final _variant = TextEditingController();
  final _country = TextEditingController();
  final _year = TextEditingController();
  final _notes = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _brand.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    for (final c in [_brand, _variant, _country, _year, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _text(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  PackDetails get _details => PackDetails(
    brand: _brand.text.trim(),
    variant: _text(_variant),
    country: _text(_country),
    year: int.tryParse(_year.text.trim()),
    notes: _text(_notes),
  );

  Future<void> _save() async {
    if (_brand.text.trim().isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      await widget.onSave(_details);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pack = widget.draft(_details);
    final canSave = _brand.text.trim().isNotEmpty && !_saving;
    return CupertinoPageScaffold(
      backgroundColor: AppColors.background,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            Row(
              children: [
                GlassIconButton(
                  icon: CupertinoIcons.chevron_back,
                  onTap: widget.onBack,
                ),
                const Spacer(),
                GlassIconButton(
                  icon: CupertinoIcons.xmark,
                  onTap: widget.onClose,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Center(child: PackBox(pack: pack, height: 230, autoSpin: true)),
            const SizedBox(height: 8),
            FaceStrip(size: pack.size, keys: pack.faceImages, onTap: null),
            const SizedBox(height: 22),
            const Text('details', style: AppText.title),
            const SizedBox(height: 10),
            _Field(
              label: 'brand',
              controller: _brand,
              placeholder: 'required',
              autofocus: true,
              capitalization: TextCapitalization.characters,
            ),
            _Field(
              label: 'variant',
              controller: _variant,
              placeholder: 'e.g. red, menthol',
              capitalization: TextCapitalization.words,
            ),
            _Field(
              label: 'country',
              controller: _country,
              placeholder: 'where it was bought',
              capitalization: TextCapitalization.words,
            ),
            _Field(
              label: 'year',
              controller: _year,
              placeholder: 'when',
              keyboardType: TextInputType.number,
            ),
            _Field(
              label: 'notes',
              controller: _notes,
              placeholder: 'anything worth remembering',
              maxLines: 3,
            ),
            const SizedBox(height: 28),
            GestureDetector(
              onTap: canSave ? _save : null,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 150),
                opacity: canSave ? 1 : 0.35,
                child: Glass(
                  dark: true,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: _saving
                        ? const CupertinoActivityIndicator(
                            color: Color(0xFFFFFFFF),
                          )
                        : Text(
                            'save to shelf',
                            style: AppText.body.copyWith(
                              color: const Color(0xFFFFFFFF),
                            ),
                          ),
                  ),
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
    required this.label,
    required this.controller,
    required this.placeholder,
    this.keyboardType,
    this.capitalization = TextCapitalization.none,
    this.maxLines = 1,
    this.autofocus = false,
  });

  final String label;
  final TextEditingController controller;
  final String placeholder;
  final TextInputType? keyboardType;
  final TextCapitalization capitalization;
  final int maxLines;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.hairline, width: 0.5),
        ),
      ),
      child: Row(
        crossAxisAlignment: maxLines > 1
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Padding(
            padding: EdgeInsets.only(top: maxLines > 1 ? 12 : 0),
            child: SizedBox(
              width: 72,
              child: Text(label, style: AppText.caption),
            ),
          ),
          Expanded(
            child: CupertinoTextField(
              controller: controller,
              placeholder: placeholder,
              placeholderStyle: AppText.body.copyWith(
                color: AppColors.secondary.withValues(alpha: 0.6),
              ),
              style: AppText.body,
              decoration: null,
              padding: const EdgeInsets.symmetric(vertical: 10),
              keyboardType: keyboardType,
              textCapitalization: capitalization,
              minLines: 1,
              maxLines: maxLines,
              autofocus: autofocus,
            ),
          ),
        ],
      ),
    );
  }
}
