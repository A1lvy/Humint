import 'package:flutter/material.dart';
import 'package:humint/features/subjects/domain/subject.dart';
import 'package:humint/features/tasks/domain/task.dart';

/// Progress summary for a specific academic subject.
@immutable
class SubjectProgress {
  const SubjectProgress({
    required this.subjectId,
    required this.subjectName,
    required this.subjectColor,
    required this.totalTasks,
    required this.completedTasks,
  });

  final String subjectId;
  final String subjectName;
  final Color subjectColor;
  final int totalTasks;
  final int completedTasks;

  double get completionRate =>
      totalTasks == 0 ? 0.0 : completedTasks / totalTasks;
}

/// Comprehensive analytics and productivity metrics for Humint.
@immutable
class ProductivityStats {
  const ProductivityStats({
    required this.totalTasks,
    required this.completedTasks,
    required this.completionRate,
    required this.deadlineTasks,
    required this.onTimeTasks,
    required this.onTimeRate,
    required this.currentStreak,
    required this.weeklyCompletions,
    required this.subjectProgressList,
    required this.insightMessage,
  });

  /// Total non-deleted tasks.
  final int totalTasks;

  /// Total completed tasks.
  final int completedTasks;

  /// Overall completion percentage (0.0 to 1.0).
  final double completionRate;

  /// Total tasks with a deadline (dueAt != null).
  final int deadlineTasks;

  /// Tasks with a deadline completed on or before dueAt.
  final int onTimeTasks;

  /// On-time percentage (0.0 to 1.0). 0.0 if no tasks have deadlines.
  final double onTimeRate;

  /// Consecutive active days with at least 1 on-time task completed.
  final int currentStreak;

  /// Completions in the current week (weekday 1..7 -> count, where 1 is Monday).
  final Map<int, int> weeklyCompletions;

  /// Progress per subject.
  final List<SubjectProgress> subjectProgressList;

  /// Meaningful insight or motivational guidance.
  final String insightMessage;

  static const empty = ProductivityStats(
    totalTasks: 0,
    completedTasks: 0,
    completionRate: 0.0,
    deadlineTasks: 0,
    onTimeTasks: 0,
    onTimeRate: 0.0,
    currentStreak: 0,
    weeklyCompletions: {1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0, 7: 0},
    subjectProgressList: [],
    insightMessage: 'Belum ada tugas tercatat. Tambahkan tugas pertamamu!',
  );
}

/// Pure business logic calculator for student academic productivity.
abstract final class ProductivityCalculator {
  /// Computes [ProductivityStats] from non-deleted [tasks] and [subjects].
  /// [referenceDate] defaults to local `DateTime.now()` for deterministic testing.
  static ProductivityStats calculate({
    required List<Task> tasks,
    required List<Subject> subjects,
    DateTime? referenceDate,
  }) {
    final now = referenceDate ?? DateTime.now();
    final nonDeleted = tasks.where((t) => !t.isDeleted).toList();

    if (nonDeleted.isEmpty) {
      return ProductivityStats.empty;
    }

    final totalTasks = nonDeleted.length;
    final completedList = nonDeleted.where((t) => t.isDone).toList();
    final completedTasks = completedList.length;
    final completionRate = totalTasks == 0 ? 0.0 : completedTasks / totalTasks;

    // Strict rule: Tasks without deadlines (dueAt == null) must be strictly
    // excluded from on-time percentage and streak calculations.
    final deadlineTasksList =
        nonDeleted.where((t) => t.dueAt != null).toList();
    final deadlineTasksCount = deadlineTasksList.length;

    final onTimeCompletedList = deadlineTasksList.where((t) {
      if (t.completedAt == null || t.dueAt == null) return false;
      return !t.completedAt!.isAfter(t.dueAt!);
    }).toList();
    final onTimeTasksCount = onTimeCompletedList.length;

    final onTimeRate = deadlineTasksCount == 0
        ? 0.0
        : onTimeTasksCount / deadlineTasksCount;

    // ── Streak Calculation ───────────────────────────────────────────────────
    // A day is active if at least one deadline task was completed on time.
    final onTimeDates = <DateTime>{};
    for (final task in onTimeCompletedList) {
      final local = task.completedAt!.toLocal();
      onTimeDates.add(DateTime(local.year, local.month, local.day));
    }

    final todayLocal = DateTime(now.year, now.month, now.day);
    final yesterdayLocal = todayLocal.subtract(const Duration(days: 1));

    int streak = 0;
    DateTime? checkDate;

    if (onTimeDates.contains(todayLocal)) {
      checkDate = todayLocal;
    } else if (onTimeDates.contains(yesterdayLocal)) {
      checkDate = yesterdayLocal;
    }

    if (checkDate != null) {
      while (onTimeDates.contains(checkDate)) {
        streak++;
        checkDate = checkDate!.subtract(const Duration(days: 1));
      }
    }

    // ── Weekly Completions ───────────────────────────────────────────────────
    // Current week Monday (1) through Sunday (7).
    final currentMonday =
        todayLocal.subtract(Duration(days: todayLocal.weekday - 1));
    final nextMonday = currentMonday.add(const Duration(days: 7));

    final weeklyMap = <int, int>{
      1: 0,
      2: 0,
      3: 0,
      4: 0,
      5: 0,
      6: 0,
      7: 0,
    };

    for (final task in completedList) {
      if (task.completedAt == null) continue;
      final localCompleted = task.completedAt!.toLocal();
      final dayOnly = DateTime(
        localCompleted.year,
        localCompleted.month,
        localCompleted.day,
      );

      if (!dayOnly.isBefore(currentMonday) && dayOnly.isBefore(nextMonday)) {
        final weekday = localCompleted.weekday; // 1 = Monday .. 7 = Sunday
        weeklyMap[weekday] = (weeklyMap[weekday] ?? 0) + 1;
      }
    }

    // ── Subject Breakdown ───────────────────────────────────────────────────
    final subjectProgress = <SubjectProgress>[];

    // Group tasks by subject
    final tasksBySubject = <String, List<Task>>{};
    for (final task in nonDeleted) {
      if (task.subjectId != null) {
        tasksBySubject.putIfAbsent(task.subjectId!, () => []).add(task);
      }
    }

    for (final subject in subjects) {
      final subjectTasks = tasksBySubject[subject.id] ?? const [];
      final completedSubTasks = subjectTasks.where((t) => t.isDone).length;

      // Only display subjects that either have tasks or are not archived
      if (subjectTasks.isNotEmpty || !subject.isArchived) {
        subjectProgress.add(
          SubjectProgress(
            subjectId: subject.id,
            subjectName: subject.name,
            subjectColor: subject.color,
            totalTasks: subjectTasks.length,
            completedTasks: completedSubTasks,
          ),
        );
      }
    }

    // Sort subjects: most tasks first, then by name
    subjectProgress.sort((a, b) {
      final comp = b.totalTasks.compareTo(a.totalTasks);
      if (comp != 0) return comp;
      return a.subjectName.compareTo(b.subjectName);
    });

    // ── Insight Commentary ───────────────────────────────────────────────────
    final insight = _generateInsight(
      totalTasks: totalTasks,
      completedTasks: completedTasks,
      completionRate: completionRate,
      deadlineTasks: deadlineTasksCount,
      onTimeRate: onTimeRate,
      streak: streak,
      weeklyCompletions: weeklyMap,
    );

    return ProductivityStats(
      totalTasks: totalTasks,
      completedTasks: completedTasks,
      completionRate: completionRate,
      deadlineTasks: deadlineTasksCount,
      onTimeTasks: onTimeTasksCount,
      onTimeRate: onTimeRate,
      currentStreak: streak,
      weeklyCompletions: weeklyMap,
      subjectProgressList: subjectProgress,
      insightMessage: insight,
    );
  }

  static String _generateInsight({
    required int totalTasks,
    required int completedTasks,
    required double completionRate,
    required int deadlineTasks,
    required double onTimeRate,
    required int streak,
    required Map<int, int> weeklyCompletions,
  }) {
    if (totalTasks == 0) {
      return 'Belum ada tugas tercatat. Tambahkan tugas pertamamu!';
    }
    if (streak >= 3 && completionRate >= 0.75) {
      return 'Luar biasa! Streak $streak hari berturut-turut. Pertahankan konsistensimu!';
    }
    if (streak >= 1) {
      return 'Streak $streak hari aktif! Selesaikan tugas hari ini sebelum deadline.';
    }
    if (deadlineTasks > 0 && onTimeRate >= 0.8) {
      return 'Manajemen waktu hebat! ${((onTimeRate * 100).round())}% tugas tuntas tepat waktu.';
    }
    if (deadlineTasks > 0 && onTimeRate < 0.5) {
      return 'Perhatikan tenggat waktu agar tugas tidak menumpuk di akhir.';
    }
    if (completedTasks > 0) {
      return '$completedTasks dari $totalTasks tugas selesai. Terus melangkah!';
    }
    return 'Mulai cicil satu tugas kecil hari ini untuk membangun momentum.';
  }
}
