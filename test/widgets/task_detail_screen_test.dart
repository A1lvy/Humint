import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/database/app_database.dart';
import 'package:humint/core/database/database_provider.dart';
import 'package:humint/features/subjects/data/local_subject_repository.dart';
import 'package:humint/features/subjects/data/subject_providers.dart';
import 'package:humint/features/subjects/domain/subject.dart';
import 'package:humint/features/tasks/data/local_task_repository.dart';
import 'package:humint/features/tasks/data/task_providers.dart';
import 'package:humint/features/tasks/domain/task.dart';
import 'package:humint/features/tasks/presentation/task_detail_screen.dart';

void main() {
  late AppDatabase db;
  late LocalSubjectRepository subjectRepo;
  late LocalTaskRepository taskRepo;
  late Subject mathSubject;

  setUp(() async {
    db = AppDatabase.forTestingExecutor(NativeDatabase.memory());
    subjectRepo = LocalSubjectRepository(db);
    taskRepo = LocalTaskRepository(db);

    mathSubject = await subjectRepo.create(
      name: 'Matematika Terapan',
      colorValue: 0xFF8DB8A0,
    );
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildTestWidget(String taskId) {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        taskRepositoryProvider.overrideWithValue(taskRepo),
        subjectRepositoryProvider.overrideWithValue(subjectRepo),
        subjectsProvider.overrideWith(
          (ref) => Stream.value([mathSubject]),
        ),
      ],
      child: MaterialApp(
        home: TaskDetailScreen(taskId: taskId),
      ),
    );
  }

  Future<void> cleanUp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('TaskDetailScreen Widget Tests', () {
    testWidgets('renders empty state when task ID is not found',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildTestWidget('non-existent-id'));
      await tester.pumpAndSettle();

      expect(find.text('Tugas Tidak Ditemukan'), findsOneWidget);
      expect(find.text('Kembali'), findsOneWidget);

      await cleanUp(tester);
    });

    testWidgets('renders task details, notes, subject, subtasks, and progress',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final task = await taskRepo.create(
        title: 'Praktikum Mikrokontroler Arduino',
        note: 'Gunakan sensor ultrasonik HC-SR04 dan LCD 16x2',
        subjectId: mathSubject.id,
        dueAt: DateTime.now().add(const Duration(days: 2)),
        priority: Priority.urgent,
        reminderOffsetMinutes: 60,
      );

      await taskRepo.addSubtask(
        taskId: task.id,
        title: 'Rangkai komponen di breadboard',
      );
      await taskRepo.addSubtask(
        taskId: task.id,
        title: 'Tulis skrip C++ Arduino',
      );

      await tester.pumpWidget(buildTestWidget(task.id));
      await tester.pumpAndSettle();

      // Check title and note
      expect(find.text('Praktikum Mikrokontroler Arduino'), findsOneWidget);
      expect(
        find.text('Gunakan sensor ultrasonik HC-SR04 dan LCD 16x2'),
        findsOneWidget,
      );

      // Check subject and priority
      expect(find.text('Matematika Terapan'), findsOneWidget);
      expect(find.text('MENDESAK'), findsOneWidget);

      // Check reminder info
      expect(find.text('1 jam sebelum tenggat'), findsOneWidget);

      // Check subtasks
      expect(find.text('Rangkai komponen di breadboard'), findsOneWidget);
      expect(find.text('Tulis skrip C++ Arduino'), findsOneWidget);
      expect(find.text('0/2 selesai'), findsOneWidget);

      // Check primary button
      final markDoneBtn = find.text('Tandai Selesai');
      await tester.scrollUntilVisible(
        markDoneBtn,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(markDoneBtn, findsOneWidget);

      await cleanUp(tester);
    });

    testWidgets(
        'toggles subtask and prompts confirmation when all subtasks done',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final task = await taskRepo.create(
        title: 'Tugas Proyek IoT',
        subjectId: mathSubject.id,
      );

      final subtask = await taskRepo.addSubtask(
        taskId: task.id,
        title: 'Langkah pertama dan satu-satunya',
      );

      await tester.pumpWidget(buildTestWidget(task.id));
      await tester.pumpAndSettle();

      // Tap subtask to complete it
      await tester.tap(find.text('Langkah pertama dan satu-satunya'));
      await tester.pumpAndSettle();

      // Subtask is marked done in DB
      final subtasksInDb = await (db.select(db.subtasksTable)
            ..where((s) => s.id.equals(subtask.id)))
          .get();
      expect(subtasksInDb.first.isDone, isTrue);

      // Confirmation SnackBar appears
      expect(
          find.text('Semua sub-tugas beres. Tandai selesai?'), findsOneWidget);

      await cleanUp(tester);
    });

    testWidgets('toggles task completion using primary button', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final task = await taskRepo.create(
        title: 'Tugas Tombol Utama',
        subjectId: mathSubject.id,
      );

      await tester.pumpWidget(buildTestWidget(task.id));
      await tester.pumpAndSettle();

      // Tap "Tandai Selesai"
      final markDoneBtn = find.text('Tandai Selesai');
      await tester.tap(markDoneBtn);
      await tester.pumpAndSettle();

      // Button should now show "Batalkan Selesai"
      expect(find.text('Batalkan Selesai'), findsOneWidget);

      final inDb = await taskRepo.getById(task.id);
      expect(inDb?.isDone, isTrue);

      await cleanUp(tester);
    });
  });
}
