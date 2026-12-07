import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/widgets/add_button.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

void main() {
  group('AddButton (Action Hub Button) Widget Tests', () {
    testWidgets(
        'renders squircle ember Action Hub button with grid-2x2 icon, semantics, and no close X morphing',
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
      expect(find.bySemanticsLabel('Quick Actions'), findsOneWidget);
      expect(find.byIcon(PhosphorIconsFill.squaresFour), findsOneWidget);
      expect(find.byIcon(PhosphorIconsBold.x), findsNothing);
      expect(find.byIcon(PhosphorIconsRegular.x), findsNothing);

      final container = tester.widget<Container>(
        find.descendant(
          of: find.byType(AddButton),
          matching: find.byType(Container),
        ),
      );

      final boxDecoration = container.decoration as BoxDecoration;
      expect(boxDecoration.shape, BoxShape.rectangle);
      expect(
        boxDecoration.borderRadius,
        BorderRadius.circular(AddButton.borderRadius),
      );
      expect(boxDecoration.color, AppColors.ember);

      await tester.tap(find.byType(AddButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(tapped, isTrue);
    });
  });
}
