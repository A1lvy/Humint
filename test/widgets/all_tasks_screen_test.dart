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
import 'package:humint/features/tasks/presentation/all_tasks_screen.dart';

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
      name: 'Pemrograman Web',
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
        home: AllTasksScreen(),
      ),
    );
  }

  Future<void> cleanUp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('AllTasksScreen Widget Tests', () {
    testWidgets('renders search bar, status filters, and empty state',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Semua Tugas'), findsOneWidget);
      expect(find.text('Cari tugas atau catatan...'), findsOneWidget);
      expect(find.text('Aktif'), findsOneWidget);
      expect(find.text('Selesai'), findsOneWidget);
      expect(find.text('Semua'), findsWidgets);
      expect(
          find.text('Belum ada tugas yang perlu dikerjakan.'), findsOneWidget);

      await cleanUp(tester);
    });

    testWidgets('searches tasks by matching title or note', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await taskRepo.create(
        title: 'Belajar Flutter State Management',
        note: 'Gunakan Riverpod dan Drift',
        subjectId: rplSubject.id,
      );

      await taskRepo.create(
        title: 'Mengerjakan Soal Statistika',
        note: 'Buku paket halaman 88',
        subjectId: mathSubject.id,
      );

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Belajar Flutter State Management'), findsOneWidget);
      expect(find.text('Mengerjakan Soal Statistika'), findsOneWidget);

      // Search by title keyword
      final searchField = find.byType(TextField);
      await tester.enterText(searchField, 'Flutter');
      await tester.pumpAndSettle();

      expect(find.text('Belajar Flutter State Management'), findsOneWidget);
      expect(find.text('Mengerjakan Soal Statistika'), findsNothing);

      // Search by note keyword
      await tester.enterText(searchField, 'halaman 88');
      await tester.pumpAndSettle();

      expect(find.text('Belajar Flutter State Management'), findsNothing);
      expect(find.text('Mengerjakan Soal Statistika'), findsOneWidget);

      await cleanUp(tester);
    });

    testWidgets('filters by status: active, completed, and all',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await taskRepo.create(
        title: 'Tugas Masih Aktif',
        subjectId: mathSubject.id,
      );

      final doneTask = await taskRepo.create(
        title: 'Tugas Sudah Selesai',
        subjectId: rplSubject.id,
      );
      await taskRepo.markDone(doneTask.id);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // By default filter is "Aktif"
      expect(find.text('Tugas Masih Aktif'), findsOneWidget);
      expect(find.text('Tugas Sudah Selesai'), findsNothing);

      // Tap "Selesai" status filter
      await tester.tap(find.text('Selesai'));
      await tester.pumpAndSettle();

      expect(find.text('Tugas Masih Aktif'), findsNothing);
      expect(find.text('Tugas Sudah Selesai'), findsOneWidget);

      // Tap "Semua" status filter (the button in the status row)
      final semuaFilters = find.text('Semua');
      await tester.tap(semuaFilters.first);
      await tester.pumpAndSettle();

      expect(find.text('Tugas Masih Aktif'), findsOneWidget);
      expect(find.text('Tugas Sudah Selesai'), findsOneWidget);

      await cleanUp(tester);
    });
  });
}
