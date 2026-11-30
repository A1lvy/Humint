import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/features/stats/domain/productivity_stats.dart';
import 'package:humint/features/subjects/domain/subject.dart';
import 'package:humint/features/tasks/domain/task.dart';

void main() {
  final testSubject1 = Subject(
    id: 'sub-1',
    name: 'Matematika',
    colorValue: AppColors.subjectSky.toARGB32(),
    sortOrder: 0,
    createdAt: DateTime.utc(2026, 1, 1),
    updatedAt: DateTime.utc(2026, 1, 1),
  );

  final testSubject2 = Subject(
    id: 'sub-2',
    name: 'Basis Data',
    colorValue: AppColors.subjectClay.toARGB32(),
    sortOrder: 1,
    createdAt: DateTime.utc(2026, 1, 1),
    updatedAt: DateTime.utc(2026, 1, 1),
  );

  Task makeTask({
    required String id,
    String? subjectId,
    DateTime? dueAt,
    DateTime? completedAt,
    DateTime? deletedAt,
  }) {
    return Task(
      id: id,
      title: 'Task $id',
      priority: Priority.normal,
      notificationId: 100,
      syncState: 0,
      createdAt: DateTime.utc(2026, 1, 1),
      updatedAt: DateTime.utc(2026, 1, 1),
      subjectId: subjectId,
      dueAt: dueAt,
      completedAt: completedAt,
      deletedAt: deletedAt,
    );
  }

  group('ProductivityCalculator Tests', () {
    test('returns empty stats when task list is empty', () {
      final stats = ProductivityCalculator.calculate(
        tasks: [],
        subjects: [testSubject1],
      );

      expect(stats.totalTasks, 0);
      expect(stats.completedTasks, 0);
      expect(stats.completionRate, 0.0);
      expect(stats.deadlineTasks, 0);
      expect(stats.onTimeTasks, 0);
      expect(stats.onTimeRate, 0.0);
      expect(stats.currentStreak, 0);
      expect(stats.subjectProgressList, isEmpty);
    });

    test('ignores soft-deleted tasks', () {
      final tasks = [
        makeTask(id: '1', completedAt: DateTime.utc(2026, 5, 10)),
        makeTask(
          id: '2',
          completedAt: DateTime.utc(2026, 5, 10),
          deletedAt: DateTime.utc(2026, 5, 11),
        ),
      ];

      final stats = ProductivityCalculator.calculate(
        tasks: tasks,
        subjects: [testSubject1],
      );

      expect(stats.totalTasks, 1);
      expect(stats.completedTasks, 1);
    });

    test(
        'strictly excludes tasks without deadline (dueAt == null) from on-time rate and streak',
        () {
      final refDate = DateTime(2026, 5, 15, 12, 0);
      final tasks = [
        // Completed task WITHOUT deadline
        makeTask(
          id: '1',
          dueAt: null,
          completedAt: DateTime(2026, 5, 15, 10, 0),
        ),
        // Completed task WITH deadline (on time)
        makeTask(
          id: '2',
          dueAt: DateTime(2026, 5, 15, 18, 0),
          completedAt: DateTime(2026, 5, 15, 11, 0),
        ),
        // Completed task WITH deadline (late)
        makeTask(
          id: '3',
          dueAt: DateTime(2026, 5, 15, 8, 0),
          completedAt: DateTime(2026, 5, 15, 11, 0),
        ),
      ];

      final stats = ProductivityCalculator.calculate(
        tasks: tasks,
        subjects: [testSubject1],
        referenceDate: refDate,
      );

      expect(stats.totalTasks, 3);
      expect(stats.completedTasks, 3);
      expect(stats.completionRate, 1.0);

      // Only task 2 and 3 have deadlines
      expect(stats.deadlineTasks, 2);
      // Only task 2 was completed on or before dueAt
      expect(stats.onTimeTasks, 1);
      expect(stats.onTimeRate, 0.5);
    });

    test('calculates streak correctly for active streak ending today', () {
      final refDate = DateTime(2026, 5, 15, 12, 0); // Friday
      final tasks = [
        // Completed on-time today (May 15)
        makeTask(
          id: 't-today',
          dueAt: DateTime(2026, 5, 15, 20, 0),
          completedAt: DateTime(2026, 5, 15, 10, 0),
        ),
        // Completed on-time yesterday (May 14)
        makeTask(
          id: 't-yest',
          dueAt: DateTime(2026, 5, 14, 20, 0),
          completedAt: DateTime(2026, 5, 14, 15, 0),
        ),
        // Completed on-time 2 days ago (May 13)
        makeTask(
          id: 't-2days',
          dueAt: DateTime(2026, 5, 13, 20, 0),
          completedAt: DateTime(2026, 5, 13, 14, 0),
        ),
      ];

      final stats = ProductivityCalculator.calculate(
        tasks: tasks,
        subjects: [],
        referenceDate: refDate,
      );

      expect(stats.currentStreak, 3);
    });

    test(
        'retains streak from yesterday if student has not completed task today yet',
        () {
      final refDate =
          DateTime(2026, 5, 15, 12, 0); // Today is May 15, no completions yet
      final tasks = [
        // Completed on-time yesterday (May 14)
        makeTask(
          id: 't-yest',
          dueAt: DateTime(2026, 5, 14, 20, 0),
          completedAt: DateTime(2026, 5, 14, 15, 0),
        ),
        // Completed on-time 2 days ago (May 13)
        makeTask(
          id: 't-2days',
          dueAt: DateTime(2026, 5, 13, 20, 0),
          completedAt: DateTime(2026, 5, 13, 14, 0),
        ),
      ];

      final stats = ProductivityCalculator.calculate(
        tasks: tasks,
        subjects: [],
        referenceDate: refDate,
      );

      expect(stats.currentStreak, 2);
    });

    test('streak is 0 if broken (no on-time completion today or yesterday)',
        () {
      final refDate = DateTime(2026, 5, 15, 12, 0);
      final tasks = [
        // Completed on-time 2 days ago (May 13), but May 14 and 15 were empty
        makeTask(
          id: 't-2days',
          dueAt: DateTime(2026, 5, 13, 20, 0),
          completedAt: DateTime(2026, 5, 13, 14, 0),
        ),
      ];

      final stats = ProductivityCalculator.calculate(
        tasks: tasks,
        subjects: [],
        referenceDate: refDate,
      );

      expect(stats.currentStreak, 0);
    });

    test('calculates per-subject task progress accurately', () {
      final tasks = [
        makeTask(
            id: '1', subjectId: 'sub-1', completedAt: DateTime.utc(2026, 5, 1)),
        makeTask(id: '2', subjectId: 'sub-1', completedAt: null),
        makeTask(
            id: '3', subjectId: 'sub-2', completedAt: DateTime.utc(2026, 5, 1)),
      ];

      final stats = ProductivityCalculator.calculate(
        tasks: tasks,
        subjects: [testSubject1, testSubject2],
      );

      expect(stats.subjectProgressList.length, 2);
      final mathStat =
          stats.subjectProgressList.firstWhere((s) => s.subjectId == 'sub-1');
      expect(mathStat.totalTasks, 2);
      expect(mathStat.completedTasks, 1);
      expect(mathStat.completionRate, 0.5);

      final dbStat =
          stats.subjectProgressList.firstWhere((s) => s.subjectId == 'sub-2');
      expect(dbStat.totalTasks, 1);
      expect(dbStat.completedTasks, 1);
      expect(dbStat.completionRate, 1.0);
    });
  });
}
