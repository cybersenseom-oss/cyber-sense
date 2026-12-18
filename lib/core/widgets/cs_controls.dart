import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../config/theme/app_colors.dart';
import '../constants/country_codes.dart';
import '../extensions/context_x.dart';
import '../utils/phone.dart';

class CsButton extends StatelessWidget {
  const CsButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.filled = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final child = loading
        ? const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
          )
        : Text(label);
    final style = FilledButton.styleFrom(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.45),
      disabledForegroundColor: Colors.white,
      minimumSize: const Size.fromHeight(54),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: context.text.labelLarge?.copyWith(color: Colors.white),
    );
    if (!filled) {
      return OutlinedButton(
        onPressed: loading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size.fromHeight(54),
          side: const BorderSide(color: AppColors.primary, width: 1.4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: context.text.labelLarge?.copyWith(color: AppColors.primary),
        ),
        child: loading
            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))
            : Text(label, style: const TextStyle(color: AppColors.primary)),
      );
    }
    return FilledButton(onPressed: loading ? null : onPressed, style: style, child: child);
  }
}

class CsTextField extends StatelessWidget {
  const CsTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.obscure = false,
    this.suffix,
    this.suffixText,
    this.suffixStyle,
    this.prefix,
    this.autofillHints,
    this.onSubmitted,
    this.enabled = true,
    this.maxLength,
    this.inputFormatters,
    this.autovalidateMode,
    this.errorStyle,
    this.focusNode,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.textColor,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscure;
  final Widget? suffix;
  final String? suffixText;
  final TextStyle? suffixStyle;
  final Widget? prefix;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final AutovalidateMode? autovalidateMode;
  final TextStyle? errorStyle;
  final FocusNode? focusNode;
  final bool autocorrect;
  final bool enableSuggestions;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = textColor ?? (dark ? const Color(0xFFF9FAFB) : const Color(0xFF0B1F33));
    final hintColor = dark ? const Color(0xFF9CA3AF) : const Color(0xFF7B8995);
    return TextFormField(
      style: context.fieldStyle(color: ink),
      cursorColor: dark ? const Color(0xFF7DCFCB) : const Color(0xFF159F9F),
      focusNode: focusNode,
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      obscureText: obscure,
      autocorrect: autocorrect,
      enableSuggestions: enableSuggestions,
      smartDashesType: autocorrect ? SmartDashesType.enabled : SmartDashesType.disabled,
      smartQuotesType: autocorrect ? SmartQuotesType.enabled : SmartQuotesType.disabled,
      enabled: enabled,
      autofillHints: autofillHints,
      onFieldSubmitted: onSubmitted,
      maxLength: maxLength,
      inputFormatters: inputFormatters,
      autovalidateMode: autovalidateMode,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: TextStyle(color: hintColor, fontWeight: FontWeight.w500),
        floatingLabelStyle: TextStyle(color: dark ? const Color(0xFF7DCFCB) : const Color(0xFF159F9F), fontWeight: FontWeight.w600),
        hintStyle: TextStyle(color: hintColor, fontWeight: FontWeight.w500),
        suffixIcon: suffix,
        suffixText: suffixText,
        suffixStyle: suffixStyle ?? context.fieldStyle(color: ink),
        prefixIcon: prefix,
        counterText: maxLength == null ? null : '',
        errorStyle: errorStyle,
        errorMaxLines: 2,
      ),
    );
  }
}

class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.validator,
    this.textInputAction,
    this.autofillHints,
    this.onSubmitted,
    this.prefix,
    this.focusNode,
    this.autovalidateMode,
    this.inputFormatters,
  });

  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;
  final Widget? prefix;
  final FocusNode? focusNode;
  final AutovalidateMode? autovalidateMode;
  final List<TextInputFormatter>? inputFormatters;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return CsTextField(
      controller: widget.controller,
      label: widget.label,
      validator: widget.validator,
      obscure: _hidden,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      onSubmitted: widget.onSubmitted,
      prefix: widget.prefix,
      focusNode: widget.focusNode,
      autovalidateMode: widget.autovalidateMode,
      inputFormatters: widget.inputFormatters,
      autocorrect: false,
      enableSuggestions: false,
      suffix: IconButton(
        tooltip: _hidden ? s.showPassword : s.hidePassword,
        onPressed: () => setState(() => _hidden = !_hidden),
        icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
      ),
    );
  }
}

class PhoneField extends StatefulWidget {
  const PhoneField({
    super.key,
    required this.controller,
    required this.country,
    this.onCountry,
    this.validator,
    this.enabled = true,
    this.compact = false,
    this.selectable = true,
    this.maxLength,
    this.digitsOnly = false,
    this.autovalidateMode,
    this.errorStyle,
    this.helper,
  });

  final TextEditingController controller;
  final CountryDial country;
  final ValueChanged<CountryDial>? onCountry;
  final String? Function(String?)? validator;
  final bool enabled;
  final bool compact;
  final bool selectable;
  final int? maxLength;
  final bool digitsOnly;
  final AutovalidateMode? autovalidateMode;
  final TextStyle? errorStyle;
  final String? helper;

  @override
  State<PhoneField> createState() => _PhoneFieldState();
}

class _PhoneFieldState extends State<PhoneField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _focus.removeListener(_refresh);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final dial = arabic ? toArabicDigits(widget.country.dial) : widget.country.dial;
    final label = '${widget.country.flag}  $dial';
    _showDigits(widget.controller, arabic);
    final field = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: widget.selectable ? (widget.compact ? 124 : 118) : (widget.compact ? 108 : 118),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: widget.enabled && widget.selectable ? () => _pick(context) : null,
            child: InputDecorator(
              decoration: InputDecoration(labelText: widget.compact ? null : s.country),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(label, style: context.text.bodyLarge),
                    if (widget.selectable && widget.compact) const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: CsTextField(
              controller: widget.controller,
              focusNode: _focus,
              label: s.phoneNumber,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              validator: widget.validator,
              enabled: widget.enabled,
              maxLength: widget.maxLength,
              autovalidateMode: widget.autovalidateMode,
              errorStyle: widget.errorStyle,
              inputFormatters: [
                LocaleDigitsFormatter(arabic: arabic, digitsOnly: widget.digitsOnly, maxLength: widget.maxLength),
              ],
              prefix: const Icon(Icons.phone_outlined),
            ),
          ),
        ),
      ],
    );
    final helper = widget.helper;
    if (helper == null) return field;
    final show = _focus.hasFocus;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        field,
        AnimatedSize(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            opacity: show ? 1 : 0,
            child: show
                ? Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(helper, style: const TextStyle(color: AppColors.lightTextSecondary, fontSize: 12.5, height: 1.3, fontWeight: FontWeight.w500)),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ),
      ],
    );
  }

  Future<void> _pick(BuildContext context) async {
    final selected = await showModalBottomSheet<CountryDial>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => const _CountrySheet(),
    );
    if (selected != null) widget.onCountry?.call(selected);
  }
}

class _CountrySheet extends StatefulWidget {
  const _CountrySheet();

  @override
  State<_CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<_CountrySheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final language = Localizations.localeOf(context).languageCode;
    final items = countries.where((item) {
      final q = _query.trim().toLowerCase();
      if (q.isEmpty) return true;
      return item.nameEn.toLowerCase().contains(q) || item.nameAr.contains(_query.trim()) || item.dial.contains(q) || item.iso.toLowerCase().contains(q);
    }).toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.62,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: TextField(
                style: context.fieldStyle(),
                cursorColor: context.ink,
                decoration: InputDecoration(hintText: s.searchCountry, prefixIcon: const Icon(Icons.search)),
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  return ListTile(
                    leading: Text(item.flag, style: const TextStyle(fontSize: 22)),
                    title: Text(item.name(language)),
                    trailing: Text(language == 'ar' ? toArabicDigits(item.dial) : item.dial, style: context.text.titleSmall),
                    onTap: () => Navigator.pop(context, item),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class OtpBoxes extends StatelessWidget {
  const OtpBoxes({super.key, required this.controller, this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    _showDigits(controller, arabic);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        maxLength: 6,
        autofocus: true,
        textAlign: TextAlign.center,
        style: context.fieldStyle(size: 28).copyWith(letterSpacing: 16),
        decoration: const InputDecoration(counterText: '', hintText: '••••••'),
        inputFormatters: [LocaleDigitsFormatter(arabic: arabic, digitsOnly: true, maxLength: 6)],
        onChanged: (value) => onChanged?.call(digitsOnly(value)),
      ),
    );
  }
}

class LocaleDigitsFormatter extends TextInputFormatter {
  const LocaleDigitsFormatter({required this.arabic, this.digitsOnly = false, this.maxLength});

  final bool arabic;
  final bool digitsOnly;
  final int? maxLength;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var text = toWesternDigits(newValue.text);
    if (digitsOnly) text = text.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly && maxLength != null && text.length > maxLength!) text = text.substring(0, maxLength!);
    final shown = arabic ? toArabicDigits(text) : text;
    final cursorEnd = newValue.selection.end.clamp(0, newValue.text.length);
    final cursorBase = toWesternDigits(newValue.text.substring(0, cursorEnd));
    final cursor = (digitsOnly ? cursorBase.replaceAll(RegExp(r'\D'), '') : cursorBase).length;
    final offset = cursor > shown.length ? shown.length : cursor;
    return TextEditingValue(text: shown, selection: TextSelection.collapsed(offset: offset));
  }
}

void _showDigits(TextEditingController controller, bool arabic) {
  final shown = arabic ? toArabicDigits(controller.text) : toWesternDigits(controller.text);
  if (controller.text == shown) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (controller.text == shown) return;
    controller.value = TextEditingValue(text: shown, selection: TextSelection.collapsed(offset: shown.length));
  });
}

class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({super.key, required this.name, this.size = 48});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
    String glyph(String word) => word.isEmpty ? '' : String.fromCharCode(word.runes.first);
    final letters = parts.isEmpty
        ? '?'
        : parts.length == 1
            ? glyph(parts.first)
            : '${glyph(parts.first)}${glyph(parts.last)}';
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.isDark ? AppColors.darkTint : AppColors.primarySurface,
        shape: BoxShape.circle,
      ),
      child: Text(letters.toUpperCase(), style: context.text.titleMedium?.copyWith(color: context.isDark ? AppColors.iconActiveDark : AppColors.primary)),
    );
  }
}
