import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:kasirku/theme/app_colors.dart';
import 'package:kasirku/theme/app_theme.dart';

/// Soft Neubrutalism flat loading skeleton with `1.5px dashed #9CA3AF` borders.
/// Strictly flat (zero shimmer gradients and zero blurred shadows).
class LoadingState extends StatefulWidget {
  const LoadingState({
    super.key,
    this.itemCount = 5,
    this.message,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.screenMargin,
      vertical: AppSpacing.md,
    ),
    this.isCompact = false,
  });

  /// Centered inline loading pill for modals or compact sections.
  const LoadingState.compact({
    super.key,
    this.message = 'Memuat data...',
  })  : itemCount = 0,
        padding = const EdgeInsets.all(AppSpacing.lg),
        isCompact = true;

  final int itemCount;
  final String? message;
  final EdgeInsetsGeometry padding;
  final bool isCompact;

  @override
  State<LoadingState> createState() => _LoadingStateState();
}

class _LoadingStateState extends State<LoadingState>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _opacity = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isCompact) {
      return Padding(
        padding: widget.padding,
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppBorders.pill,
              border: Border.all(
                color: AppColors.border,
                width: AppBorders.width,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.ink),
                  ),
                ),
                if (widget.message != null) ...[
                  const SizedBox(width: AppSpacing.md),
                  Text(
                    widget.message!,
                    style: AppTextStyles.labelLg,
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return FadeTransition(
      opacity: _opacity,
      child: ListView.separated(
        padding: widget.padding,
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemCount: widget.itemCount + (widget.message != null ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.gutter),
        itemBuilder: (context, index) {
          if (widget.message != null && index == 0) {
            return Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryFixed,
                  borderRadius: AppBorders.pill,
                  border: Border.all(
                    color: AppColors.border,
                    width: AppBorders.width,
                  ),
                ),
                child: Text(
                  widget.message!,
                  style: AppTextStyles.labelSm.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            );
          }
          return const _DashedSkeletonCard();
        },
      ),
    );
  }
}

class _DashedSkeletonCard extends StatelessWidget {
  const _DashedSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _DashedRoundedRectPainter(
        color: AppColors.dashedDivider,
        strokeWidth: AppBorders.width,
        radius: AppBorders.radiusLg,
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppBorders.card,
        ),
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: AppBorders.thumbnail,
                border: Border.all(color: AppColors.borderMuted),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 14,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(AppBorders.radiusSm),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    height: 12,
                    width: 110,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainer,
                      borderRadius: BorderRadius.circular(AppBorders.radiusSm),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Container(
              width: 78,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: AppBorders.pill,
                border: Border.all(color: AppColors.borderMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedRoundedRectPainter extends CustomPainter {
  const _DashedRoundedRectPainter({
    required this.color,
    required this.strokeWidth,
    required this.radius,
  });

  final Color color;
  final double strokeWidth;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        strokeWidth / 2,
        strokeWidth / 2,
        size.width - strokeWidth,
        size.height - strokeWidth,
      ),
      Radius.circular(radius),
    );

    final path = Path()..addRRect(rrect);
    const dashLength = 6.0;
    const dashGap = 4.0;

    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = (distance + dashLength).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashLength + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedRectPainter oldDelegate) {
    return color != oldDelegate.color ||
        strokeWidth != oldDelegate.strokeWidth ||
        radius != oldDelegate.radius;
  }
}
