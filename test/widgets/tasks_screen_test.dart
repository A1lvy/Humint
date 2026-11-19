import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/database/app_database.dart';
import 'package:humint/core/database/database_provider.dart';
import 'package:humint/core/widgets/glass_bead.dart';
import 'package:humint/features/subjects/data/local_subject_repository.dart';
import 'package:humint/features/subjects/data/subject_providers.dart';
import 'package:humint/features/subjects/domain/subject.dart';
import 'package:humint/features/tasks/data/local_task_repository.dart';
import 'package:humint/features/tasks/data/task_providers.dart';
import 'package:humint/features/tasks/domain/task.dart';
import 'package:humint/features/tasks/presentation/tasks_screen.dart';
import 'package:humint/features/tasks/presentation/widgets/task_card.dart';

void main() {
  late AppDatabase db;
  late LocalSubjectRepository subjectRepo;
  late LocalTaskRepository taskRepo;
  late Subject mathSubject;
  late Subject rplSubject;

  setUp(() async {
    db = AppDatabase.forTestingExecutor(NativeDatabase.memory());
    subjectRepo = LocalSubjectRepository(db);
    taskRepo = LocalTaskRepository(db);

    mathSubject = await subjectRepo.create(
      name: 'Matematika',
      colorValue: 0xFF8DB8A0,
    );
    rplSubject = await subjectRepo.create(
      name: 'Pemrograman',
      colorValue: 0xFF8FB4D6,
    );
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildTestWidget() {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        taskRepositoryProvider.overrideWithValue(taskRepo),
        subjectRepositoryProvider.overrideWithValue(subjectRepo),
        subjectsProvider.overrideWith(
          (ref) => Stream.value([mathSubject, rplSubject]),
        ),
      ],
      child: const MaterialApp(
        home: TasksScreen(),
      ),
    );
  }

  Future<void> cleanUp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('TasksScreen Today Dashboard Tests', () {
    testWidgets('renders header with day numeral and empty state when no tasks',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      final now = DateTime.now();
      final dayNumeral = now.day.toString().padLeft(2, '0');

      // Verify header numeral
      expect(find.text(dayNumeral), findsOneWidget);
      expect(find.text('Semua beres untuk hari ini.'), findsOneWidget);
      expect(find.text('Semua'), findsOneWidget);
      expect(find.text('Matematika'), findsOneWidget);
      expect(find.text('Pemrograman'), findsOneWidget);

      // Verify empty state
      expect(
        find.text('Hari ini bersih — waktu istirahat sejenak.'),
        findsOneWidget,
      );

      await cleanUp(tester);
    });

    testWidgets(
        'renders grouped tasks, status sentence, and allows toggling completion',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final now = DateTime.now();
      await taskRepo.create(
        title: 'Praktik Konfigurasi VLAN',
        subjectId: rplSubject.id,
        dueAt: DateTime(now.year, now.month, now.day, 23, 59),
        priority: Priority.urgent,
      );

      final taskOverdue = await taskRepo.create(
        title: 'Tugas Aljabar Matriks',
        subjectId: mathSubject.id,
        dueAt: now.subtract(const Duration(days: 1)),
        priority: Priority.important,
      );

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Check status sentence
      expect(find.textContaining('tugas lagi sebelum'), findsOneWidget);

      // Check group headers
      expect(find.text('TERLAMBAT'), findsOneWidget);
      expect(find.text('HARI INI'), findsOneWidget);

      // Check task titles
      expect(find.text('Praktik Konfigurasi VLAN'), findsOneWidget);
      expect(find.text('Tugas Aljabar Matriks'), findsOneWidget);

      // Check subject names on cards
      expect(find.text('Pemrograman'), findsWidgets);
      expect(find.text('Matematika'), findsWidgets);

      // Tap GlassBead on taskToday to complete it
      final glassBeads = find.byType(GlassBead);
      expect(glassBeads, findsNWidgets(2));
      await tester.tap(glassBeads.first);
      await tester.pumpAndSettle();

      // Verify task in DB is updated
      final updatedTask = await taskRepo.getById(taskOverdue.id);
      expect(updatedTask?.isDone, isTrue);

      // Completed section should now appear
      expect(find.text('SELESAI'), findsOneWidget);

      await cleanUp(tester);
    });

    testWidgets('collapses and expands completed tasks section',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final completed = await taskRepo.create(
        title: 'Tugas Selesai Kemarin',
        subjectId: mathSubject.id,
      );
      await taskRepo.markDone(completed.id);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Completed group header exists
      expect(find.text('SELESAI'), findsOneWidget);

      // By default completed tasks are collapsed
      expect(find.text('Tugas Selesai Kemarin'), findsNothing);

      // Tap header to expand
      await tester.tap(find.text('SELESAI'));
      await tester.pumpAndSettle();

      // Now it should be visible
      expect(find.text('Tugas Selesai Kemarin'), findsOneWidget);

      await cleanUp(tester);
    });

    testWidgets('swipe left deletes task with undo snackbar', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final task = await taskRepo.create(
        title: 'Tugas Yang Mau Dihapus',
        subjectId: mathSubject.id,
      );

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Tugas Yang Mau Dihapus'), findsOneWidget);

      // Swipe left on TaskCard
      await tester.drag(find.byType(TaskCard), const Offset(-500.0, 0.0));
      await tester.pumpAndSettle();

      // SnackBar should appear
      expect(find.text('Tugas dihapus'), findsOneWidget);
      expect(find.text('Batalkan'), findsOneWidget);

      // Task in DB is soft deleted
      final inDb = await taskRepo.getById(task.id);
      expect(inDb?.isDeleted, isTrue);

      // Tap undo
      await tester.tap(find.text('Batalkan'));
      await tester.pumpAndSettle();

      // Task should be restored
      final restored = await taskRepo.getById(task.id);
      expect(restored?.isDeleted, isFalse);

      await cleanUp(tester);
    });
  });
}
