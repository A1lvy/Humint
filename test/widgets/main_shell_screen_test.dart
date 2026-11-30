import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/routing/app_router.dart';
import 'package:humint/core/widgets/add_button.dart';
import 'package:humint/core/widgets/ambient_field.dart';
import 'package:humint/core/widgets/floating_nav.dart';
import 'package:humint/l10n/app_localizations.dart';

void main() {
  group('MainShellScreen & Navigation Tests', () {
    testWidgets(
        'renders AmbientField, FloatingNav, and AddButton within appRouter',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            routerConfig: appRouter,
            locale: const Locale('id', 'ID'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(AmbientField), findsOneWidget);
      expect(find.byType(FloatingNav), findsOneWidget);
      expect(find.byType(AddButton), findsOneWidget);
      expect(find.text('Hari ini'), findsOneWidget);
      expect(find.text('Semua'), findsOneWidget);
      expect(find.text('Statistik'), findsOneWidget);
    });

    testWidgets('switches branches smoothly when navigation items are tapped',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            routerConfig: appRouter,
            locale: const Locale('id', 'ID'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      // Initial branch: Hari ini
      expect(find.text('Hari ini'), findsOneWidget);

      // Tap "Semua"
      await tester.tap(find.text('Semua'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Semua Tugas'), findsOneWidget);

      // Tap "Statistik"
      await tester.tap(find.text('Statistik'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Statistik Belajar'), findsOneWidget);

      // Tap back to "Hari ini"
      await tester.tap(find.text('Hari ini'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Hari ini'), findsOneWidget);
    });
  });
}
