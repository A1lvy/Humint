import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/features/tasks/presentation/widgets/empty_state_widget.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

void main() {
  group('EmptyStateWidget Tests', () {
    testWidgets(
        'renders title in Instrument Serif accent style and description',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: EmptyStateWidget(
              title: 'Hari ini bersih — waktu istirahat sejenak.',
              description: 'Belum ada tugas yang mendesak.',
            ),
          ),
        ),
      );

      final titleFinder =
          find.text('Hari ini bersih — waktu istirahat sejenak.');
      expect(titleFinder, findsOneWidget);

      final Text titleWidget = tester.widget(titleFinder);
      expect(titleWidget.style?.fontFamily, 'InstrumentSerif');
      expect(titleWidget.style?.fontStyle, FontStyle.italic);

      expect(find.text('Belum ada tugas yang mendesak.'), findsOneWidget);
    });

    testWidgets('renders optional icon and action button when provided',
        (tester) async {
      bool actionTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EmptyStateWidget(
              icon: PhosphorIconsRegular.sparkle,
              title: 'Tidak ada tugas',
              action: ElevatedButton(
                onPressed: () => actionTapped = true,
                child: const Text('Tambah sekarang'),
              ),
            ),
          ),
        ),
      );

      expect(find.byIcon(PhosphorIconsRegular.sparkle), findsOneWidget);
      expect(find.text('Tambah sekarang'), findsOneWidget);

      await tester.tap(find.text('Tambah sekarang'));
      await tester.pump();
      expect(actionTapped, isTrue);
    });
  });
}
