import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_text_theme.dart';

/// Builds [ThemeData] for light and dark modes in the Humint design system.
///
/// Every component is custom-skinned over Material 3 so nothing looks like stock Android.
abstract final class AppTheme {
  static ThemeData light() => _buildTheme(Brightness.light);
  static ThemeData dark() => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;
    final Color bg = isDark ? AppColors.bgDark : AppColors.bgLight;
    final Color ink = isDark ? AppColors.inkDark : AppColors.inkLight;
    final Color inkMuted =
        isDark ? AppColors.inkMutedDark : AppColors.inkMutedLight;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: AppColors.ember,
      onPrimary: Colors.white,
      secondary: AppColors.subjectSage,
      onSecondary: AppColors.inkLight,
      error: AppColors.ember,
      onError: Colors.white,
      surface: bg,
      onSurface: ink,
      surfaceContainerHighest:
          isDark ? const Color(0x1AFFFFFF) : const Color(0x52FFFFFF),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: bg,
      fontFamily: 'Inter',
      extensions: [
        isDark ? HumintColors.dark : HumintColors.light,
      ],

      // ── Typography ────────────────────────────────────────────────────────
      textTheme: TextTheme(
        displayLarge: AppTextTheme.displayXL(color: ink),
        displayMedium: AppTextTheme.displayL(color: ink),
        displaySmall: AppTextTheme.title(color: ink),
        headlineMedium: AppTextTheme.title(color: ink),
        titleLarge: AppTextTheme.title(color: ink),
        titleMedium: AppTextTheme.taskTitle(color: ink),
        titleSmall: AppTextTheme.label(color: ink),
        bodyLarge: AppTextTheme.body(color: ink),
        bodyMedium: AppTextTheme.body(color: inkMuted),
        bodySmall: AppTextTheme.meta(color: inkMuted),
        labelLarge: AppTextTheme.label(color: ink),
        labelMedium: AppTextTheme.label(color: inkMuted),
        labelSmall: AppTextTheme.overline(color: inkMuted),
      ),

      // ── System App Bar ───────────────────────────────────────────────────
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: ink,
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: Colors.transparent,
              )
            : SystemUiOverlayStyle.dark.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: Colors.transparent,
              ),
      ),

      // ── Snackbars (floating rounded glass-like) ──────────────────────────
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor:
            isDark ? const Color(0xFF1E232B) : const Color(0xFF101418),
        contentTextStyle: AppTextTheme.body(color: Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18.0),
          side: BorderSide(
            color: isDark ? const Color(0x33FFFFFF) : const Color(0x1FFFFFFF),
            width: 1.0,
          ),
        ),
        elevation: 12.0,
      ),

      // ── Dialogs ──────────────────────────────────────────────────────────
      dialogTheme: DialogThemeData(
        backgroundColor:
            isDark ? const Color(0xFF12161D) : const Color(0xFFF9FAF9),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28.0),
          side: BorderSide(
            color: isDark ? const Color(0x33FFFFFF) : const Color(0x24000000),
            width: 1.0,
          ),
        ),
        titleTextStyle: AppTextTheme.title(color: ink),
        contentTextStyle: AppTextTheme.body(color: inkMuted),
      ),

      // ── Input Fields ─────────────────────────────────────────────────────
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0x14FFFFFF) : const Color(0x52FFFFFF),
        hintStyle: AppTextTheme.body(color: inkMuted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18.0,
          vertical: 14.0,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16.0),
          borderSide: BorderSide(
            color: isDark ? const Color(0x1FFFFFFF) : const Color(0x1F000000),
            width: 1.0,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16.0),
          borderSide: BorderSide(
            color: isDark ? const Color(0x1FFFFFFF) : const Color(0x1F000000),
            width: 1.0,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16.0),
          borderSide: const BorderSide(
            color: AppColors.ember,
            width: 1.5,
          ),
        ),
      ),

      // ── Dividers ─────────────────────────────────────────────────────────
      dividerTheme: DividerThemeData(
        color: isDark ? const Color(0x1FFFFFFF) : const Color(0x14000000),
        thickness: 1.0,
        space: 1.0,
      ),

      // ── Progress Indicators ──────────────────────────────────────────────
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.ember,
      ),
    );
  }
}
