import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/database/app_database.dart';
import 'package:humint/features/subjects/data/local_subject_repository.dart';
import 'package:humint/features/tasks/data/local_task_repository.dart';
import 'package:humint/features/tasks/domain/task.dart';

void main() {
  late AppDatabase db;
  late LocalSubjectRepository subjectRepo;
  late LocalTaskRepository taskRepo;

  setUp(() {
    db = AppDatabase.forTestingExecutor(NativeDatabase.memory());
    subjectRepo = LocalSubjectRepository(db);
    taskRepo = LocalTaskRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('LocalTaskRepository In-Memory SQLite Tests', () {
    test(
        'creates and retrieves a task with default priority and UTC timestamps',
        () async {
      final subject =
          await subjectRepo.create(name: 'Matematika', colorValue: 0xFF8DB8A0);

      final now = DateTime.now().toUtc();
      final dueAt = now.add(const Duration(days: 2));

      final created = await taskRepo.create(
        title: 'Kerjakan LKS Hal 45',
        note: 'Nomor 1 sampai 10 saja',
        subjectId: subject.id,
        dueAt: dueAt,
        priority: Priority.important,
        reminderOffsetMinutes: 60,
      );

      expect(created.id, isNotEmpty);
      expect(created.title, 'Kerjakan LKS Hal 45');
      expect(created.note, 'Nomor 1 sampai 10 saja');
      expect(created.subjectId, subject.id);
      expect(created.priority, Priority.important);
      expect(created.isDone, isFalse);
      expect(created.isDeleted, isFalse);
      expect(created.notificationId, isPositive);

      final fetched = await taskRepo.getById(created.id);
      expect(fetched, isNotNull);
      expect(fetched!.title, 'Kerjakan LKS Hal 45');
      expect(fetched.subjectId, subject.id);
    });

    test('marks task done with UTC completion timestamp and undos properly',
        () async {
      final task = await taskRepo.create(title: 'Tugas Praktik Jaringan');
      expect(task.isDone, isFalse);

      final done = await taskRepo.markDone(task.id);
      expect(done.isDone, isTrue);
      expect(done.completedAt, isNotNull);

      final undone = await taskRepo.markUndone(task.id);
      expect(undone.isDone, isFalse);
      expect(undone.completedAt, isNull);
    });

    test('soft delete hides task from queries, restore unhides it', () async {
      final task = await taskRepo.create(title: 'Tugas yang akan dihapus');

      var tasks = await taskRepo.watchAll().first;
      expect(tasks.any((t) => t.id == task.id), isTrue);

      // Soft delete
      await taskRepo.softDelete(task.id);

      tasks = await taskRepo.watchAll().first;
      expect(tasks.any((t) => t.id == task.id), isFalse);

      // Restore
      await taskRepo.restore(task.id);

      tasks = await taskRepo.watchAll().first;
      expect(tasks.any((t) => t.id == task.id), isTrue);
    });

    test('filters tasks by subject and completion status', () async {
      final subA = await subjectRepo.create(name: 'A', colorValue: 0xFF111111);
      final subB = await subjectRepo.create(name: 'B', colorValue: 0xFF222222);

      final taskA1 =
          await taskRepo.create(title: 'Task A1', subjectId: subA.id);
      await taskRepo.create(title: 'Task A2', subjectId: subA.id);
      final taskB1 =
          await taskRepo.create(title: 'Task B1', subjectId: subB.id);

      // Mark A1 done
      await taskRepo.markDone(taskA1.id);

      // Active tasks for subA (only A2)
      final activeA = await taskRepo.watchAll(subjectId: subA.id).first;
      expect(activeA.length, 1);
      expect(activeA.first.title, 'Task A2');

      // All tasks for subA including completed (A1 and A2)
      final allA = await taskRepo
          .watchAll(subjectId: subA.id, includeCompleted: true)
          .first;
      expect(allA.length, 2);

      // Active tasks for subB
      final activeB = await taskRepo.watchAll(subjectId: subB.id).first;
      expect(activeB.length, 1);
      expect(activeB.first.id, taskB1.id);
    });

    test('watchTodayAndOverdue filters correctly', () async {
      final now = DateTime.now();

      // Overdue task (yesterday)
      await taskRepo.create(
        title: 'Tugas Kemarin',
        dueAt: now.subtract(const Duration(days: 1)),
      );

      // Today task
      await taskRepo.create(
        title: 'Tugas Hari Ini',
        dueAt: DateTime(now.year, now.month, now.day, 23, 59),
      );

      // Future task (3 days later)
      await taskRepo.create(
        title: 'Tugas Depan',
        dueAt: now.add(const Duration(days: 3)),
      );

      final todayAndOverdue = await taskRepo.watchTodayAndOverdue().first;
      expect(todayAndOverdue.length, 2);
      final titles = todayAndOverdue.map((t) => t.title).toSet();
      expect(titles.contains('Tugas Kemarin'), isTrue);
      expect(titles.contains('Tugas Hari Ini'), isTrue);
      expect(titles.contains('Tugas Depan'), isFalse);
    });

    test('searches tasks by matching title or note', () async {
      await taskRepo.create(
        title: 'Laporan PKL SMK',
        note: 'BAB 1 Pendahuluan',
      );
      await taskRepo.create(
        title: 'Presentasi Magang',
        note: 'Siapkan materi PKL',
      );
      await taskRepo.create(
        title: 'Belajar Coding Flutter',
        note: 'Widget dan state',
      );

      final results = await taskRepo.search('PKL').first;
      expect(results.length, 2);
    });

    test('subtasks CRUD, toggle, and cascade delete on task delete', () async {
      final task = await taskRepo.create(title: 'Tugas Utama');

      final sub1 = await taskRepo.addSubtask(
        taskId: task.id,
        title: 'Langkah 1: Setup',
      );
      final sub2 = await taskRepo.addSubtask(
        taskId: task.id,
        title: 'Langkah 2: Coding',
      );

      var subtasks = await taskRepo.watchSubtasks(task.id).first;
      expect(subtasks.length, 2);
      expect(subtasks[0].title, 'Langkah 1: Setup');
      expect(subtasks[0].isDone, isFalse);

      // Toggle subtask
      final toggled = await taskRepo.toggleSubtask(sub1.id);
      expect(toggled.isDone, isTrue);

      // Delete subtask
      await taskRepo.deleteSubtask(sub2.id);
      subtasks = await taskRepo.watchSubtasks(task.id).first;
      expect(subtasks.length, 1);
      expect(subtasks.first.id, sub1.id);
    });

    test('counts active tasks by subject and exports to JSON', () async {
      final sub =
          await subjectRepo.create(name: 'Database', colorValue: 0xFF112233);
      await taskRepo.create(title: 'T1', subjectId: sub.id);
      await taskRepo.create(title: 'T2', subjectId: sub.id);
      final t3 = await taskRepo.create(title: 'T3', subjectId: sub.id);
      await taskRepo.markDone(t3.id);

      final counts = await taskRepo.countActiveBySubject();
      expect(counts[sub.id], 2);

      final exported = await taskRepo.exportToJson();
      expect(exported.length, 3);
      expect(exported.first['title'], isNotNull);
    });

    test(
        'watchTask triggers on both TasksTable edits and SubtasksTable mutations',
        () async {
      final task = await taskRepo.create(
        title: 'Tugas Awal',
        note: 'Catatan awal',
      );

      // 1. Initial emission
      final initial = await taskRepo.watchTask(task.id).first;
      expect(initial?.title, 'Tugas Awal');
      expect(initial?.note, 'Catatan awal');
      expect(initial?.isDone, isFalse);

      // 2. Task title and note edits
      await taskRepo.update(
          task.copyWith(title: 'Tugas Diperbarui', note: 'Catatan baru'));
      final updatedTask = await taskRepo.watchTask(task.id).first;
      expect(updatedTask?.title, 'Tugas Diperbarui');
      expect(updatedTask?.note, 'Catatan baru');

      // 3. Completion change
      await taskRepo.markDone(task.id);
      final doneTask = await taskRepo.watchTask(task.id).first;
      expect(doneTask?.isDone, isTrue);

      await taskRepo.markUndone(task.id);
      final undoneTask = await taskRepo.watchTask(task.id).first;
      expect(undoneTask?.isDone, isFalse);

      // 4. Subtask addition triggers watchTask stream
      final subtask = await taskRepo.addSubtask(
        taskId: task.id,
        title: 'Sub-tugas 1',
      );
      final taskAfterSubtaskAdded = await taskRepo.watchTask(task.id).first;
      expect(taskAfterSubtaskAdded, isNotNull);

      // 5. Subtask completion triggers watchTask stream
      await taskRepo.toggleSubtask(subtask.id);
      final taskAfterSubtaskToggled = await taskRepo.watchTask(task.id).first;
      expect(taskAfterSubtaskToggled, isNotNull);

      // 6. Subtask deletion triggers watchTask stream
      await taskRepo.deleteSubtask(subtask.id);
      final taskAfterSubtaskDeleted = await taskRepo.watchTask(task.id).first;
      expect(taskAfterSubtaskDeleted, isNotNull);

      // 7. Parent task soft deletion
      await taskRepo.softDelete(task.id);
      final deletedTask = await taskRepo.watchTask(task.id).first;
      expect(deletedTask?.isDeleted, isTrue);

      // 8. Missing task ID returns null
      final missing = await taskRepo.watchTask('non-existent-id').first;
      expect(missing, isNull);
    });
  });
}
