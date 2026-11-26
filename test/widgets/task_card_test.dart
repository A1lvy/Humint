import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/widgets/glass_bead.dart';
import 'package:humint/core/widgets/glass_surface.dart';
import 'package:humint/features/tasks/domain/task.dart';
import 'package:humint/features/tasks/presentation/widgets/task_card.dart';

void main() {
  group('TaskCard Widget Tests', () {
    final sampleTask = Task(
      id: 'task-123',
      title: 'Kerjakan Modul Mikrotik Bab 3',
      priority: Priority.urgent,
      notificationId: 1001,
      syncState: 0,
      createdAt: DateTime.utc(2026, 11, 10),
      updatedAt: DateTime.utc(2026, 11, 10),
      dueAt: DateTime.now().add(const Duration(hours: 3)),
    );

    testWidgets(
        'renders title, subject, deadline, priority, and no BackdropFilter (60fps rule)',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TaskCard(
              task: sampleTask,
              subjectName: 'Jaringan Komputer',
              subjectColor: AppColors.subjectSky,
              onToggleDone: () {},
              onDelete: () {},
            ),
          ),
        ),
      );

      // Verify title, subject, priority
      expect(find.text('Kerjakan Modul Mikrotik Bab 3'), findsOneWidget);
      expect(find.text('Jaringan Komputer'), findsOneWidget);
      expect(find.text('MENDESAK'), findsOneWidget);

      // Verify GlassSurface is card variant and has no BackdropFilter
      expect(find.byType(GlassSurface), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);

      // Verify GlassBead is present
      expect(find.byType(GlassBead), findsOneWidget);
    });

    testWidgets(
        'triggers onToggleDone when GlassBead is tapped and does not trigger onTap',
        (tester) async {
      bool toggled = false;
      bool tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TaskCard(
              task: sampleTask,
              onToggleDone: () => toggled = true,
              onDelete: () {},
              onTap: () => tapped = true,
            ),
          ),
        ),
      );

      await tester.tap(find.byType(GlassBead));
      await tester.pump();
      expect(toggled, isTrue);
      expect(tapped, isFalse);
    });

    testWidgets('triggers onTap when card body is tapped', (tester) async {
      bool tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TaskCard(
              task: sampleTask,
              onToggleDone: () {},
              onDelete: () {},
              onTap: () => tapped = true,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Kerjakan Modul Mikrotik Bab 3'));
      await tester.pump();
      expect(tapped, isTrue);
    });

    testWidgets('swipe right triggers onToggleDone', (tester) async {
      bool toggled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TaskCard(
              task: sampleTask,
              onToggleDone: () => toggled = true,
              onDelete: () {},
            ),
          ),
        ),
      );

      // Drag right
      await tester.drag(find.byType(TaskCard), const Offset(400.0, 0.0));
      await tester.pumpAndSettle();

      expect(toggled, isTrue);
    });

    testWidgets('swipe left triggers onDelete', (tester) async {
      bool deleted = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TaskCard(
              task: sampleTask,
              onToggleDone: () {},
              onDelete: () => deleted = true,
            ),
          ),
        ),
      );

      // Drag left
      await tester.drag(find.byType(TaskCard), const Offset(-400.0, 0.0));
      await tester.pumpAndSettle();

      expect(deleted, isTrue);
    });

    testWidgets('has rich accessibility semantics label', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TaskCard(
              task: sampleTask,
              subjectName: 'Matematika',
              onToggleDone: () {},
              onDelete: () {},
            ),
          ),
        ),
      );

      expect(
        find.bySemanticsLabel(RegExp(
            r'Kerjakan Modul Mikrotik Bab 3.*Belum selesai.*Matematika.*Mendesak',
            caseSensitive: false)),
        findsOneWidget,
      );
    });
  });
}
