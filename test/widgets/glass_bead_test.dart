import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/widgets/glass_bead.dart';

void main() {
  group('GlassBead Widget Tests', () {
    testWidgets('renders uncompleted bead and triggers onToggle on tap',
        (tester) async {
      bool toggled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: GlassBead(
                isDone: false,
                onToggle: () => toggled = true,
              ),
            ),
          ),
        ),
      );

      // Verify widget exists
      expect(find.byType(GlassBead), findsOneWidget);

      // Verify semantics
      expect(
        tester.getSemantics(find.byType(GlassBead)),
        matchesSemantics(
          hasCheckedState: true,
          isChecked: false,
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
          label: 'Tandai selesai',
        ),
      );

      // Tap to toggle
      await tester.tap(find.byType(GlassBead));
      await tester.pump();

      expect(toggled, isTrue);
    });

    testWidgets('renders completed bead with checked semantics',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: GlassBead(
                isDone: true,
                onToggle: () {},
              ),
            ),
          ),
        ),
      );

      expect(
        tester.getSemantics(find.byType(GlassBead)),
        matchesSemantics(
          hasCheckedState: true,
          isChecked: true,
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
          label: 'Tandai belum selesai',
        ),
      );
    });

    testWidgets('ensures touch target is at least 48x48dp for accessibility',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: GlassBead(
                isDone: false,
                onToggle: () {},
              ),
            ),
          ),
        ),
      );

      final renderBox = tester.renderObject<RenderBox>(find.byType(GlassBead));
      expect(renderBox.size.width, greaterThanOrEqualTo(48.0));
      expect(renderBox.size.height, greaterThanOrEqualTo(48.0));
    });
  });
}
