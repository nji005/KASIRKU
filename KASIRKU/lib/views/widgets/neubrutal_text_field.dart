import 'package:kasirku/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Soft Neubrutalism labeled text form field (`14px` radius, `1.5px #1A1A1A`
/// solid border, optional `#6ECB63` green checkmark validation badge, and
/// password visibility toggle).
///
/// Reads typography from `Theme.of(context).textTheme` and uses `const` borders
/// to keep keyboard-open frame times smooth.
class NeubrutalTextField extends StatelessWidget {
  const NeubrutalTextField({
    super.key,
    required this.label,
    required this.controller,
    this.focusNode,
    this.hintText,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.showValidBadge = false,
    this.suffixWidget,
    this.onToggleObscure,
    this.onFieldSubmitted,
    this.prefixIcon,
    this.autofillHints,
    this.enabled = true,
  });

  final String label;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String? hintText;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final bool showValidBadge;
  final Widget? suffixWidget;
  final VoidCallback? onToggleObscure;
  final ValueChanged<String>? onFieldSubmitted;
  final IconData? prefixIcon;
  final Iterable<String>? autofillHints;
  final bool enabled;

  static const BorderRadius _fieldRadius = BorderRadius.all(
    Radius.circular(14),
  );

  static const OutlineInputBorder _enabledBorder = OutlineInputBorder(
    borderRadius: _fieldRadius,
    borderSide: AppBorders.solid,
  );

  static const OutlineInputBorder _focusedBorder = OutlineInputBorder(
    borderRadius: _fieldRadius,
    borderSide: AppBorders.solidThick,
  );

  static const OutlineInputBorder _errorBorder = OutlineInputBorder(
    borderRadius: _fieldRadius,
    borderSide: BorderSide(
      color: AppColors.error,
      width: AppBorders.width,
    ),
  );

  static const OutlineInputBorder _focusedErrorBorder = OutlineInputBorder(
    borderRadius: _fieldRadius,
    borderSide: BorderSide(
      color: AppColors.error,
      width: AppBorders.widthThick,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          validator: validator,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          obscureText: obscureText,
          autofillHints: autofillHints,
          enabled: enabled,
          onFieldSubmitted: onFieldSubmitted,
          style: textTheme.bodyMedium?.copyWith(color: AppColors.ink),
          cursorColor: AppColors.ink,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            prefixIcon: prefixIcon != null
                ? Icon(prefixIcon, size: 20, color: AppColors.ink)
                : null,
            suffixIcon: suffixWidget ?? _buildSuffix(),
            suffixIconConstraints: const BoxConstraints(
              minWidth: 44,
              minHeight: 44,
            ),
            border: _enabledBorder,
            enabledBorder: _enabledBorder,
            focusedBorder: _focusedBorder,
            errorBorder: _errorBorder,
            focusedErrorBorder: _focusedErrorBorder,
            errorMaxLines: 2,
          ),
        ),
      ],
    );
  }

  Widget? _buildSuffix() {
    if (onToggleObscure != null && showValidBadge) {
      return Padding(
        padding: const EdgeInsets.only(right: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const NeubrutalValidCheckBadge(),
            IconButton(
              onPressed: onToggleObscure,
              tooltip: obscureText
                  ? 'Tampilkan kata sandi'
                  : 'Sembunyikan kata sandi',
              icon: Icon(
                obscureText
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 20,
                color: AppColors.ink,
              ),
            ),
          ],
        ),
      );
    }

    if (onToggleObscure != null) {
      return IconButton(
        onPressed: onToggleObscure,
        tooltip: obscureText
            ? 'Tampilkan kata sandi'
            : 'Sembunyikan kata sandi',
        icon: Icon(
          obscureText
              ? Icons.visibility_outlined
              : Icons.visibility_off_outlined,
          size: 20,
          color: AppColors.ink,
        ),
      );
    }

    if (showValidBadge) {
      return const Padding(
        padding: EdgeInsets.only(right: 10),
        child: Center(
          widthFactor: 1,
          child: NeubrutalValidCheckBadge(),
        ),
      );
    }

    return null;
  }
}

/// Reusable `#6ECB63` green checkmark validation badge with `#1A1A1A` outline.
class NeubrutalValidCheckBadge extends StatelessWidget {
  const NeubrutalValidCheckBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Input valid',
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: AppColors.success,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: AppColors.border,
            width: AppBorders.width,
          ),
        ),
        child: const Icon(
          Icons.check_rounded,
          size: 18,
          color: AppColors.ink,
        ),
      ),
    );
  }
}
