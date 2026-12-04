import 'package:humint/core/database/app_database.dart';
import 'package:humint/core/widgets/home_widget_service.dart';
import 'package:humint/features/subjects/domain/subject.dart';
import 'package:humint/features/tasks/domain/task.dart';

/// Reads active tasks and non-archived subjects from [AppDatabase] and pushes
/// an updated snapshot to Android and iOS home screen widgets.
abstract final class HomeWidgetDatabaseSync {
  static Future<void> sync(AppDatabase db) async {
    if (!HomeWidgetService.isSyncEnabled) return;

    try {
      final taskRows = await (db.select(db.tasksTable)
            ..where((t) => t.deletedAt.isNull())
            ..where((t) => t.completedAt.isNull())
            ..where((t) => t.dueAt.isNotNull()))
          .get();

      final subjectRows = await (db.select(db.subjectsTable)
            ..where((s) => s.archivedAt.isNull()))
          .get();

      final tasks = taskRows
          .map(
            (row) => Task(
              id: row.id,
              title: row.title,
              note: row.note,
              subjectId: row.subjectId,
              dueAt: row.dueAt,
              priority: Priority.values[row.priority.clamp(0, 2)],
              completedAt: row.completedAt,
              reminderOffsetMinutes: row.reminderOffsetMinutes,
              notificationId: row.notificationId,
              createdAt: row.createdAt,
              updatedAt: row.updatedAt,
              deletedAt: row.deletedAt,
              syncState: row.syncState,
            ),
          )
          .toList();

      final subjects = subjectRows
          .map(
            (row) => Subject(
              id: row.id,
              name: row.name,
              colorValue: row.colorValue,
              sortOrder: row.sortOrder,
              createdAt: row.createdAt,
              updatedAt: row.updatedAt,
              archivedAt: row.archivedAt,
            ),
          )
          .toList();

      await HomeWidgetService.syncFromTasks(tasks, subjects: subjects);
    } catch (_) {
      // Preserve offline-first resilience when widget channels are unavailable.
    }
  }
}
