import 'package:material_ui/material_ui.dart';
import 'package:kasirku/theme/app_colors.dart';

/// Flat 1px dashed divider supporting both horizontal and vertical orientations.
/// Used to separate product metadata, cart rows, and thermal receipt sections.
class DashedDivider extends StatelessWidget {
  const DashedDivider({
    super.key,
    this.axis = Axis.horizontal,
    this.color = AppColors.dashedDivider,
    this.strokeWidth = 1.0,
    this.dashLength = 5.0,
    this.dashGap = 4.0,
    this.length,
    this.margin,
  });

  final Axis axis;
  final Color color;
  final double strokeWidth;
  final double dashLength;
  final double dashGap;
  final double? length;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final Widget painter = RepaintBoundary(
      child: axis == Axis.horizontal
          ? SizedBox(
              width: length ?? double.infinity,
              height: strokeWidth,
              child: CustomPaint(
                painter: _DashedLinePainter(
                  axis: axis,
                  color: color,
                  strokeWidth: strokeWidth,
                  dashLength: dashLength,
                  dashGap: dashGap,
                ),
              ),
            )
          : SizedBox(
              width: strokeWidth,
              height: length ?? double.infinity,
              child: CustomPaint(
                painter: _DashedLinePainter(
                  axis: axis,
                  color: color,
                  strokeWidth: strokeWidth,
                  dashLength: dashLength,
                  dashGap: dashGap,
                ),
              ),
            ),
    );

    if (margin != null) {
      return Padding(padding: margin!, child: painter);
    }
    return painter;
  }
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter({
    required this.axis,
    required this.color,
    required this.strokeWidth,
    required this.dashLength,
    required this.dashGap,
  });

  final Axis axis;
  final Color color;
  final double strokeWidth;
  final double dashLength;
  final double dashGap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.butt;

    final maxExtent = axis == Axis.horizontal ? size.width : size.height;
    double cursor = 0;

    while (cursor < maxExtent) {
      final end = (cursor + dashLength).clamp(0.0, maxExtent);
      if (axis == Axis.horizontal) {
        final y = size.height / 2;
        canvas.drawLine(Offset(cursor, y), Offset(end, y), paint);
      } else {
        final x = size.width / 2;
        canvas.drawLine(Offset(x, cursor), Offset(x, end), paint);
      }
      cursor += dashLength + dashGap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) {
    return axis != oldDelegate.axis ||
        color != oldDelegate.color ||
        strokeWidth != oldDelegate.strokeWidth ||
        dashLength != oldDelegate.dashLength ||
        dashGap != oldDelegate.dashGap;
  }
}
