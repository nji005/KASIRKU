import 'package:material_ui/material_ui.dart';

/// Design tokens for KASIRKU (Soft Neubrutalism + Retro-Pop Flat UI).
/// Source of truth: docs/ui_reference/stitch_kasirku_mobile_pos/retro_pop_neubrutalist_pos/DESIGN.md
abstract final class AppColors {
  // Brand & Semantic Fills
  static const Color primary = Color(0xFFF7C325); // Marigold Yellow
  static const Color primaryHover = Color(0xFFE5B014);
  static const Color primaryFixed = Color(0xFFFFDF94);
  static const Color primaryFixedDim = Color(0xFFF3C020);

  static const Color secondary = Color(0xFF48B5E0); // Cerulean Blue
  static const Color secondaryContainer = Color(0xFF6BD3FF);
  static const Color secondaryFixed = Color(0xFFBEE9FF);

  static const Color tertiary = Color(0xFFEF7D4B); // Coral Orange
  static const Color tertiaryContainer = Color(0xFFFFBA9F);
  static const Color tertiaryFixed = Color(0xFFFFDBCE);

  // Neutral Surfaces & Canvas
  static const Color background = Color(0xFFF7F7F7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceBright = Color(0xFFFCF9F8);
  static const Color surfaceContainerLow = Color(0xFFF6F3F2);
  static const Color surfaceContainer = Color(0xFFF0EDED);
  static const Color surfaceContainerHigh = Color(0xFFEAE7E7);
  static const Color surfaceContainerHighest = Color(0xFFE5E2E1);

  // Ink, Typography & Borders (Strict WCAG AA on colored fills)
  static const Color ink = Color(0xFF1A1A1A);
  static const Color border = ink;
  static const Color textPrimary = ink;
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color borderMuted = Color(0xFFD1D5DB);
  static const Color dashedDivider = Color(0xFF9CA3AF);

  // Status Colors
  static const Color success = Color(0xFF6ECB63);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFE11D48);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onError = Color(0xFFFFFFFF);
}

/// Spacing rhythm (4px / 8px grid) from DESIGN.md.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;

  static const double screenMargin = 16;
  static const double gutter = 12;
  static const double cardPadding = 14;
  static const double minTouchTarget = 44;

  /// Minimum extra bottom padding on scrollable screens so content clears
  /// the sticky cart bar and floating bottom navigation dock.
  static const double scrollBottomClearance = 160;
}

/// Stroke widths & corner radii from DESIGN.md.
abstract final class AppBorders {
  static const double width = 1.5;
  static const double widthThick = 2.0;
  static const double searchLipWidth = 3.0;

  static const double radiusSm = 4;
  static const double radiusDefault = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 24;
  static const double radiusFull = 9999;

  static const BorderSide solid = BorderSide(
    color: AppColors.border,
    width: width,
  );

  static const BorderSide solidThick = BorderSide(
    color: AppColors.border,
    width: widthThick,
  );

  static const BorderRadius pill = BorderRadius.all(
    Radius.circular(radiusFull),
  );

  static const BorderRadius card = BorderRadius.all(
    Radius.circular(radiusLg),
  );

  static const BorderRadius thumbnail = BorderRadius.all(
    Radius.circular(radiusMd),
  );

  /// 24px 0px 24px 24px — primary checkout/cart/auth framing containers.
  static const BorderRadius asymmetricTopRightSharp = BorderRadius.only(
    topLeft: Radius.circular(radiusXl),
    topRight: Radius.zero,
    bottomLeft: Radius.circular(radiusXl),
    bottomRight: Radius.circular(radiusXl),
  );

  /// 24px 24px 0px 24px — top header bar container.
  static const BorderRadius asymmetricBottomRightSharp = BorderRadius.only(
    topLeft: Radius.circular(radiusXl),
    topRight: Radius.circular(radiusXl),
    bottomLeft: Radius.circular(radiusXl),
    bottomRight: Radius.zero,
  );

  static const BorderRadius asymmetricBottomLeftSharp = BorderRadius.only(
    topLeft: Radius.circular(radiusXl),
    topRight: Radius.circular(radiusXl),
    bottomLeft: Radius.zero,
    bottomRight: Radius.circular(radiusXl),
  );

  static const BorderRadius asymmetricTopLeftSharp = BorderRadius.only(
    topLeft: Radius.zero,
    topRight: Radius.circular(radiusXl),
    bottomLeft: Radius.circular(radiusXl),
    bottomRight: Radius.circular(radiusXl),
  );
}
