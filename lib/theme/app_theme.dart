import 'package:google_fonts/google_fonts.dart';
import 'package:kasirku/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Cached typography tokens mapped from DESIGN.md.
/// Uses `static final` so `GoogleFonts` style construction happens once instead of
/// per-frame during keyboard or scroll animations.
abstract final class AppTextStyles {
  static const List<FontFeature> tabularFeatures = [
    FontFeature.tabularFigures(),
  ];

  static final TextStyle displayBrand = GoogleFonts.plusJakartaSans(
    fontSize: 22,
    fontWeight: FontWeight.w800,
    height: 25 / 22,
    letterSpacing: -0.44,
    color: AppColors.textPrimary,
  );

  static final TextStyle headlineLg = GoogleFonts.plusJakartaSans(
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 38 / 32,
    letterSpacing: -0.64,
    color: AppColors.textPrimary,
  );

  static final TextStyle headlineLgMobile = GoogleFonts.plusJakartaSans(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 29 / 24,
    letterSpacing: -0.36,
    color: AppColors.textPrimary,
  );

  static final TextStyle h1 = headlineLgMobile;

  static final TextStyle h2 = GoogleFonts.plusJakartaSans(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    height: 23 / 18,
    color: AppColors.textPrimary,
  );

  static final TextStyle priceLg = GoogleFonts.plusJakartaSans(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 26 / 22,
    color: AppColors.textPrimary,
    fontFeatures: tabularFeatures,
  );

  static final TextStyle priceMd = GoogleFonts.plusJakartaSans(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    height: 23 / 18,
    color: AppColors.textPrimary,
    fontFeatures: tabularFeatures,
  );

  static final TextStyle bodyLg = GoogleFonts.plusJakartaSans(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    height: 24 / 16,
    color: AppColors.textPrimary,
  );

  static final TextStyle bodyMd = GoogleFonts.plusJakartaSans(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 21 / 14,
    color: AppColors.textPrimary,
  );

  static final TextStyle bodySm = GoogleFonts.plusJakartaSans(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 18 / 13,
    color: AppColors.textPrimary,
  );

  static final TextStyle labelLg = GoogleFonts.plusJakartaSans(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    height: 18 / 14,
    color: AppColors.textPrimary,
  );

  static final TextStyle labelSm = GoogleFonts.plusJakartaSans(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 16 / 12,
    color: AppColors.textPrimary,
  );

  static final TextStyle monoMd = GoogleFonts.jetBrainsMono(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 18 / 13,
    color: AppColors.textPrimary,
    fontFeatures: tabularFeatures,
  );

  static final TextStyle monoSm = GoogleFonts.jetBrainsMono(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 16 / 12,
    color: AppColors.textPrimary,
    fontFeatures: tabularFeatures,
  );
}

/// Strictly flat Soft Neubrutalism Material theme for KASIRKU (cached once).
abstract final class AppTheme {
  static ThemeData? _cachedLightTheme;

  static ThemeData get lightTheme => _cachedLightTheme ??= _buildLightTheme();

  static ThemeData _buildLightTheme() {
    final baseTextTheme = GoogleFonts.plusJakartaSansTextTheme().apply(
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    );

    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primary,
      onPrimary: AppColors.ink,
      primaryContainer: AppColors.primaryFixed,
      onPrimaryContainer: AppColors.ink,
      secondary: AppColors.secondary,
      onSecondary: AppColors.ink,
      secondaryContainer: AppColors.secondaryContainer,
      onSecondaryContainer: AppColors.ink,
      tertiary: AppColors.tertiary,
      onTertiary: AppColors.ink,
      tertiaryContainer: AppColors.tertiaryContainer,
      onTertiaryContainer: AppColors.ink,
      error: AppColors.error,
      onError: AppColors.onError,
      errorContainer: AppColors.errorContainer,
      onErrorContainer: AppColors.ink,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      surfaceContainerLowest: AppColors.surface,
      surfaceContainerLow: AppColors.surfaceContainerLow,
      surfaceContainer: AppColors.surfaceContainer,
      surfaceContainerHigh: AppColors.surfaceContainerHigh,
      surfaceContainerHighest: AppColors.surfaceContainerHighest,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.border,
      outlineVariant: AppColors.borderMuted,
      shadow: Colors.transparent,
      scrim: Color(0x801A1A1A),
      inverseSurface: AppColors.ink,
      onInverseSurface: AppColors.surface,
      inversePrimary: AppColors.primaryFixedDim,
      surfaceTint: Colors.transparent,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      splashColor: AppColors.primaryFixed.withValues(alpha: 0.45),
      highlightColor: Colors.transparent,
      textTheme: baseTextTheme.copyWith(
        displaySmall: AppTextStyles.headlineLg,
        headlineMedium: AppTextStyles.h1,
        headlineSmall: AppTextStyles.displayBrand,
        titleLarge: AppTextStyles.h2,
        titleMedium: AppTextStyles.bodyLg.copyWith(fontWeight: FontWeight.w700),
        titleSmall: AppTextStyles.labelLg,
        bodyLarge: AppTextStyles.bodyLg,
        bodyMedium: AppTextStyles.bodyMd,
        bodySmall: AppTextStyles.bodySm,
        labelLarge: AppTextStyles.labelLg,
        labelMedium: AppTextStyles.labelSm.copyWith(fontWeight: FontWeight.w700),
        labelSmall: AppTextStyles.labelSm,
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        centerTitle: true,
        titleTextStyle: AppTextStyles.h2,
        iconTheme: const IconThemeData(color: AppColors.ink, size: 22),
        shape: const Border(bottom: AppBorders.solid),
      ),
      cardTheme: const CardThemeData(
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        color: AppColors.surface,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppBorders.card,
          side: AppBorders.solid,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.ink,
          disabledBackgroundColor: AppColors.surfaceContainerHigh,
          disabledForegroundColor: AppColors.textSecondary,
          minimumSize: const Size(
            AppSpacing.minTouchTarget,
            AppSpacing.minTouchTarget,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          textStyle: AppTextStyles.labelLg,
          shape: const StadiumBorder(side: AppBorders.solid),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.ink,
          minimumSize: const Size(
            AppSpacing.minTouchTarget,
            AppSpacing.minTouchTarget,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          textStyle: AppTextStyles.labelLg,
          side: AppBorders.solid,
          shape: const StadiumBorder(),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.ink,
          minimumSize: const Size(
            AppSpacing.minTouchTarget,
            AppSpacing.minTouchTarget,
          ),
          textStyle: AppTextStyles.labelLg,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        disabledElevation: 0,
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.ink,
        shape: StadiumBorder(side: AppBorders.solid),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        hintStyle: AppTextStyles.bodyMd.copyWith(
          color: AppColors.textSecondary,
        ),
        labelStyle: AppTextStyles.labelLg,
        errorStyle: AppTextStyles.labelSm.copyWith(
          color: AppColors.error,
          fontWeight: FontWeight.w600,
        ),
        border: const OutlineInputBorder(
          borderRadius: AppBorders.pill,
          borderSide: AppBorders.solid,
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: AppBorders.pill,
          borderSide: AppBorders.solid,
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: AppBorders.pill,
          borderSide: AppBorders.solidThick,
        ),
        errorBorder: const OutlineInputBorder(
          borderRadius: AppBorders.pill,
          borderSide: BorderSide(color: AppColors.error, width: AppBorders.width),
        ),
        focusedErrorBorder: const OutlineInputBorder(
          borderRadius: AppBorders.pill,
          borderSide: BorderSide(
            color: AppColors.error,
            width: AppBorders.widthThick,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        elevation: 0,
        pressElevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.primary,
        disabledColor: AppColors.surfaceContainerHigh,
        labelStyle: AppTextStyles.bodyMd,
        secondaryLabelStyle: AppTextStyles.labelLg,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        side: AppBorders.solid,
        shape: const StadiumBorder(),
        showCheckmark: false,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary;
          }
          return AppColors.surface;
        }),
        checkColor: WidgetStateProperty.all(AppColors.ink),
        side: AppBorders.solid,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppBorders.radiusSm),
        ),
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.all(AppColors.ink),
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ),
      dialogTheme: const DialogThemeData(
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppBorders.asymmetricTopRightSharp,
          side: AppBorders.solid,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        elevation: 0,
        modalElevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppBorders.radiusXl),
          ),
          side: AppBorders.solid,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surface,
        contentTextStyle: AppTextStyles.bodyMd.copyWith(
          fontWeight: FontWeight.w600,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: AppBorders.card,
          side: AppBorders.solid,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.borderMuted,
        thickness: 1,
        space: 1,
      ),
      iconTheme: const IconThemeData(
        color: AppColors.ink,
        size: 22,
      ),
    );
  }
}
