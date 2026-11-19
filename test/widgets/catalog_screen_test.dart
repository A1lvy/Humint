import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/features/catalog/presentation/catalog_screen.dart';

void main() {
  group('CatalogScreen Verification Tests', () {
    testWidgets('renders all design system sections without layout overflow',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const MaterialApp(
          home: CatalogScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      // Verify visible design elements
      expect(find.text('06'), findsOneWidget);
      expect(find.text('Humint'), findsOneWidget);
      expect(find.text('3 tugas lagi sebelum Jumat'), findsOneWidget);
      expect(find.text('1. SIGNATURE HEADER'), findsOneWidget);
      expect(find.text('3. GLASS BEAD CHECKBOX'), findsOneWidget);
      expect(find.text('4. FILTER PILLS WITH SLIDER'), findsOneWidget);
      expect(find.text('5. TASK ROW (GLASS CARD)'), findsOneWidget);

      // Scroll to add button section
      await tester.scrollUntilVisible(
        find.text('6. ADD BUTTON (EMBER ACCENT)'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('6. ADD BUTTON (EMBER ACCENT)'), findsOneWidget);

      // Verify floating nav bar labels
      expect(find.text('Hari ini'), findsOneWidget);
      expect(find.text('Semua'), findsOneWidget);
      expect(find.text('Statistik'), findsOneWidget);
    });

    testWidgets('supports switching to dark mode and reduced-glass toggles',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const MaterialApp(
          home: CatalogScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      // Find dark mode switch and toggle
      final darkSwitch = find.byType(Switch).first;
      await tester.tap(darkSwitch);
      await tester.pump(const Duration(milliseconds: 200));

      // Find reduce glass switch and toggle
      final reduceGlassSwitch = find.byType(Switch).at(1);
      await tester.tap(reduceGlassSwitch);
      await tester.pump(const Duration(milliseconds: 200));

      // Ensure no exceptions or crashes occurred
      expect(find.text('Humint'), findsOneWidget);
    });
  });
}
