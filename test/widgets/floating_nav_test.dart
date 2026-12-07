import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/widgets/floating_nav.dart';

void main() {
  group('FloatingNav Widget Tests', () {
    testWidgets(
        'renders exactly 3 primary navigation destinations without Fokus tab',
        (tester) async {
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

      expect(FloatingNav.defaultItems.length, 3);
      expect(find.text('Hari ini'), findsOneWidget);
      expect(find.text('Semua'), findsOneWidget);
      expect(find.text('Statistik'), findsOneWidget);
      expect(find.text('Fokus'), findsNothing);
    });

    testWidgets('triggers onDestinationSelected for all 3 destinations',
        (tester) async {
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

      await tester.tap(find.text('Semua'));
      await tester.pump();
      expect(tappedIndex, 1);

      await tester.tap(find.text('Statistik'));
      await tester.pump();
      expect(tappedIndex, 2);
    });

    testWidgets(
        'respects bottom system padding inset for Android 15 edge-to-edge',
        (tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(400, 800),
            padding: EdgeInsets.only(bottom: 48.0),
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Material(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: FloatingNav(
                  selectedIndex: 2,
                  onDestinationSelected: (_) {},
                ),
              ),
            ),
          ),
        ),
      );

      final navPadding = tester.widget<Padding>(
        find
            .descendant(
              of: find.byType(FloatingNav),
              matching: find.byType(Padding),
            )
            .first,
      );
      expect(
        navPadding.padding.resolve(TextDirection.ltr).bottom,
        closeTo(64.0, 0.01),
      );
    });

    testWidgets(
        'liquid glass indicator stretches organically mid-transition and settles cleanly on target tab',
        (tester) async {
      int selectedIndex = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) => Scaffold(
              bottomNavigationBar: FloatingNav(
                selectedIndex: selectedIndex,
                onDestinationSelected: (index) {
                  setState(() => selectedIndex = index);
                },
              ),
            ),
          ),
        ),
      );

      final pillFinder = find.byKey(const ValueKey('floating-nav-liquid-pill'));
      final initialRect = tester.getRect(pillFinder);

      await tester.tap(find.text('Statistik'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 140));

      final midRect = tester.getRect(pillFinder);
      expect(midRect.width, greaterThan(initialRect.width + 8.0));
      expect(midRect.height, lessThan(initialRect.height));

      await tester.pump(const Duration(milliseconds: 350));

      final settledRect = tester.getRect(pillFinder);
      expect(settledRect.width, closeTo(initialRect.width, 0.2));
      expect(settledRect.height, closeTo(initialRect.height, 0.2));
      expect(settledRect.left, greaterThan(initialRect.right));
    });

    testWidgets('snaps indicator cleanly when disableAnimations is enabled',
        (tester) async {
      int selectedIndex = 0;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(400, 800),
            disableAnimations: true,
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Material(
              child: StatefulBuilder(
                builder: (context, setState) => Align(
                  alignment: Alignment.bottomCenter,
                  child: FloatingNav(
                    selectedIndex: selectedIndex,
                    onDestinationSelected: (index) {
                      setState(() => selectedIndex = index);
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      final pillFinder = find.byKey(const ValueKey('floating-nav-liquid-pill'));
      final initialRect = tester.getRect(pillFinder);

      await tester.tap(find.text('Statistik'));
      await tester.pump();

      final snappedRect = tester.getRect(pillFinder);
      expect(snappedRect.width, closeTo(initialRect.width, 0.1));
      expect(snappedRect.left, greaterThan(initialRect.right));
    });
  });
}
