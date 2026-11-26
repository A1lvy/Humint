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
import 'package:humint/features/tasks/presentation/widgets/add_edit_task_sheet.dart';

void main() {
  late AppDatabase db;
  late LocalSubjectRepository subjectRepo;
  late LocalTaskRepository taskRepo;
  late Subject sampleSubject;

  setUp(() async {
    db = AppDatabase.forTestingExecutor(NativeDatabase.memory());
    subjectRepo = LocalSubjectRepository(db);
    taskRepo = LocalTaskRepository(db);
    sampleSubject = await subjectRepo.create(
      name: 'Matematika',
      colorValue: 0xFF8DB8A0,
    );
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildTestWidget({Task? taskToEdit}) {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        taskRepositoryProvider.overrideWithValue(taskRepo),
        subjectRepositoryProvider.overrideWithValue(subjectRepo),
        subjectsProvider.overrideWith((ref) => Stream.value([sampleSubject])),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: AddEditTaskSheet(taskToEdit: taskToEdit),
        ),
      ),
    );
  }

  group('AddEditTaskSheet Widget Tests', () {
    testWidgets('renders all input fields, presets, priority, and save button',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Check Header
      expect(find.text('Tambah Tugas'), findsOneWidget);

      // Check Inputs
      expect(find.text('Judul Tugas'), findsOneWidget);
      expect(find.text('Catatan (opsional)'), findsOneWidget);
      expect(find.text('Mata Pelajaran'), findsOneWidget);
      expect(find.text('Matematika'), findsOneWidget);
      expect(find.text('Tanpa Mapel'), findsOneWidget);

      // Check Deadline Presets
      expect(find.text('Hari ini 23.59'), findsOneWidget);
      expect(find.text('Besok'), findsOneWidget);
      expect(find.text('Jumat'), findsOneWidget);
      expect(find.text('Minggu depan'), findsOneWidget);

      // Check Priorities
      expect(find.text('Biasa'), findsOneWidget);
      expect(find.text('Penting'), findsOneWidget);
      expect(find.text('Mendesak'), findsOneWidget);

      // Scroll to subtasks section
      final scrollableFinder = find.byType(Scrollable).first;
      final subtaskHint = find.text('Tambah sub-tugas... (tekan Enter)');
      await tester.scrollUntilVisible(subtaskHint, 150,
          scrollable: scrollableFinder);
      await tester.pumpAndSettle();
      expect(subtaskHint, findsOneWidget);

      // Scroll to save button
      final saveBtn = find.text('Simpan Tugas');
      await tester.scrollUntilVisible(saveBtn, 150,
          scrollable: scrollableFinder);
      await tester.pumpAndSettle();
      expect(saveBtn, findsOneWidget);
    });

    testWidgets('rejects empty or whitespace-only title on submit',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      final scrollableFinder = find.byType(Scrollable).first;
      final saveButton = find.text('Simpan Tugas');
      await tester.scrollUntilVisible(saveButton, 150,
          scrollable: scrollableFinder);
      await tester.pumpAndSettle();
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(find.text('Judul tugas tidak boleh kosong'), findsOneWidget);
    });

    testWidgets('adds subtask items dynamically', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      final scrollableFinder = find.byType(Scrollable).first;
      final subtaskInput = find.widgetWithText(
        TextField,
        'Tambah sub-tugas... (tekan Enter)',
      );
      await tester.scrollUntilVisible(subtaskInput, 150,
          scrollable: scrollableFinder);
      await tester.pumpAndSettle();

      await tester.enterText(subtaskInput, 'Buka buku hal 20');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text('Buka buku hal 20'), findsOneWidget);
    });

    testWidgets('creates task and persists it into database', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Enter Title
      final titleField = find.widgetWithText(
        TextField,
        'Misal: Latihan Praktik Jaringan',
      );
      await tester.enterText(titleField, 'Tugas Aljabar Linear');

      // Select Subject
      await tester.tap(find.text('Matematika'));
      await tester.pumpAndSettle();

      // Select Deadline preset (Besok)
      await tester.tap(find.text('Besok'));
      await tester.pumpAndSettle();

      // Select Priority (Penting)
      final scrollableFinder = find.byType(Scrollable).first;
      final pentingFinder = find.text('Penting');
      await tester.scrollUntilVisible(pentingFinder, 150,
          scrollable: scrollableFinder);
      await tester.pumpAndSettle();
      await tester.tap(pentingFinder);
      await tester.pumpAndSettle();

      // Submit
      final saveBtn = find.text('Simpan Tugas');
      await tester.scrollUntilVisible(saveBtn, 150,
          scrollable: scrollableFinder);
      await tester.pumpAndSettle();
      await tester.tap(saveBtn);
      // Use pump() with a short delay rather than pumpAndSettle() because
      // maybePop() on a non-modal Scaffold has nothing to pop and would
      // cause pumpAndSettle() to time out.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Verify in DB
      final tasks = await db.select(db.tasksTable).get();
      expect(tasks.length, 1);
      expect(tasks.first.title, 'Tugas Aljabar Linear');
      expect(tasks.first.priority, 1);
      expect(tasks.first.dueAt, isNotNull);
      expect(tasks.first.subjectId, sampleSubject.id);
    });

    testWidgets('supports selecting custom reminder offset', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Enter Title
      final titleField = find.widgetWithText(
        TextField,
        'Misal: Latihan Praktik Jaringan',
      );
      await tester.enterText(titleField, 'Tugas Kustom Pengingat');

      // Select deadline first so reminder chips are enabled
      await tester.tap(find.text('Besok'));
      await tester.pumpAndSettle();

      // Scroll to Kustom reminder chip
      final scrollableFinder = find.byType(Scrollable).first;
      final kustomChip = find.text('Kustom');
      await tester.scrollUntilVisible(kustomChip, 150,
          scrollable: scrollableFinder);
      await tester.pumpAndSettle();
      await tester.tap(kustomChip);
      await tester.pumpAndSettle();

      // Pick quick 30 mnt option
      expect(find.text('Pengingat Kustom'), findsOneWidget);
      await tester.tap(find.text('30 mnt'));
      await tester.pumpAndSettle();

      expect(find.text('30 mnt sblm'), findsOneWidget);

      // Save task
      final saveBtn = find.text('Simpan Tugas');
      await tester.scrollUntilVisible(saveBtn, 150,
          scrollable: scrollableFinder);
      await tester.pumpAndSettle();
      await tester.tap(saveBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final tasks = await db.select(db.tasksTable).get();
      expect(tasks.length, 1);
      expect(tasks.first.reminderOffsetMinutes, 30);
    });
  });
}
