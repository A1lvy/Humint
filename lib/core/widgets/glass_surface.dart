import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:humint/core/theme/glass_tokens.dart';

/// Centralized glass surface widget for the entire Humint design system.
///
/// Encapsulates the exact liquid glass recipe:
/// - Semi-transparent tint fill
/// - 1px specular gradient rim (top-left 0.60 white to bottom-right 0.05 white)
/// - Soft wide shadow (<= 0.08 opacity)
/// - BackdropFilter blur (sigma 18–28) only when [tokens.useBlur] is true
/// - RepaintBoundary for performance
/// - Respects "Kurangi efek kaca" / [MediaQuery.disableAnimations]
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    required this.variant,
    this.borderRadius,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.reduceGlass = false,
  });

  final Widget child;
  final GlassVariant variant;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;

  /// Explicit flag to force reduced glass mode (e.g. settings toggle or tests).
  final bool reduceGlass;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final systemDisableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final bool shouldReduce = reduceGlass || systemDisableAnimations;

    final tokens = GlassTokens.resolve(
      isDark: isDark,
      reduceGlass: shouldReduce,
      variant: variant,
    );

    final effectiveRadius =
        borderRadius ?? BorderRadius.circular(tokens.defaultRadius);

    Widget content = Container(
      width: width,
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: tokens.fill,
        borderRadius: effectiveRadius,
      ),
      child: child,
    );

    // Specular highlight rim: 1px gradient border from top-left (0.60) to bottom-right (0.05)
    Widget bordered = Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: effectiveRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tokens.rimTop, tokens.rimBottom],
        ),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor,
            blurRadius: tokens.shadowBlurRadius,
            spreadRadius: 0,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(1.0), // 1px rim
      child: ClipRRect(
        borderRadius: effectiveRadius,
        child: content,
      ),
    );

    // REAL blur only on variants where useBlur is true (nav, sheet, dialog)
    // Task rows (variant.card) use translucent tint + thin rim with NO BackdropFilter for 60fps.
    if (tokens.useBlur) {
      bordered = ClipRRect(
        borderRadius: effectiveRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: tokens.blurSigma,
            sigmaY: tokens.blurSigma,
          ),
          child: bordered,
        ),
      );
    }

    return RepaintBoundary(child: bordered);
  }
}
