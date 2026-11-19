import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/theme/glass_tokens.dart';
import 'package:humint/core/widgets/glass_surface.dart';

void main() {
  group('GlassSurface Widget Tests', () {
    testWidgets('card variant does NOT use BackdropFilter (60fps rule)',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: GlassSurface(
                variant: GlassVariant.card,
                child: Text('Card Content'),
              ),
            ),
          ),
        ),
      );

      // Verify content is rendered
      expect(find.text('Card Content'), findsOneWidget);

      // Verify BackdropFilter is absent for card performance
      expect(find.byType(BackdropFilter), findsNothing);
    });

    testWidgets('sheet variant uses BackdropFilter when reduceGlass is false',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: GlassSurface(
                variant: GlassVariant.sheet,
                reduceGlass: false,
                child: Text('Sheet Content'),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Sheet Content'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsOneWidget);
    });

    testWidgets('sheet variant removes BackdropFilter when reduceGlass is true',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: GlassSurface(
                variant: GlassVariant.sheet,
                reduceGlass: true,
                child: Text('Reduced Glass Sheet'),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Reduced Glass Sheet'), findsOneWidget);
      // In reduced mode, BackdropFilter must be bypassed
      expect(find.byType(BackdropFilter), findsNothing);
    });
  });
}
