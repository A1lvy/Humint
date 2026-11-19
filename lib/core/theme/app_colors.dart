import 'package:flutter/material.dart';

/// Central color tokens for the Humint design system.
/// Defined as constants and available via [ThemeExtension] so nothing is hardcoded.
abstract final class AppColors {
  // ── Backgrounds ──────────────────────────────────────────────────────────
  static const Color bgLight = Color(0xFFF2F4F3);
  static const Color bgDark = Color(0xFF0A0D11);

  // ── Ink (text) ───────────────────────────────────────────────────────────
  static const Color inkLight = Color(0xFF101418);
  static const Color inkDark = Color(0xFFF3F5F4);
  static const Color inkMutedLight = Color(0xFF5B6670);
  static const Color inkMutedDark = Color(0xFF9AA4AD);

  // ── Ember accent (used strictly as per spec) ─────────────────────────────
  /// Ember accent — only used for:
  /// 1. Add button
  /// 2. Overdue / urgent tasks
  /// 3. Input focus
  /// 4. Launcher icon check mark
  static const Color ember = Color(0xFFFF6B35);
  static const Color emberDim = Color(0x33FF6B35); // 20% alpha
  static const Color emberGlow = Color(0x4DFF6B35); // 30% alpha

  // ── Glass fills ──────────────────────────────────────────────────────────
  static const Color glassCardLight = Color(0x61FFFFFF); // white 38%
  static const Color glassCardDark = Color(0x14FFFFFF); // white 8%
  static const Color glassSheetLight = Color(0x8CFFFFFF); // white 55%
  static const Color glassSheetDark = Color(0x1FFFFFFF); // white 12%

  // ── Glass specular highlight rim ─────────────────────────────────────────
  static const Color glassRimTop = Color(0x99FFFFFF); // white 60%
  static const Color glassRimBottom = Color(0x0DFFFFFF); // white 5%

  // ── Subject palette (muted, uniform chroma and lightness) ────────────────
  static const Color subjectSage = Color(0xFF8DB8A0);
  static const Color subjectClay = Color(0xFFD99A82);
  static const Color subjectSky = Color(0xFF8FB4D6);
  static const Color subjectSand = Color(0xFFD8C38B);
  static const Color subjectRose = Color(0xFFD79AAB);
  static const Color subjectMint = Color(0xFF86C9C0);
  static const Color subjectSlate = Color(0xFF9AA7B8);
  static const Color subjectMoss = Color(0xFFA7B97F);
  static const Color subjectApricot = Color(0xFFE3AE7D);
  static const Color subjectLilac = Color(0xFFB3A5D6);

  static const List<Color> subjectPalette = [
    subjectSage,
    subjectClay,
    subjectSky,
    subjectSand,
    subjectRose,
    subjectMint,
    subjectSlate,
    subjectMoss,
    subjectApricot,
    subjectLilac,
  ];

  // ── Shadows and Scrims ───────────────────────────────────────────────────
  static const Color shadowLight = Color(0x14000000); // 8% opacity
  static const Color shadowDark = Color(0x28000000); // 16% opacity
  static const Color scrimLight = Color(0x0A000000);
  static const Color scrimDark = Color(0x1A000000);

  // ── Semantic helpers ─────────────────────────────────────────────────────
  static const Color overdue = ember;

  static Color ink(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? inkDark : inkLight;

  static Color inkMuted(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? inkMutedDark
          : inkMutedLight;

  static Color bg(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? bgDark : bgLight;

  static Color glassCard(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? glassCardDark
          : glassCardLight;

  static Color glassSheet(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? glassSheetDark
          : glassSheetLight;
}

/// ThemeExtension providing type-safe color tokens in BuildContext.
@immutable
class HumintColors extends ThemeExtension<HumintColors> {
  const HumintColors({
    required this.bg,
    required this.ink,
    required this.inkMuted,
    required this.ember,
    required this.emberDim,
    required this.glassCard,
    required this.glassSheet,
    required this.glassRimTop,
    required this.glassRimBottom,
    required this.shadow,
  });

  final Color bg;
  final Color ink;
  final Color inkMuted;
  final Color ember;
  final Color emberDim;
  final Color glassCard;
  final Color glassSheet;
  final Color glassRimTop;
  final Color glassRimBottom;
  final Color shadow;

  static const light = HumintColors(
    bg: AppColors.bgLight,
    ink: AppColors.inkLight,
    inkMuted: AppColors.inkMutedLight,
    ember: AppColors.ember,
    emberDim: AppColors.emberDim,
    glassCard: AppColors.glassCardLight,
    glassSheet: AppColors.glassSheetLight,
    glassRimTop: AppColors.glassRimTop,
    glassRimBottom: AppColors.glassRimBottom,
    shadow: AppColors.shadowLight,
  );

  static const dark = HumintColors(
    bg: AppColors.bgDark,
    ink: AppColors.inkDark,
    inkMuted: AppColors.inkMutedDark,
    ember: AppColors.ember,
    emberDim: AppColors.emberDim,
    glassCard: AppColors.glassCardDark,
    glassSheet: AppColors.glassSheetDark,
    glassRimTop: AppColors.glassRimTop,
    glassRimBottom: AppColors.glassRimBottom,
    shadow: AppColors.shadowDark,
  );

  @override
  HumintColors copyWith({
    Color? bg,
    Color? ink,
    Color? inkMuted,
    Color? ember,
    Color? emberDim,
    Color? glassCard,
    Color? glassSheet,
    Color? glassRimTop,
    Color? glassRimBottom,
    Color? shadow,
  }) {
    return HumintColors(
      bg: bg ?? this.bg,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      ember: ember ?? this.ember,
      emberDim: emberDim ?? this.emberDim,
      glassCard: glassCard ?? this.glassCard,
      glassSheet: glassSheet ?? this.glassSheet,
      glassRimTop: glassRimTop ?? this.glassRimTop,
      glassRimBottom: glassRimBottom ?? this.glassRimBottom,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  HumintColors lerp(ThemeExtension<HumintColors>? other, double t) {
    if (other is! HumintColors) return this;
    return HumintColors(
      bg: Color.lerp(bg, other.bg, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      ember: Color.lerp(ember, other.ember, t)!,
      emberDim: Color.lerp(emberDim, other.emberDim, t)!,
      glassCard: Color.lerp(glassCard, other.glassCard, t)!,
      glassSheet: Color.lerp(glassSheet, other.glassSheet, t)!,
      glassRimTop: Color.lerp(glassRimTop, other.glassRimTop, t)!,
      glassRimBottom: Color.lerp(glassRimBottom, other.glassRimBottom, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}

extension HumintColorsExtension on BuildContext {
  HumintColors get colors =>
      Theme.of(this).extension<HumintColors>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? HumintColors.dark
          : HumintColors.light);
}
