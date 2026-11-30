import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/database/app_database.dart';
import 'package:humint/core/database/database_provider.dart';
import 'package:humint/core/routing/app_router.dart';
import 'package:humint/core/widgets/glass_bead.dart';
import 'package:humint/features/subjects/data/local_subject_repository.dart';
import 'package:humint/features/subjects/data/subject_providers.dart';
import 'package:humint/features/subjects/domain/subject.dart';
import 'package:humint/features/tasks/data/local_task_repository.dart';
import 'package:humint/features/tasks/data/task_providers.dart';
import 'package:humint/features/tasks/domain/task.dart';
import 'package:humint/features/tasks/presentation/widgets/add_edit_task_sheet.dart';
import 'package:humint/features/tasks/presentation/widgets/task_card.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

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
      name: 'Pemrograman Web',
      colorValue: 0xFF8FB4D6,
    );
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildRouterApp({String initialLocation = AppRoutes.home}) {
    final router = createAppRouter(initialLocation: initialLocation);
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        taskRepositoryProvider.overrideWithValue(taskRepo),
        subjectRepositoryProvider.overrideWithValue(subjectRepo),
        subjectsProvider.overrideWith(
          (ref) => Stream.value([sampleSubject]),
        ),
      ],
      child: MaterialApp.router(
        routerConfig: router,
      ),
    );
  }

  Future<void> cleanUp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('Task Card Navigation & Task Detail Interaction Tests', () {
    testWidgets(
        '1 & 2. Tapping TaskCard opens Task Detail and passes correct task ID',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final task = await taskRepo.create(
        title: 'Desain Wireframe Humint',
        note: 'Gunakan komponen Figma dan export aset',
        subjectId: sampleSubject.id,
        dueAt: DateTime.now().add(const Duration(hours: 4)),
        priority: Priority.urgent,
        reminderOffsetMinutes: 30,
      );

      await tester.pumpWidget(buildRouterApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Desain Wireframe Humint'), findsOneWidget);
      expect(find.byKey(ValueKey('task-card-${task.id}')), findsOneWidget);

      // Tap on the task title (main body of the card)
      await tester.tap(find.text('Desain Wireframe Humint'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Verify TaskDetailScreen is open
      expect(find.text('Detail Tugas'), findsOneWidget);
      // Verify task details are displayed
      expect(find.text('Desain Wireframe Humint'), findsOneWidget);
      expect(
          find.text('Gunakan komponen Figma dan export aset'), findsOneWidget);
      expect(find.text('Pemrograman Web'), findsOneWidget);
      expect(find.text('MENDESAK'), findsOneWidget);
      expect(find.text('30 menit sebelum tenggat'), findsOneWidget);

      await cleanUp(tester);
    });

    testWidgets('3. Task Detail loads the correct database record and subtasks',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final task = await taskRepo.create(
        title: 'Konfigurasi Server Nginx',
        note: 'Reverse proxy ke port 8080',
        subjectId: sampleSubject.id,
      );

      await taskRepo.addSubtask(
        taskId: task.id,
        title: 'Instal paket nginx',
      );
      await taskRepo.addSubtask(
        taskId: task.id,
        title: 'Edit file default.conf',
      );

      await tester.pumpWidget(
        buildRouterApp(initialLocation: '/task/${task.id}'),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Detail Tugas'), findsOneWidget);
      expect(find.text('Konfigurasi Server Nginx'), findsOneWidget);
      expect(find.text('Reverse proxy ke port 8080'), findsOneWidget);
      expect(find.text('Instal paket nginx'), findsOneWidget);
      expect(find.text('Edit file default.conf'), findsOneWidget);
      expect(find.text('0/2 selesai'), findsOneWidget);

      await cleanUp(tester);
    });

    testWidgets(
        '4. GlassBead toggles completion without navigating to Task Detail',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final task = await taskRepo.create(
        title: 'Tugas Toggle Bead Saja',
        subjectId: sampleSubject.id,
      );

      await tester.pumpWidget(buildRouterApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Tugas Toggle Bead Saja'), findsOneWidget);

      // Tap on the GlassBead checkbox
      await tester.tap(find.byType(GlassBead).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Task is marked done in database
      final updated = await taskRepo.getById(task.id);
      expect(updated?.isDone, isTrue);

      // Should NOT have navigated to TaskDetailScreen
      expect(find.text('Detail Tugas'), findsNothing);

      await cleanUp(tester);
    });

    testWidgets(
        '5. Swipe gestures retain existing behavior (right = complete, left = delete)',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final task1 = await taskRepo.create(
        title: 'Tugas Swipe Kanan Selesai',
        subjectId: sampleSubject.id,
      );
      final task2 = await taskRepo.create(
        title: 'Tugas Swipe Kiri Hapus',
        subjectId: sampleSubject.id,
      );

      await tester.pumpWidget(buildRouterApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Swipe right on first task to complete
      final card1 = find.widgetWithText(TaskCard, 'Tugas Swipe Kanan Selesai');
      await tester.drag(card1, const Offset(400.0, 0.0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final updatedTask1 = await taskRepo.getById(task1.id);
      expect(updatedTask1?.isDone, isTrue);

      // Swipe left on second task to delete
      final card2 = find.widgetWithText(TaskCard, 'Tugas Swipe Kiri Hapus');
      await tester.drag(card2, const Offset(-400.0, 0.0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final updatedTask2 = await taskRepo.getById(task2.id);
      expect(updatedTask2?.isDeleted, isTrue);
      expect(find.text('Tugas dihapus'), findsOneWidget);
      expect(find.text('Batalkan'), findsOneWidget);

      await cleanUp(tester);
    });

    testWidgets('6. Edit action in Task Detail opens AddEditTaskSheet',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final task = await taskRepo.create(
        title: 'Tugas Sebelum Diedit',
        note: 'Catatan awal',
        subjectId: sampleSubject.id,
      );

      await tester.pumpWidget(
        buildRouterApp(initialLocation: '/task/${task.id}'),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Detail Tugas'), findsOneWidget);

      // Find edit pencil icon in AppBar and tap it
      final editButton = find.byTooltip('Edit Tugas');
      expect(editButton, findsOneWidget);
      await tester.tap(editButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // AddEditTaskSheet should be opened
      expect(find.byType(AddEditTaskSheet), findsOneWidget);
      expect(find.text('Edit Tugas'), findsOneWidget);

      await cleanUp(tester);
    });

    testWidgets('7. Back navigation from Task Detail returns to previous tab',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await taskRepo.create(
        title: 'Tugas Uji Navigasi Balik',
        subjectId: sampleSubject.id,
      );

      await tester.pumpWidget(buildRouterApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Tugas Uji Navigasi Balik'), findsOneWidget);

      // Tap card to open Task Detail
      await tester.tap(find.text('Tugas Uji Navigasi Balik'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Detail Tugas'), findsOneWidget);

      // Tap back button
      final backButton = find.byIcon(PhosphorIconsRegular.caretLeft);
      await tester.tap(backButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Verify we are back on home dashboard
      expect(find.text('Detail Tugas'), findsNothing);
      expect(find.text('Tugas Uji Navigasi Balik'), findsOneWidget);

      await cleanUp(tester);
    });

    testWidgets('8. Missing, deleted, or invalid task IDs are handled safely',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        buildRouterApp(initialLocation: '/task/invalid-uuid-404'),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Tugas Tidak Ditemukan'), findsOneWidget);
      expect(find.text('Kembali'), findsOneWidget);

      // Tap 'Kembali' button
      await tester.tap(find.text('Kembali'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Returns to home dashboard safely
      expect(find.text('Tugas Tidak Ditemukan'), findsNothing);

      await cleanUp(tester);
    });

    testWidgets(
        '9. Opening TaskDetail from All Tasks screen and returning back',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await taskRepo.create(
        title: 'Tugas Dari Halaman Semua',
        subjectId: sampleSubject.id,
      );

      await tester.pumpWidget(
        buildRouterApp(initialLocation: AppRoutes.allTasks),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Semua Tugas'), findsOneWidget);
      expect(find.text('Tugas Dari Halaman Semua'), findsOneWidget);

      // Tap on the task card from All Tasks screen
      await tester.tap(find.text('Tugas Dari Halaman Semua'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // TaskDetail is opened
      expect(find.text('Detail Tugas'), findsOneWidget);
      expect(find.text('Tugas Dari Halaman Semua'), findsOneWidget);

      // Tap back button
      final backButton = find.byIcon(PhosphorIconsRegular.caretLeft);
      await tester.tap(backButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Returns to All Tasks screen
      expect(find.text('Detail Tugas'), findsNothing);
      expect(find.text('Semua Tugas'), findsOneWidget);

      await cleanUp(tester);
    });

    testWidgets(
        '10. Direct deep-link access without previous route falls back safely on back navigation',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final task = await taskRepo.create(
        title: 'Tugas Akses Deep Link Langsung',
        subjectId: sampleSubject.id,
      );

      await tester.pumpWidget(
        buildRouterApp(initialLocation: '/task/${task.id}'),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Detail Tugas'), findsOneWidget);
      expect(find.text('Tugas Akses Deep Link Langsung'), findsOneWidget);

      // Tap back button without a preceding navigation history
      final backButton = find.byIcon(PhosphorIconsRegular.caretLeft);
      await tester.tap(backButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Should safely redirect to home route
      expect(find.text('Detail Tugas'), findsNothing);
      expect(find.text('Tugas Akses Deep Link Langsung'), findsOneWidget);

      await cleanUp(tester);
    });

    testWidgets('11. Soft-deleted task displays empty state fallback',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final task = await taskRepo.create(
        title: 'Tugas Yang Dihapus Sebelumnya',
        subjectId: sampleSubject.id,
      );
      await taskRepo.softDelete(task.id);

      await tester.pumpWidget(
        buildRouterApp(initialLocation: '/task/${task.id}'),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Should show not found empty state
      expect(find.text('Tugas Tidak Ditemukan'), findsOneWidget);
      expect(find.text('Kembali'), findsOneWidget);

      await cleanUp(tester);
    });

    testWidgets(
        '12. TaskDetail screen updates in real time when TasksTable or SubtasksTable changes',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final task = await taskRepo.create(
        title: 'Tugas Awal Reaktif',
        subjectId: sampleSubject.id,
      );

      await tester.pumpWidget(
        buildRouterApp(initialLocation: '/task/${task.id}'),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Tugas Awal Reaktif'), findsOneWidget);

      // 1. Edit task title in DB -> UI updates in real-time
      await taskRepo.update(task.copyWith(title: 'Tugas Judul Diperbarui'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Tugas Judul Diperbarui'), findsOneWidget);

      // 2. Add subtask in DB -> UI displays subtask in real-time
      final sub = await taskRepo.addSubtask(
        taskId: task.id,
        title: 'Sub-tugas Reaktif Baru',
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Sub-tugas Reaktif Baru'), findsOneWidget);

      // 3. Complete subtask in DB -> UI reflects completed state
      await taskRepo.toggleSubtask(sub.id);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('1/1 selesai'), findsOneWidget);

      // 4. Soft delete parent task in DB -> UI switches to empty state
      await taskRepo.softDelete(task.id);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Tugas Tidak Ditemukan'), findsOneWidget);

      await cleanUp(tester);
    });
  });
}
