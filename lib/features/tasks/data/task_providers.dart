import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:humint/core/database/database_provider.dart';
import 'package:humint/core/notifications/notification_service.dart';
import 'package:humint/features/tasks/data/local_task_repository.dart';
import 'package:humint/features/tasks/domain/subtask.dart';
import 'package:humint/features/tasks/domain/task.dart';
import 'package:humint/features/tasks/domain/task_repository.dart';

/// Provider for [TaskRepository] contract.
final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  final db = ref.watch(databaseProvider);
  final scheduler = ref.watch(notificationServiceProvider);
  return LocalTaskRepository(db, scheduler: scheduler);
});

/// Currently selected subject ID filter (null = "Semua" / all subjects).
final selectedSubjectIdProvider = StateProvider<String?>((ref) => null);

/// Stream provider for active tasks filtered by [selectedSubjectIdProvider].
final filteredTasksProvider = StreamProvider<List<Task>>((ref) {
  final repository = ref.watch(taskRepositoryProvider);
  final subjectId = ref.watch(selectedSubjectIdProvider);
  return repository.watchAll(
    subjectId: subjectId,
    includeCompleted: false,
  );
});

/// Stream provider for all tasks (active + completed) filtered by subject.
final allFilteredTasksProvider = StreamProvider<List<Task>>((ref) {
  final repository = ref.watch(taskRepositoryProvider);
  final subjectId = ref.watch(selectedSubjectIdProvider);
  return repository.watchAll(
    subjectId: subjectId,
    includeCompleted: true,
  );
});

/// Stream provider for tasks due today or overdue.
final todayTasksProvider = StreamProvider<List<Task>>((ref) {
  final repository = ref.watch(taskRepositoryProvider);
  return repository.watchTodayAndOverdue();
});

/// State provider for live search query.
final searchQueryProvider = StateProvider<String>((ref) => '');

/// Stream provider for search results based on [searchQueryProvider].
final searchResultsProvider = StreamProvider<List<Task>>((ref) {
  final query = ref.watch(searchQueryProvider);
  final repository = ref.watch(taskRepositoryProvider);
  return repository.search(query);
});

/// Stream provider for subtasks of a given task.
final subtasksProvider =
    StreamProvider.family<List<Subtask>, String>((ref, taskId) {
  final repository = ref.watch(taskRepositoryProvider);
  return repository.watchSubtasks(taskId);
});

/// Stream provider for fetching and observing a task by ID in real-time.
final taskByIdProvider = StreamProvider.family<Task?, String>((ref, id) {
  final repository = ref.watch(taskRepositoryProvider);
  return repository.watchTask(id);
});

/// Future provider for counting active tasks per subject ID.
final subjectTaskCountsProvider = FutureProvider<Map<String, int>>((ref) {
  final repository = ref.watch(taskRepositoryProvider);
  return repository.countActiveBySubject();
});
