import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/features/tasks/presentation/widgets/date_group_header.dart';

void main() {
  group('DateGroupHeader Tests', () {
    testWidgets('renders uppercase group label and count accurately',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DateGroupHeader(
              label: 'HARI INI',
              count: 4,
            ),
          ),
        ),
      );

      expect(find.text('HARI INI'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
    });

    testWidgets('highlights overdue group with ember color', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DateGroupHeader(
              label: 'TERLAMBAT',
              count: 2,
              isOverdue: true,
            ),
          ),
        ),
      );

      final labelText = tester.widget<Text>(find.text('TERLAMBAT'));
      expect(labelText.style?.color, AppColors.ember);

      final countText = tester.widget<Text>(find.text('2'));
      expect(countText.style?.color, AppColors.ember);
    });

    testWidgets('supports collapsible toggle callback for completed tasks',
        (tester) async {
      bool toggled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DateGroupHeader(
              label: 'SELESAI',
              count: 5,
              isCollapsible: true,
              isCollapsed: true,
              onToggleCollapse: () => toggled = true,
            ),
          ),
        ),
      );

      expect(find.text('SELESAI'), findsOneWidget);
      expect(find.byType(InkWell), findsOneWidget);

      await tester.tap(find.text('SELESAI'));
      await tester.pump();
      expect(toggled, isTrue);
    });
  });
}
