import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_typography.dart';

/// App theme definitions for Shotti's sunlit editorial canvas and matte camera studio.
abstract final class AppTheme {
  /// Base corner radius tokens.
  static const double radiusSmall = 8.0;
  static const double radiusMedium = 16.0;
  static const double radiusLarge = 24.0;
  static const double radiusFull = 999.0;

  /// Standard spacing tokens (4px scale).
  static const double space4 = 4.0;
  static const double space8 = 8.0;
  static const double space12 = 12.0;
  static const double space16 = 16.0;
  static const double space20 = 20.0;
  static const double space24 = 24.0;
  static const double space32 = 32.0;

  /// Bottom clearance so scrollable content clears the floating liquid-glass dock.
  static const double floatingNavBottomClearance = 112.0;

  /// Minimum accessible touch target size (48px for Android, 44pt for iOS).
  static const double minTouchTarget = 48.0;

  /// Primary warm editorial daylight theme for browse, onboarding, and gallery screens.
  static ThemeData get lightTheme {
    const colorScheme = ColorScheme.light(
      primary: AppColors.obsidian,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFE9EAEE),
      onPrimaryContainer: AppColors.obsidian,
      secondary: AppColors.success,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.successTint,
      onSecondaryContainer: AppColors.success,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      error: AppColors.error,
      onError: Colors.white,
      outline: AppColors.divider,
      outlineVariant: AppColors.surfaceSoft,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: AppTypography.primaryFontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      splashColor: Colors.transparent,
      highlightColor: AppColors.textPrimary.withValues(alpha: 0.04),
      hoverColor: AppColors.textPrimary.withValues(alpha: 0.03),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.obsidian,
        selectionColor: AppColors.obsidian.withValues(alpha: 0.18),
        selectionHandleColor: AppColors.obsidian,
      ),
      textTheme: AppTypography.lightTextTheme,
      dividerColor: AppColors.studioBorder,
      dividerTheme: const DividerThemeData(
        color: AppColors.studioBorder,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: AppTypography.primaryFontFamily,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
          letterSpacing: -0.4,
        ),
        iconTheme: IconThemeData(color: AppColors.textPrimary, size: 24),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          side: const BorderSide(color: AppColors.studioBorder),
        ),
        margin: EdgeInsets.zero,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
        ),
        titleTextStyle: AppTypography.lightTextTheme.headlineSmall,
        contentTextStyle: AppTypography.lightTextTheme.bodyMedium,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(radiusLarge),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.textPrimary,
        contentTextStyle: const TextStyle(
          fontFamily: AppTypography.primaryFontFamily,
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceSoft,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: space16,
          vertical: space12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: AppColors.obsidian, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        hintStyle: const TextStyle(color: AppColors.textMuted),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.obsidian,
          foregroundColor: Colors.white,
          minimumSize: const Size(minTouchTarget, minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMedium),
          ),
          textStyle: const TextStyle(
            fontFamily: AppTypography.primaryFontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.05,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          backgroundColor: AppColors.surface,
          minimumSize: const Size(minTouchTarget, minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          side: const BorderSide(color: AppColors.divider, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMedium),
          ),
          textStyle: const TextStyle(
            fontFamily: AppTypography.primaryFontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.obsidian,
          minimumSize: const Size(minTouchTarget, minTouchTarget),
          textStyle: const TextStyle(
            fontFamily: AppTypography.primaryFontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(minTouchTarget, minTouchTarget),
          foregroundColor: AppColors.textPrimary,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return AppColors.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.obsidian;
          return AppColors.surfaceSoft;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.transparent;
          return AppColors.divider;
        }),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: const Color(0xFFE9EAEE),
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              fontFamily: AppTypography.primaryFontFamily,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.obsidian,
            );
          }
          return const TextStyle(
            fontFamily: AppTypography.primaryFontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.navInactive,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: AppColors.obsidian, size: 24);
          }
          return const IconThemeData(color: AppColors.textSecondary, size: 24);
        }),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        headerBackgroundColor: AppColors.obsidian,
        headerForegroundColor: Colors.white,
        dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.obsidian;
          return null;
        }),
        dayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return AppColors.textPrimary;
        }),
        todayBorder: const BorderSide(color: AppColors.obsidian, width: 1.2),
        todayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return AppColors.obsidian;
        }),
        rangeSelectionBackgroundColor: const Color(0xFFE9EAEE),
        rangeSelectionOverlayColor: WidgetStateProperty.all(
          const Color(0x14171216),
        ),
      ),
    );
  }

  /// Neutral dark studio theme scoped exclusively to full-bleed camera & review routes.
  static ThemeData get cameraDarkTheme {
    const colorScheme = ColorScheme.dark(
      primary: AppColors.darkroomPorcelain,
      onPrimary: AppColors.darkroomCanvas,
      secondary: AppColors.darkroomGold,
      onSecondary: AppColors.darkroomCanvas,
      surface: AppColors.darkroomSheet,
      onSurface: Colors.white,
      error: AppColors.errorOnDark,
      onError: Colors.white,
      outline: AppColors.cameraDivider,
    );

    const darkTextTheme = TextTheme(
      displayLarge: TextStyle(
        fontFamily: AppTypography.primaryFontFamily,
        fontSize: 32,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.7,
        color: Colors.white,
        height: 1.12,
      ),
      headlineMedium: TextStyle(
        fontFamily: AppTypography.primaryFontFamily,
        fontSize: 21,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.35,
        color: Colors.white,
        height: 1.28,
      ),
      headlineSmall: TextStyle(
        fontFamily: AppTypography.primaryFontFamily,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.25,
        color: Colors.white,
        height: 1.32,
      ),
      titleLarge: TextStyle(
        fontFamily: AppTypography.primaryFontFamily,
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
      titleMedium: TextStyle(
        fontFamily: AppTypography.primaryFontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
      bodyLarge: TextStyle(
        fontFamily: AppTypography.primaryFontFamily,
        fontSize: 15,
        color: Colors.white,
      ),
      bodyMedium: TextStyle(
        fontFamily: AppTypography.primaryFontFamily,
        fontSize: 14,
        color: Color(0xFFC8C2CC),
      ),
      bodySmall: TextStyle(
        fontFamily: AppTypography.primaryFontFamily,
        fontSize: 12.5,
        color: Color(0xFFA7A0AD),
      ),
      labelLarge: TextStyle(
        fontFamily: AppTypography.primaryFontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: AppTypography.primaryFontFamily,
      colorScheme: colorScheme,
      textTheme: darkTextTheme,
      scaffoldBackgroundColor: AppColors.darkroomCanvas,
      dividerColor: AppColors.cameraDivider,
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.darkroomSheet,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        ),
        titleTextStyle: const TextStyle(
          fontFamily: AppTypography.primaryFontFamily,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
        contentTextStyle: const TextStyle(
          fontFamily: AppTypography.primaryFontFamily,
          fontSize: 14,
          color: Color(0xFFC8C2CC),
          height: 1.45,
        ),
      ),
    );
  }
}
