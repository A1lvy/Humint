import 'package:flutter/material.dart';

/// Glass surface variants define the blur level, fill opacity, and rim styling.
enum GlassVariant {
  /// Task cards & list items: translucent tint + thin rim with NO BackdropFilter (for 60fps performance).
  card,

  /// Bottom sheet & modal sheets: full blur (sigma 24) + specular rim.
  sheet,

  /// Floating nav bar: full blur (sigma 20) + specular rim.
  nav,

  /// Dialogs: full blur (sigma 24) + specular rim.
  dialog,
}

/// Resolved runtime glass styling parameters.
@immutable
class GlassTokens {
  const GlassTokens({
    required this.fill,
    required this.blurSigma,
    required this.rimTop,
    required this.rimBottom,
    required this.shadowColor,
    required this.shadowBlurRadius,
    required this.useBlur,
    required this.defaultRadius,
  });

  final Color fill;
  final double blurSigma;
  final Color rimTop;
  final Color rimBottom;
  final Color shadowColor;
  final double shadowBlurRadius;
  final bool useBlur;
  final double defaultRadius;

  factory GlassTokens.resolve({
    required bool isDark,
    required bool reduceGlass,
    required GlassVariant variant,
  }) {
    final bool isCard = variant == GlassVariant.card;
    final double radius = switch (variant) {
      GlassVariant.card => 22.0,
      GlassVariant.sheet => 32.0,
      GlassVariant.nav => 999.0,
      GlassVariant.dialog => 28.0,
    };

    final double blurSigma = switch (variant) {
      GlassVariant.card => 0.0,
      GlassVariant.nav => 20.0,
      GlassVariant.sheet => 24.0,
      GlassVariant.dialog => 24.0,
    };

    final Color fill = switch (variant) {
      GlassVariant.card =>
        isDark ? const Color(0x14FFFFFF) : const Color(0x61FFFFFF),
      GlassVariant.sheet ||
      GlassVariant.nav ||
      GlassVariant.dialog =>
        isDark ? const Color(0x1FFFFFFF) : const Color(0x8CFFFFFF),
    };

    return GlassTokens(
      fill: fill,
      blurSigma: blurSigma,
      rimTop: const Color(0x99FFFFFF), // 60% white specular top-left
      rimBottom: const Color(0x0DFFFFFF), // 5% white specular bottom-right
      shadowColor: isDark ? const Color(0x28000000) : const Color(0x14000000),
      shadowBlurRadius: 24.0,
      useBlur: !isCard && !reduceGlass,
      defaultRadius: radius,
    );
  }
}
