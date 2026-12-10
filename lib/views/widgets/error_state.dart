import 'package:material_ui/material_ui.dart';
import 'package:kasirku/theme/app_colors.dart';
import 'package:kasirku/theme/app_theme.dart';
import 'package:kasirku/views/widgets/neubrutal_button.dart';
import 'package:kasirku/views/widgets/neubrutal_card.dart';

/// Soft Neubrutalism full error state with asymmetric card framing,
/// clear Indonesian error messaging, and a `#F7C325` retry CTA button.
class ErrorState extends StatelessWidget {
  const ErrorState({
    super.key,
    this.title = 'Terjadi Kesalahan',
    required this.message,
    this.icon = Icons.error_outline_rounded,
    this.retryLabel = 'Coba Lagi',
    this.onRetry,
    this.padding = const EdgeInsets.all(AppSpacing.screenMargin),
  });

  final String title;
  final String message;
  final IconData icon;
  final String retryLabel;
  final VoidCallback? onRetry;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Center(
        child: NeubrutalCard(
          color: AppColors.surface,
          radius: AppBorders.radiusXl,
          sharpCorner: NeubrutalSharpCorner.topRight,
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppColors.tertiaryContainer,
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
              if (onRetry != null) ...[
                const SizedBox(height: AppSpacing.lg),
                NeubrutalButton(
                  label: retryLabel,
                  leadingIcon: Icons.refresh_rounded,
                  onPressed: onRetry,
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

/// Compact full-pill status banner for offline mode or inline error warnings.
/// Example: "Mode Offline — Transaksi disimpan lokal".
class KasirkuStatusBanner extends StatelessWidget {
  const KasirkuStatusBanner({
    super.key,
    required this.message,
    this.icon = Icons.cloud_off_rounded,
    this.backgroundColor = AppColors.primaryFixed,
    this.actionLabel,
    this.onAction,
  });

  const KasirkuStatusBanner.offline({
    super.key,
    this.message = 'Mode Offline — Transaksi disimpan lokal',
    this.actionLabel,
    this.onAction,
  })  : icon = Icons.wifi_off_rounded,
        backgroundColor = AppColors.primaryFixed;

  const KasirkuStatusBanner.error({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
  })  : icon = Icons.warning_amber_rounded,
        backgroundColor = AppColors.tertiaryContainer;

  final String message;
  final IconData icon;
  final Color backgroundColor;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AppBorders.pill,
        border: Border.all(
          color: AppColors.border,
          width: AppBorders.width,
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.ink),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.labelSm.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(width: AppSpacing.sm),
            GestureDetector(
              onTap: onAction,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppBorders.pill,
                  border: Border.all(
                    color: AppColors.border,
                    width: AppBorders.width,
                  ),
                ),
                child: Text(
                  actionLabel!,
                  style: AppTextStyles.labelSm.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
