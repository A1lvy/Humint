import 'package:drift/drift.dart';
import 'package:humint/core/database/app_database.dart';
import 'package:humint/core/notifications/notification_service.dart';
import 'package:humint/core/widgets/home_widget_service.dart';
import 'package:humint/features/tasks/domain/subtask.dart';
import 'package:humint/features/tasks/domain/task.dart';
import 'package:humint/features/tasks/domain/task_repository.dart';
import 'package:uuid/uuid.dart';

/// Drift-backed implementation of [TaskRepository].
class LocalTaskRepository implements TaskRepository {
  LocalTaskRepository(this._db, {NotificationScheduler? scheduler})
      : _scheduler = scheduler;

  final AppDatabase _db;
  final NotificationScheduler? _scheduler;
  static const _uuid = Uuid();

  Future<String?> _getSubjectName(String? subjectId) async {
    if (subjectId == null) return null;
    final row = await (_db.select(_db.subjectsTable)
          ..where((s) => s.id.equals(subjectId)))
        .getSingleOrNull();
    return row?.name;
  }

  Future<void> _syncNotification(Task task) async {
    final scheduler = _scheduler;
    if (scheduler == null) return;
    if (task.isDone ||
        task.isDeleted ||
        task.dueAt == null ||
        task.reminderOffsetMinutes == null) {
      await scheduler.cancelForTask(task.notificationId);
      return;
    }
    final subjectName = await _getSubjectName(task.subjectId);
    await scheduler.scheduleForTask(task, subjectName: subjectName);
  }

  Future<void> _syncWidgets() async {
    try {
      final rows = await (_db.select(_db.tasksTable)
            ..where((t) => t.deletedAt.isNull()))
          .get();
      final tasks = rows.map(_taskFromRow).toList();
      await HomeWidgetService.syncFromTasks(tasks);
    } catch (_) {}
  }

  // ── Mappers ──────────────────────────────────────────────────────────────

  Task _taskFromRow(TasksTableData row) {
    return Task(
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
    );
  }

  Subtask _subtaskFromRow(SubtasksTableData row) {
    return Subtask(
      id: row.id,
      taskId: row.taskId,
      title: row.title,
      isDone: row.isDone,
      sortOrder: row.sortOrder,
    );
  }

  int _generateNotificationId(String id) {
    return NotificationService.notificationIdForTaskId(id);
  }

  // ── Queries ──────────────────────────────────────────────────────────────

  @override
  Stream<List<Task>> watchAll({
    String? subjectId,
    bool includeCompleted = false,
  }) {
    final query = _db.select(_db.tasksTable)
      ..where((t) => t.deletedAt.isNull());

    if (subjectId != null) {
      query.where((t) => t.subjectId.equals(subjectId));
    }

    if (!includeCompleted) {
      query.where((t) => t.completedAt.isNull());
    }

    query.orderBy([
      (t) => OrderingTerm.desc(t.priority),
      (t) => OrderingTerm.asc(t.dueAt),
      (t) => OrderingTerm.desc(t.createdAt),
    ]);

    return query.watch().map((rows) => rows.map(_taskFromRow).toList());
  }

  @override
  Stream<List<Task>> watchTodayAndOverdue() {
    final now = DateTime.now().toUtc();
    final endOfToday = DateTime.utc(now.year, now.month, now.day, 23, 59, 59);

    return (_db.select(_db.tasksTable)
          ..where((t) => t.deletedAt.isNull())
          ..where((t) => t.completedAt.isNull())
          ..where((t) =>
              t.dueAt.isNull() | t.dueAt.isSmallerOrEqualValue(endOfToday))
          ..orderBy([
            (t) => OrderingTerm.desc(t.priority),
            (t) => OrderingTerm.asc(t.dueAt),
          ]))
        .watch()
        .map((rows) => rows.map(_taskFromRow).toList());
  }

  @override
  Future<Task?> getById(String id) async {
    final row = await (_db.select(_db.tasksTable)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    return row != null ? _taskFromRow(row) : null;
  }

  @override
  Stream<Task?> watchTask(String id) {
    final query = _db.select(_db.tasksTable)..where((t) => t.id.equals(id));
    final joined = query.join([
      leftOuterJoin(
        _db.subtasksTable,
        _db.subtasksTable.taskId.equalsExp(_db.tasksTable.id),
      ),
    ]);

    return joined.watch().map((rows) {
      if (rows.isEmpty) return null;
      final taskRow = rows.first.readTable(_db.tasksTable);
      return _taskFromRow(taskRow);
    });
  }

  @override
  Stream<List<Task>> search(String query) {
    final pattern = '%${query.toLowerCase()}%';
    return (_db.select(_db.tasksTable)
          ..where((t) => t.deletedAt.isNull())
          ..where((t) =>
              t.title.lower().like(pattern) |
              (t.note.isNotNull() & t.note.lower().like(pattern)))
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .watch()
        .map((rows) => rows.map(_taskFromRow).toList());
  }

  // ── Mutations ────────────────────────────────────────────────────────────

  @override
  Future<Task> create({
    required String title,
    String? note,
    String? subjectId,
    DateTime? dueAt,
    Priority priority = Priority.normal,
    int? reminderOffsetMinutes,
  }) async {
    final now = DateTime.now().toUtc();
    final id = _uuid.v4();
    final notificationId = _generateNotificationId(id);

    final companion = TasksTableCompanion.insert(
      id: id,
      title: title,
      note: Value(note),
      subjectId: Value(subjectId),
      dueAt: Value(dueAt?.toUtc()),
      priority: Value(priority.index),
      completedAt: const Value(null),
      reminderOffsetMinutes: Value(reminderOffsetMinutes),
      notificationId: notificationId,
      createdAt: now,
      updatedAt: now,
      deletedAt: const Value(null),
      syncState: const Value(0),
    );

    await _db.into(_db.tasksTable).insert(companion);
    final created = (await getById(id))!;
    await _syncNotification(created);
    await _syncWidgets();
    return created;
  }

  @override
  Future<Task> update(Task task) async {
    final now = DateTime.now().toUtc();
    final updated = task.copyWith(updatedAt: now);

    await (_db.update(_db.tasksTable)..where((t) => t.id.equals(task.id)))
        .write(
      TasksTableCompanion(
        title: Value(updated.title),
        note: Value(updated.note),
        subjectId: Value(updated.subjectId),
        dueAt: Value(updated.dueAt?.toUtc()),
        priority: Value(updated.priority.index),
        completedAt: Value(updated.completedAt?.toUtc()),
        reminderOffsetMinutes: Value(updated.reminderOffsetMinutes),
        updatedAt: Value(now),
        deletedAt: Value(updated.deletedAt?.toUtc()),
        syncState: Value(updated.syncState),
      ),
    );

    await _syncNotification(updated);
    await _syncWidgets();
    return updated;
  }

  @override
  Future<Task> markDone(String id) async {
    final now = DateTime.now().toUtc();
    await (_db.update(_db.tasksTable)..where((t) => t.id.equals(id))).write(
      TasksTableCompanion(
        completedAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    final task = (await getById(id))!;
    await _scheduler?.cancelForTask(task.notificationId);
    await _syncWidgets();
    return task;
  }

  @override
  Future<Task> markUndone(String id) async {
    final now = DateTime.now().toUtc();
    await (_db.update(_db.tasksTable)..where((t) => t.id.equals(id))).write(
      TasksTableCompanion(
        completedAt: const Value(null),
        updatedAt: Value(now),
      ),
    );
    final task = (await getById(id))!;
    await _syncNotification(task);
    await _syncWidgets();
    return task;
  }

  @override
  Future<void> softDelete(String id) async {
    final now = DateTime.now().toUtc();
    final existing = await getById(id);
    await (_db.update(_db.tasksTable)..where((t) => t.id.equals(id))).write(
      TasksTableCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    if (existing != null) {
      await _scheduler?.cancelForTask(existing.notificationId);
    }
    await _syncWidgets();
  }

  @override
  Future<void> restore(String id) async {
    final now = DateTime.now().toUtc();
    await (_db.update(_db.tasksTable)..where((t) => t.id.equals(id))).write(
      TasksTableCompanion(
        deletedAt: const Value(null),
        updatedAt: Value(now),
      ),
    );
    final restored = await getById(id);
    if (restored != null) {
      await _syncNotification(restored);
    }
    await _syncWidgets();
  }

  @override
  Future<List<Task>> getPendingReminders() async {
    final now = DateTime.now().toUtc();
    final rows = await (_db.select(_db.tasksTable)
          ..where((t) => t.deletedAt.isNull())
          ..where((t) => t.completedAt.isNull())
          ..where((t) => t.reminderOffsetMinutes.isNotNull())
          ..where((t) => t.dueAt.isBiggerThanValue(now)))
        .get();
    return rows.map(_taskFromRow).toList();
  }

  // ── Subtasks ─────────────────────────────────────────────────────────────

  @override
  Stream<List<Subtask>> watchSubtasks(String taskId) {
    return (_db.select(_db.subtasksTable)
          ..where((s) => s.taskId.equals(taskId))
          ..orderBy([(s) => OrderingTerm.asc(s.sortOrder)]))
        .watch()
        .map((rows) => rows.map(_subtaskFromRow).toList());
  }

  @override
  Future<Subtask> addSubtask({
    required String taskId,
    required String title,
  }) async {
    final id = _uuid.v4();
    final existing = await (_db.select(_db.subtasksTable)
          ..where((s) => s.taskId.equals(taskId)))
        .get();

    final order = existing.isEmpty
        ? 0
        : existing.map((r) => r.sortOrder).reduce((a, b) => a > b ? a : b) + 1;

    await _db.into(_db.subtasksTable).insert(
          SubtasksTableCompanion.insert(
            id: id,
            taskId: taskId,
            title: title,
            isDone: const Value(false),
            sortOrder: Value(order),
          ),
        );

    final row = await (_db.select(_db.subtasksTable)
          ..where((s) => s.id.equals(id)))
        .getSingle();
    return _subtaskFromRow(row);
  }

  @override
  Future<Subtask> toggleSubtask(String subtaskId) async {
    final row = await (_db.select(_db.subtasksTable)
          ..where((s) => s.id.equals(subtaskId)))
        .getSingle();

    final newState = !row.isDone;
    await (_db.update(_db.subtasksTable)..where((s) => s.id.equals(subtaskId)))
        .write(SubtasksTableCompanion(isDone: Value(newState)));

    return _subtaskFromRow(
      await (_db.select(_db.subtasksTable)
            ..where((s) => s.id.equals(subtaskId)))
          .getSingle(),
    );
  }

  @override
  Future<Subtask> updateSubtask(Subtask subtask) async {
    await (_db.update(_db.subtasksTable)..where((s) => s.id.equals(subtask.id)))
        .write(
      SubtasksTableCompanion(
        title: Value(subtask.title),
        isDone: Value(subtask.isDone),
        sortOrder: Value(subtask.sortOrder),
      ),
    );
    return subtask;
  }

  @override
  Future<void> deleteSubtask(String subtaskId) async {
    await (_db.delete(_db.subtasksTable)..where((s) => s.id.equals(subtaskId)))
        .go();
  }

  @override
  Future<void> reorderSubtasks(String taskId, List<String> orderedIds) async {
    await _db.transaction(() async {
      for (var i = 0; i < orderedIds.length; i++) {
        await (_db.update(_db.subtasksTable)
              ..where((s) => s.id.equals(orderedIds[i])))
            .write(SubtasksTableCompanion(sortOrder: Value(i)));
      }
    });
  }

  // ── Statistics & Export ──────────────────────────────────────────────────

  @override
  Future<Map<String, int>> countActiveBySubject() async {
    final rows = await (_db.select(_db.tasksTable)
          ..where((t) => t.deletedAt.isNull())
          ..where((t) => t.completedAt.isNull())
          ..where((t) => t.subjectId.isNotNull()))
        .get();

    final map = <String, int>{};
    for (final r in rows) {
      if (r.subjectId != null) {
        map[r.subjectId!] = (map[r.subjectId!] ?? 0) + 1;
      }
    }
    return map;
  }

  @override
  Future<List<Task>> getCompletedInRange(DateTime from, DateTime to) async {
    final rows = await (_db.select(_db.tasksTable)
          ..where((t) => t.deletedAt.isNull())
          ..where((t) => t.completedAt.isNotNull())
          ..where((t) => t.completedAt.isBiggerOrEqualValue(from.toUtc()))
          ..where((t) => t.completedAt.isSmallerOrEqualValue(to.toUtc())))
        .get();
    return rows.map(_taskFromRow).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> exportToJson() async {
    final rows = await (_db.select(_db.tasksTable)
          ..where((t) => t.deletedAt.isNull()))
        .get();

    return rows
        .map((r) => {
              'id': r.id,
              'title': r.title,
              'note': r.note,
              'subjectId': r.subjectId,
              'dueAt': r.dueAt?.toIso8601String(),
              'priority': r.priority,
              'completedAt': r.completedAt?.toIso8601String(),
              'createdAt': r.createdAt.toIso8601String(),
              'updatedAt': r.updatedAt.toIso8601String(),
            })
        .toList();
  }
}
