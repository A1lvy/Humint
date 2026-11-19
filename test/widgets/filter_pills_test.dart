import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/widgets/filter_pills.dart';

void main() {
  final samplePills = [
    const FilterPillData(id: 'all', label: 'Semua', count: 10),
    const FilterPillData(
      id: 'math',
      label: 'Matematika',
      count: 4,
      color: AppColors.subjectSage,
    ),
    const FilterPillData(
      id: 'indo',
      label: 'Bahasa Indonesia',
      count: 2,
      color: AppColors.subjectClay,
    ),
  ];

  group('FilterPills Widget Tests', () {
    testWidgets('renders all pill labels and counts accurately',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FilterPills(
              pills: samplePills,
              selectedId: 'all',
              onSelected: (_) {},
            ),
          ),
        ),
      );

      expect(find.text('Semua'), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
      expect(find.text('Matematika'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('Bahasa Indonesia'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('triggers onSelected callback when pill is tapped',
        (tester) async {
      String? selected;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FilterPills(
              pills: samplePills,
              selectedId: 'all',
              onSelected: (id) => selected = id,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Matematika'));
      await tester.pumpAndSettle();

      expect(selected, equals('math'));
    });
  });
}
