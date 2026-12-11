import 'package:material_ui/material_ui.dart';
import 'package:kasirku/theme/app_colors.dart';

/// Which corner should remain sharp (0px) for the signature asymmetric pillowy shape.
enum NeubrutalSharpCorner {
  none,
  topLeft,
  topRight,
  bottomLeft,
  bottomRight,
}

/// Strictly flat Soft Neubrutalism card with crisp solid `#1A1A1A` borders
/// and optional asymmetric corner radius (3 rounded corners + 1 sharp 0px corner).
class NeubrutalCard extends StatelessWidget {
  const NeubrutalCard({
    super.key,
    required this.child,
    this.color = AppColors.surface,
    this.borderColor = AppColors.border,
    this.borderWidth = AppBorders.width,
    this.radius = AppBorders.radiusLg,
    this.sharpCorner = NeubrutalSharpCorner.none,
    this.borderRadius,
    this.padding = const EdgeInsets.all(AppSpacing.cardPadding),
    this.margin,
    this.width,
    this.height,
    this.bottomLipColor,
    this.bottomLipWidth = AppBorders.searchLipWidth,
    this.onTap,
    this.clipBehavior = Clip.antiAlias,
  });

  final Widget child;
  final Color color;
  final Color borderColor;
  final double borderWidth;
  final double radius;
  final NeubrutalSharpCorner sharpCorner;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final Color? bottomLipColor;
  final double bottomLipWidth;
  final VoidCallback? onTap;
  final Clip clipBehavior;

  BorderRadius _resolveBorderRadius() {
    if (borderRadius != null) return borderRadius!;
    final r = Radius.circular(radius);
    return switch (sharpCorner) {
      NeubrutalSharpCorner.none => BorderRadius.all(r),
      NeubrutalSharpCorner.topLeft => BorderRadius.only(
          topLeft: Radius.zero,
          topRight: r,
          bottomLeft: r,
          bottomRight: r,
        ),
      NeubrutalSharpCorner.topRight => BorderRadius.only(
          topLeft: r,
          topRight: Radius.zero,
          bottomLeft: r,
          bottomRight: r,
        ),
      NeubrutalSharpCorner.bottomLeft => BorderRadius.only(
          topLeft: r,
          topRight: r,
          bottomLeft: Radius.zero,
          bottomRight: r,
        ),
      NeubrutalSharpCorner.bottomRight => BorderRadius.only(
          topLeft: r,
          topRight: r,
          bottomLeft: r,
          bottomRight: Radius.zero,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final resolvedRadius = _resolveBorderRadius();

    Widget content = Padding(
      padding: padding,
      child: child,
    );

    if (onTap != null) {
      content = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: resolvedRadius,
          splashColor: AppColors.primaryFixed.withValues(alpha: 0.45),
          highlightColor: Colors.transparent,
          child: content,
        ),
      );
    }

    final Widget card = Container(
      width: width,
      height: height,
      margin: bottomLipColor == null ? margin : null,
      clipBehavior: clipBehavior,
      decoration: BoxDecoration(
        color: color,
        borderRadius: resolvedRadius,
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: content,
    );

    if (bottomLipColor != null) {
      return Container(
        margin: margin,
        padding: EdgeInsets.only(bottom: bottomLipWidth),
        decoration: BoxDecoration(
          color: bottomLipColor,
          borderRadius: resolvedRadius,
        ),
        child: card,
      );
    }

    return card;
  }
}
