import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:humint/features/stats/domain/productivity_stats.dart';
import 'package:humint/features/subjects/data/subject_providers.dart';
import 'package:humint/features/tasks/data/task_providers.dart';
import 'package:humint/features/tasks/domain/task.dart';

/// Stream of all non-deleted tasks (both active and completed) across all subjects.
final allTasksProvider = StreamProvider<List<Task>>((ref) {
  final repository = ref.watch(taskRepositoryProvider);
  return repository.watchAll(includeCompleted: true);
});

/// Reactive provider computing [ProductivityStats] whenever tasks or subjects update.
final productivityStatsProvider =
    Provider<AsyncValue<ProductivityStats>>((ref) {
  final tasksAsync = ref.watch(allTasksProvider);
  final subjectsAsync = ref.watch(allSubjectsProvider);

  if (tasksAsync.isLoading || subjectsAsync.isLoading) {
    return const AsyncValue.loading();
  }

  if (tasksAsync.hasError) {
    return AsyncValue.error(
      tasksAsync.error!,
      tasksAsync.stackTrace ?? StackTrace.current,
    );
  }
  if (subjectsAsync.hasError) {
    return AsyncValue.error(
      subjectsAsync.error!,
      subjectsAsync.stackTrace ?? StackTrace.current,
    );
  }

  final tasks = tasksAsync.value ?? const [];
  final subjects = subjectsAsync.value ?? const [];

  final stats = ProductivityCalculator.calculate(
    tasks: tasks,
    subjects: subjects,
  );

  return AsyncValue.data(stats);
});
