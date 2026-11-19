import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/theme/app_colors.dart';

void main() {
  group('AppColors System Verification', () {
    test('Subject palette has exactly 10 distinct muted colors', () {
      expect(AppColors.subjectPalette.length, equals(10));
      // Ensure all 10 are unique
      final uniqueColors = AppColors.subjectPalette.toSet();
      expect(uniqueColors.length, equals(10));
    });

    test('Ember accent matches design token #FF6B35', () {
      expect(AppColors.ember, equals(const Color(0xFFFF6B35)));
    });

    test('Background tokens match light and dark specification', () {
      expect(AppColors.bgLight, equals(const Color(0xFFF2F4F3)));
      expect(AppColors.bgDark, equals(const Color(0xFF0A0D11)));
    });

    test('Ink tokens match light and dark specification', () {
      expect(AppColors.inkLight, equals(const Color(0xFF101418)));
      expect(AppColors.inkDark, equals(const Color(0xFFF3F5F4)));
      expect(AppColors.inkMutedLight, equals(const Color(0xFF5B6670)));
      expect(AppColors.inkMutedDark, equals(const Color(0xFF9AA4AD)));
    });

    testWidgets('HumintColors ThemeExtension resolves properly in context',
        (tester) async {
      late HumintColors colors;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            extensions: const [HumintColors.light],
          ),
          home: Builder(
            builder: (context) {
              colors = context.colors;
              return const SizedBox();
            },
          ),
        ),
      );

      expect(colors.bg, equals(AppColors.bgLight));
      expect(colors.ember, equals(AppColors.ember));
    });
  });
}
