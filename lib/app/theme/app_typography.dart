import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';

/// Editorial typography hierarchy for Shotti.
///
/// Uses bundled `PlusJakartaSans` for clean human warmth and geometric clarity
/// across screen titles, camera instructions, and labels, paired with
/// `JetBrainsMono` (`monoTelemetry`) exclusively for photographic telemetry
/// readouts (aspect ratios, opacity percentages, level angles, timers).
abstract final class AppTypography {
  static const String primaryFontFamily = 'PlusJakartaSans';
  static const String monoFontFamily = 'JetBrainsMono';

  static const TextTheme lightTextTheme = TextTheme(
    displayLarge: TextStyle(
      fontFamily: primaryFontFamily,
      fontSize: 34,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.8,
      color: AppColors.textPrimary,
      height: 1.12,
    ),
    displayMedium: TextStyle(
      fontFamily: primaryFontFamily,
      fontSize: 28,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.6,
      color: AppColors.textPrimary,
      height: 1.16,
    ),
    displaySmall: TextStyle(
      fontFamily: primaryFontFamily,
      fontSize: 24,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.45,
      color: AppColors.textPrimary,
      height: 1.22,
    ),
    headlineMedium: TextStyle(
      fontFamily: primaryFontFamily,
      fontSize: 21,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.35,
      color: AppColors.textPrimary,
      height: 1.28,
    ),
    headlineSmall: TextStyle(
      fontFamily: primaryFontFamily,
      fontSize: 18,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.25,
      color: AppColors.textPrimary,
      height: 1.32,
    ),
    titleLarge: TextStyle(
      fontFamily: primaryFontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.15,
      color: AppColors.textPrimary,
      height: 1.35,
    ),
    titleMedium: TextStyle(
      fontFamily: primaryFontFamily,
      fontSize: 15,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.05,
      color: AppColors.textPrimary,
      height: 1.35,
    ),
    titleSmall: TextStyle(
      fontFamily: primaryFontFamily,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
      color: AppColors.textSecondary,
      height: 1.35,
    ),
    bodyLarge: TextStyle(
      fontFamily: primaryFontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.05,
      color: AppColors.textPrimary,
      height: 1.5,
    ),
    bodyMedium: TextStyle(
      fontFamily: primaryFontFamily,
      fontSize: 14,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.1,
      color: AppColors.textSecondary,
      height: 1.5,
    ),
    bodySmall: TextStyle(
      fontFamily: primaryFontFamily,
      fontSize: 12.5,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.15,
      color: AppColors.textSecondary,
      height: 1.4,
    ),
    labelLarge: TextStyle(
      fontFamily: primaryFontFamily,
      fontSize: 15,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
      color: AppColors.textPrimary,
      height: 1.35,
    ),
    labelMedium: TextStyle(
      fontFamily: primaryFontFamily,
      fontSize: 12,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
      color: AppColors.textSecondary,
      height: 1.3,
    ),
    labelSmall: TextStyle(
      fontFamily: primaryFontFamily,
      fontSize: 11,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.15,
      color: AppColors.textMuted,
      height: 1.3,
    ),
  );

  /// Helper style modifier applying tabular figures for live numeric readouts
  /// (e.g., opacity percentage, horizon tilt degrees, countdown timers).
  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  /// Telemetry style for optical camera specs, ratios, and framing numbers.
  static TextStyle monoTelemetry({
    double fontSize = 11.5,
    FontWeight fontWeight = FontWeight.w500,
    Color color = AppColors.textSecondary,
    double letterSpacing = 0,
  }) {
    return TextStyle(
      fontFamily: monoFontFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      fontFeatures: tabularFigures,
      letterSpacing: letterSpacing,
    );
  }
}
