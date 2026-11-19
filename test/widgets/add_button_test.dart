import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/widgets/add_button.dart';

void main() {
  group('AddButton Widget Tests', () {
    testWidgets(
        'renders circular ember button with plus icon and accessibility semantics',
        (tester) async {
      bool tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            floatingActionButton: AddButton(
              onTap: () {
                tapped = true;
              },
            ),
          ),
        ),
      );

      expect(find.byType(AddButton), findsOneWidget);
      expect(find.bySemanticsLabel('Tambah tugas baru'), findsOneWidget);

      final container = tester.widget<Container>(
        find.descendant(
          of: find.byType(Hero),
          matching: find.byType(Container),
        ),
      );

      final boxDecoration = container.decoration as BoxDecoration;
      expect(boxDecoration.shape, BoxShape.circle);
      expect(boxDecoration.color, AppColors.ember);

      await tester.tap(find.byType(AddButton));
      await tester.pump();

      expect(tapped, isTrue);
    });
  });
}
