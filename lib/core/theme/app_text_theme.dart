import 'package:flutter/material.dart';

/// Full typography system for Humint.
///
/// Families:
/// - InterDisplay: large numerals and titles (22px and above)
/// - Inter: all UI text below 22px
/// - GeistMono: deadlines, counts, times, chart labels (tabular numerals)
/// - InstrumentSerif (italic): editorial accent in status sentence and empty states ONLY
abstract final class AppTextTheme {
  // ── Display ───────────────────────────────────────────────────────────────
  /// 88px light — date numeral in header. Tracking: -3.5%.
  static TextStyle displayXL({Color? color}) => TextStyle(
        fontFamily: 'InterDisplay',
        fontSize: 88,
        height: 80 / 88,
        fontWeight: FontWeight.w300,
        letterSpacing: 88 * -0.035, // -3.08px
        leadingDistribution: TextLeadingDistribution.even,
        color: color,
      );

  /// 40px light — stat headline numbers. Tracking: -2%.
  static TextStyle displayL({Color? color}) => TextStyle(
        fontFamily: 'InterDisplay',
        fontSize: 40,
        height: 44 / 40,
        fontWeight: FontWeight.w300,
        letterSpacing: 40 * -0.02, // -0.8px
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  // ── Title ─────────────────────────────────────────────────────────────────
  /// 22px semibold — screen and section titles, sheet title. Tracking: -1%.
  static TextStyle title({Color? color}) => TextStyle(
        fontFamily: 'InterDisplay',
        fontSize: 22,
        height: 28 / 22,
        fontWeight: FontWeight.w600,
        letterSpacing: 22 * -0.01, // -0.22px
        color: color,
      );

  // ── Task title ────────────────────────────────────────────────────────────
  /// 17px medium — task row title. Tracking: -1%.
  static TextStyle taskTitle({Color? color}) => TextStyle(
        fontFamily: 'Inter',
        fontSize: 17,
        height: 24 / 17,
        fontWeight: FontWeight.w500,
        letterSpacing: 17 * -0.01, // -0.17px
        color: color,
      );

  // ── Body ──────────────────────────────────────────────────────────────────
  /// 15px regular — notes, descriptions. Tracking: -0.3%.
  static TextStyle body({Color? color}) => TextStyle(
        fontFamily: 'Inter',
        fontSize: 15,
        height: 22 / 15,
        fontWeight: FontWeight.w400,
        letterSpacing: 15 * -0.003, // -0.045px
        color: color,
      );

  // ── Label ─────────────────────────────────────────────────────────────────
  /// 13px medium — pills, buttons, segmented control. Tracking: 0.
  static TextStyle label({Color? color}) => TextStyle(
        fontFamily: 'Inter',
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w500,
        letterSpacing: 0,
        color: color,
      );

  // ── Meta (Geist Mono) ─────────────────────────────────────────────────────
  /// 12px mono medium — deadlines, counts, chart labels. Tracking: +2%.
  static TextStyle meta({Color? color}) => TextStyle(
        fontFamily: 'GeistMono',
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 12 * 0.02, // +0.24px
        fontFeatures: const [FontFeature.tabularFigures()],
        color: color,
      );

  // ── Overline ──────────────────────────────────────────────────────────────
  /// 11px semibold uppercase — group headers. Tracking: +7%.
  static TextStyle overline({Color? color}) => TextStyle(
        fontFamily: 'Inter',
        fontSize: 11,
        height: 14 / 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 11 * 0.07, // +0.77px
        color: color,
      );

  // ── Accent line (Instrument Serif Italic) ─────────────────────────────────
  /// 20px italic — used strictly for status sentence under header and empty states.
  static TextStyle accentLine({Color? color}) => TextStyle(
        fontFamily: 'InstrumentSerif',
        fontStyle: FontStyle.italic,
        fontSize: 20,
        height: 26 / 20,
        fontWeight: FontWeight.w400,
        letterSpacing: 0,
        color: color,
      );

  // ── Brand Wordmark ────────────────────────────────────────────────────────
  /// 36px Inter Display 600, tracking -2%.
  /// Only used on onboarding and settings About section.
  static TextStyle wordmark({Color? color}) => TextStyle(
        fontFamily: 'InterDisplay',
        fontSize: 36,
        height: 40 / 36,
        fontWeight: FontWeight.w600,
        letterSpacing: 36 * -0.02,
        color: color,
      );

  /// Helper to force tabular figures on any style.
  static TextStyle withTabular(TextStyle base) => base.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}
