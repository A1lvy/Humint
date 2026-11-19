import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/l10n/app_localizations.dart';

void main() {
  group('AppLocalizations Integration Tests', () {
    testWidgets('resolves Indonesian locale strings properly via context',
        (tester) async {
      late AppLocalizations l10n;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('id', 'ID'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Builder(
            builder: (context) {
              l10n = AppLocalizations.of(context);
              return Scaffold(
                body: Text(l10n.appName),
              );
            },
          ),
        ),
      );

      expect(l10n.appName, 'Humint');
      expect(l10n.navToday, 'Hari ini');
      expect(l10n.navAll, 'Semua');
      expect(l10n.navStats, 'Statistik');
      expect(l10n.emptyToday, 'Hari ini bersih — waktu istirahat sejenak.');
      expect(l10n.priorityUrgent, 'Mendesak');
      expect(l10n.markDone, 'Tandai selesai');
      expect(find.text('Humint'), findsOneWidget);
    });
  });
}
