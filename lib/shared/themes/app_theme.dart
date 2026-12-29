import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_palette.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppPalette.background,
      primaryColor: AppPalette.primary,
      colorScheme: const ColorScheme.dark(
        primary: AppPalette.primary,
        secondary: AppPalette.secondary,
        surface: AppPalette.surface,
        onSurface: AppPalette.textPrimary,
      ),
      textTheme: _darkTextTheme,
      appBarTheme: _appBarTheme,
      cardTheme: _cardTheme,
      elevatedButtonTheme: _elevatedButtonTheme,
      bottomSheetTheme: _bottomSheetTheme,
      sliderTheme: _sliderTheme,
      iconTheme: _iconTheme,
      dividerTheme: const DividerThemeData(color: AppPalette.divider),
      chipTheme: _chipTheme,
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF5F5F5),
      primaryColor: AppPalette.primary,
      colorScheme: const ColorScheme.light(
        primary: AppPalette.primary,
        secondary: AppPalette.secondary,
        surface: Colors.white,
        onSurface: Colors.black87,
      ),
      textTheme: _lightTextTheme,
      appBarTheme: _appBarTheme.copyWith(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      cardTheme: _cardTheme.copyWith(
        color: Colors.white,
        elevation: 1,
      ),
      dividerTheme: DividerThemeData(color: Colors.grey[300]!),
    );
  }

  static TextTheme get _darkTextTheme => const TextTheme(
        displayLarge: TextStyle(
            fontSize: 57,
            fontWeight: FontWeight.w700,
            color: AppPalette.textPrimary),
        displayMedium: TextStyle(
            fontSize: 45,
            fontWeight: FontWeight.w700,
            color: AppPalette.textPrimary),
        displaySmall: TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w600,
            color: AppPalette.textPrimary),
        headlineLarge: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w600,
            color: AppPalette.textPrimary),
        headlineMedium: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w600,
            color: AppPalette.textPrimary),
        headlineSmall: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: AppPalette.textPrimary),
        titleLarge: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: AppPalette.textPrimary),
        titleMedium: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: AppPalette.textPrimary),
        titleSmall: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppPalette.textSecondary),
        bodyLarge: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w400,
            color: AppPalette.textSecondary),
        bodyMedium: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: AppPalette.textSecondary),
        bodySmall: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: AppPalette.textHint),
        labelLarge: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppPalette.textPrimary),
        labelMedium: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppPalette.textSecondary),
        labelSmall: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w400,
            color: AppPalette.textHint),
      );

  static TextTheme get _lightTextTheme => _darkTextTheme.copyWith(
        displayLarge:
            _darkTextTheme.displayLarge!.copyWith(color: Colors.black87),
        displayMedium:
            _darkTextTheme.displayMedium!.copyWith(color: Colors.black87),
        displaySmall:
            _darkTextTheme.displaySmall!.copyWith(color: Colors.black87),
        headlineLarge:
            _darkTextTheme.headlineLarge!.copyWith(color: Colors.black87),
        headlineMedium:
            _darkTextTheme.headlineMedium!.copyWith(color: Colors.black87),
        headlineSmall:
            _darkTextTheme.headlineSmall!.copyWith(color: Colors.black87),
        titleLarge: _darkTextTheme.titleLarge!.copyWith(color: Colors.black87),
        titleMedium:
            _darkTextTheme.titleMedium!.copyWith(color: Colors.black87),
        titleSmall: _darkTextTheme.titleSmall!.copyWith(color: Colors.black54),
        bodyLarge: _darkTextTheme.bodyLarge!.copyWith(color: Colors.black87),
        bodyMedium: _darkTextTheme.bodyMedium!.copyWith(color: Colors.black54),
        bodySmall: _darkTextTheme.bodySmall!.copyWith(color: Colors.black38),
        labelLarge: _darkTextTheme.labelLarge!.copyWith(color: Colors.black87),
        labelMedium:
            _darkTextTheme.labelMedium!.copyWith(color: Colors.black54),
        labelSmall: _darkTextTheme.labelSmall!.copyWith(color: Colors.black38),
      );

  static AppBarTheme get _appBarTheme => const AppBarTheme(
        backgroundColor: AppPalette.surface,
        foregroundColor: AppPalette.textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppPalette.textPrimary),
        surfaceTintColor: Colors.transparent,
      );

  static CardThemeData get _cardTheme => CardThemeData(
        color: AppPalette.surface,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        surfaceTintColor: Colors.transparent,
      );

  static ElevatedButtonThemeData get _elevatedButtonTheme =>
      ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppPalette.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
          elevation: 0,
        ),
      );

  static BottomSheetThemeData get _bottomSheetTheme =>
      const BottomSheetThemeData(
        backgroundColor: AppPalette.surface,
        modalBackgroundColor: AppPalette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        dragHandleColor: AppPalette.textHint,
      );

  static SliderThemeData get _sliderTheme => SliderThemeData(
        activeTrackColor: AppPalette.primary,
        inactiveTrackColor: AppPalette.surfaceHigher,
        thumbColor: AppPalette.primary,
        overlayColor: AppPalette.primary.withValues(alpha: 0.2),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
        valueIndicatorColor: AppPalette.primary,
        valueIndicatorTextStyle:
            const TextStyle(color: Colors.white, fontSize: 12),
      );

  static IconThemeData get _iconTheme => const IconThemeData(
        color: AppPalette.textPrimary,
        size: 24,
      );

  static ChipThemeData get _chipTheme => ChipThemeData(
        backgroundColor: AppPalette.surfaceHigher,
        labelStyle:
            const TextStyle(color: AppPalette.textPrimary, fontSize: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      );
}
