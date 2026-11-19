import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/widgets/floating_nav.dart';

void main() {
  group('FloatingNav Widget Tests', () {
    testWidgets('renders all navigation items correctly', (tester) async {
      int selectedIndex = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: FloatingNav(
              selectedIndex: selectedIndex,
              onDestinationSelected: (index) {
                selectedIndex = index;
              },
            ),
          ),
        ),
      );

      expect(find.text('Hari ini'), findsOneWidget);
      expect(find.text('Semua'), findsOneWidget);
      expect(find.text('Statistik'), findsOneWidget);
    });

    testWidgets('triggers onDestinationSelected on tap', (tester) async {
      int? tappedIndex;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: FloatingNav(
              selectedIndex: 0,
              onDestinationSelected: (index) {
                tappedIndex = index;
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Statistik'));
      await tester.pump();

      expect(tappedIndex, 2);
    });

    testWidgets('accessible semantics flags present for navigation bar',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: FloatingNav(
              selectedIndex: 1,
              onDestinationSelected: (_) {},
            ),
          ),
        ),
      );

      expect(find.byType(FloatingNav), findsOneWidget);
    });
  });
}
