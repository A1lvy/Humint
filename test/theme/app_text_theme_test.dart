import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/theme/app_text_theme.dart';

void main() {
  group('AppTextTheme Typography System Tests', () {
    test('displayXL uses InterDisplay with weight 300 and -3.5% tracking', () {
      final style = AppTextTheme.displayXL();
      expect(style.fontFamily, equals('InterDisplay'));
      expect(style.fontSize, equals(88.0));
      expect(style.fontWeight, equals(FontWeight.w300));
      expect(style.letterSpacing, closeTo(88 * -0.035, 0.001));
    });

    test('displayL uses InterDisplay with weight 300 and -2% tracking', () {
      final style = AppTextTheme.displayL();
      expect(style.fontFamily, equals('InterDisplay'));
      expect(style.fontSize, equals(40.0));
      expect(style.fontWeight, equals(FontWeight.w300));
      expect(style.letterSpacing, closeTo(40 * -0.02, 0.001));
    });

    test('title uses InterDisplay 22px with weight 600', () {
      final style = AppTextTheme.title();
      expect(style.fontFamily, equals('InterDisplay'));
      expect(style.fontSize, equals(22.0));
      expect(style.fontWeight, equals(FontWeight.w600));
    });

    test('taskTitle uses Inter 17px with weight 500', () {
      final style = AppTextTheme.taskTitle();
      expect(style.fontFamily, equals('Inter'));
      expect(style.fontSize, equals(17.0));
      expect(style.fontWeight, equals(FontWeight.w500));
    });

    test('meta uses GeistMono with tabular figures', () {
      final style = AppTextTheme.meta();
      expect(style.fontFamily, equals('GeistMono'));
      expect(style.fontSize, equals(12.0));
      expect(style.fontWeight, equals(FontWeight.w500));
      expect(
        style.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
    });

    test('accentLine uses InstrumentSerif in italic', () {
      final style = AppTextTheme.accentLine();
      expect(style.fontFamily, equals('InstrumentSerif'));
      expect(style.fontStyle, equals(FontStyle.italic));
      expect(style.fontSize, equals(20.0));
      expect(style.fontWeight, equals(FontWeight.w400));
    });

    test('wordmark uses InterDisplay with weight 600', () {
      final style = AppTextTheme.wordmark();
      expect(style.fontFamily, equals('InterDisplay'));
      expect(style.fontSize, equals(36.0));
      expect(style.fontWeight, equals(FontWeight.w600));
    });
  });
}
