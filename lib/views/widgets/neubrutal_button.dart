import 'package:material_ui/material_ui.dart';
import 'package:kasirku/theme/app_colors.dart';
import 'package:kasirku/theme/app_theme.dart';

/// Semantic color variants for [NeubrutalButton].
/// All variants strictly enforce `#1A1A1A` text & icon contrast (WCAG AA).
enum NeubrutalButtonVariant {
  primary, // Marigold Yellow #F7C325
  secondary, // Pure White #FFFFFF
  blue, // Cerulean Blue #48B5E0
  orange, // Coral Orange #EF7D4B
  success, // Success Green #6ECB63
}

/// Full-pill Soft Neubrutalism CTA button with crisp `1.5px #1A1A1A` border,
/// minimum 44px touch target, zero blurred shadow, and subtle tap scale feedback.
class NeubrutalButton extends StatefulWidget {
  const NeubrutalButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = NeubrutalButtonVariant.primary,
    this.leadingIcon,
    this.leadingWidget,
    this.trailingIcon,
    this.isLoading = false,
    this.isFullWidth = false,
    this.minHeight = AppSpacing.minTouchTarget,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
    this.textStyle,
  });

  final String label;
  final VoidCallback? onPressed;
  final NeubrutalButtonVariant variant;
  final IconData? leadingIcon;
  final Widget? leadingWidget;
  final IconData? trailingIcon;
  final bool isLoading;
  final bool isFullWidth;
  final double minHeight;
  final EdgeInsetsGeometry padding;
  final TextStyle? textStyle;

  @override
  State<NeubrutalButton> createState() => _NeubrutalButtonState();
}

class _NeubrutalButtonState extends State<NeubrutalButton> {
  bool _isPressed = false;

  bool get _isEnabled => widget.onPressed != null && !widget.isLoading;

  Color _resolveFillColor() {
    if (!_isEnabled) return AppColors.surfaceContainerHigh;
    if (_isPressed) {
      return switch (widget.variant) {
        NeubrutalButtonVariant.primary => AppColors.primaryHover,
        NeubrutalButtonVariant.secondary => AppColors.surfaceContainer,
        NeubrutalButtonVariant.blue => const Color(0xFF39A2CB),
        NeubrutalButtonVariant.orange => const Color(0xFFDC6B3A),
        NeubrutalButtonVariant.success => const Color(0xFF5CBA52),
      };
    }
    return switch (widget.variant) {
      NeubrutalButtonVariant.primary => AppColors.primary,
      NeubrutalButtonVariant.secondary => AppColors.surface,
      NeubrutalButtonVariant.blue => AppColors.secondary,
      NeubrutalButtonVariant.orange => AppColors.tertiary,
      NeubrutalButtonVariant.success => AppColors.success,
    };
  }

  @override
  Widget build(BuildContext context) {
    final foregroundColor = _isEnabled ? AppColors.ink : AppColors.textSecondary;
    final resolvedTextStyle = (widget.textStyle ?? AppTextStyles.labelLg)
        .copyWith(color: foregroundColor);

    final buttonChild = AnimatedScale(
      scale: _isPressed && _isEnabled ? 0.97 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        constraints: BoxConstraints(
          minWidth: widget.isFullWidth ? double.infinity : AppSpacing.minTouchTarget,
          minHeight: widget.minHeight,
        ),
        padding: widget.padding,
        decoration: BoxDecoration(
          color: _resolveFillColor(),
          borderRadius: AppBorders.pill,
          border: Border.all(
            color: _isEnabled ? AppColors.border : AppColors.borderMuted,
            width: AppBorders.width,
          ),
        ),
        child: Row(
          mainAxisSize: widget.isFullWidth ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.isLoading) ...[
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  valueColor: AlwaysStoppedAnimation<Color>(foregroundColor),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
            ] else if (widget.leadingWidget != null) ...[
              widget.leadingWidget!,
              const SizedBox(width: AppSpacing.sm),
            ] else if (widget.leadingIcon != null) ...[
              Icon(widget.leadingIcon, size: 20, color: foregroundColor),
              const SizedBox(width: AppSpacing.sm),
            ],
            Flexible(
              child: Text(
                widget.label,
                style: resolvedTextStyle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
            if (!widget.isLoading && widget.trailingIcon != null) ...[
              const SizedBox(width: AppSpacing.sm),
              Icon(widget.trailingIcon, size: 18, color: foregroundColor),
            ],
          ],
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: _isEnabled,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _isEnabled ? (_) => setState(() => _isPressed = true) : null,
        onTapUp: _isEnabled ? (_) => setState(() => _isPressed = false) : null,
        onTapCancel: _isEnabled ? () => setState(() => _isPressed = false) : null,
        onTap: _isEnabled ? widget.onPressed : null,
        child: buttonChild,
      ),
    );
  }
}
