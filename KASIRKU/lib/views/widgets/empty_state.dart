import 'package:material_ui/material_ui.dart';
import 'package:kasirku/theme/app_colors.dart';
import 'package:kasirku/theme/app_theme.dart';
import 'package:kasirku/views/widgets/neubrutal_button.dart';
import 'package:kasirku/views/widgets/neubrutal_card.dart';

/// Soft Neubrutalism empty state using an asymmetric `#FFFFFF` card,
/// a 48px outline icon, concise Indonesian copy, and an optional `#F7C325` CTA.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.iconBackground = AppColors.primaryFixed,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.padding = const EdgeInsets.all(AppSpacing.screenMargin),
  });

  final String title;
  final String message;
  final IconData icon;
  final Color iconBackground;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Center(
        child: NeubrutalCard(
          radius: AppBorders.radiusXl,
          sharpCorner: NeubrutalSharpCorner.topRight,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: iconBackground,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.border,
                    width: AppBorders.width,
                  ),
                ),
                child: Icon(
                  icon,
                  size: 48,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                title,
                style: AppTextStyles.h2,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                style: AppTextStyles.bodyMd.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: AppSpacing.lg),
                NeubrutalButton(
                  label: actionLabel!,
                  leadingIcon: actionIcon,
                  onPressed: onAction,
                  variant: NeubrutalButtonVariant.primary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
