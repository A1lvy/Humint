import 'package:humint/features/tasks/domain/subtask.dart';
import 'package:humint/features/tasks/domain/task.dart';

/// Abstract contract for task and subtask data operations.
/// Presentation layer communicates strictly through this contract.
abstract class TaskRepository {
  // ── Task Queries ─────────────────────────────────────────────────────────

  /// Stream of active tasks optionally filtered by [subjectId].
  /// Default excludes completed tasks.
  Stream<List<Task>> watchAll({
    String? subjectId,
    bool includeCompleted = false,
  });

  /// Stream of active tasks that are overdue or due today.
  Stream<List<Task>> watchTodayAndOverdue();

  /// Retrieve a task by its ID.
  Future<Task?> getById(String id);

  /// Stream of a single task by its ID.
  Stream<Task?> watchTask(String id);

  /// Search tasks by matching query in title or note.
  Stream<List<Task>> search(String query);

  // ── Task Mutations ───────────────────────────────────────────────────────

  /// Create a new task. Generates unique UUID and unique notificationId.
  Future<Task> create({
    required String title,
    String? note,
    String? subjectId,
    DateTime? dueAt,
    Priority priority = Priority.normal,
    int? reminderOffsetMinutes,
  });

  /// Update an existing task.
  Future<Task> update(Task task);

  /// Mark task completed with current UTC timestamp.
  Future<Task> markDone(String id);

  /// Mark task as uncompleted (undo).
  Future<Task> markUndone(String id);

  /// Soft-delete task by setting [deletedAt].
  Future<void> softDelete(String id);

  /// Restore soft-deleted task.
  Future<void> restore(String id);

  /// Retrieve all tasks with future reminders (used by boot receiver).
  Future<List<Task>> getPendingReminders();

  // ── Subtasks ─────────────────────────────────────────────────────────────

  /// Stream of subtasks belonging to a task, ordered by [sortOrder].
  Stream<List<Subtask>> watchSubtasks(String taskId);

  /// Add a new subtask to a task.
  Future<Subtask> addSubtask({
    required String taskId,
    required String title,
  });

  /// Toggle subtask isDone state.
  Future<Subtask> toggleSubtask(String subtaskId);

  /// Update subtask title.
  Future<Subtask> updateSubtask(Subtask subtask);

  /// Delete a subtask.
  Future<void> deleteSubtask(String subtaskId);

  /// Reorder subtasks.
  Future<void> reorderSubtasks(String taskId, List<String> orderedIds);

  // ── Statistics & Export ──────────────────────────────────────────────────

  /// Count active tasks per subjectId.
  Future<Map<String, int>> countActiveBySubject();

  /// Retrieve tasks completed within a time window.
  Future<List<Task>> getCompletedInRange(DateTime from, DateTime to);

  /// JSON export of all non-deleted tasks and subjects.
  Future<List<Map<String, dynamic>>> exportToJson();
}
