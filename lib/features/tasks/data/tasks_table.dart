import 'package:drift/drift.dart';
import 'package:humint/features/subjects/data/subjects_table.dart';

/// Drift table definition for tasks.
class TasksTable extends Table {
  @override
  String get tableName => 'tasks';

  /// UUID string primary key
  TextColumn get id => text()();

  /// Task title
  TextColumn get title => text().withLength(min: 1, max: 300)();

  /// Optional description/notes
  TextColumn get note => text().nullable()();

  /// Optional foreign key to subjects
  TextColumn get subjectId =>
      text().nullable().references(SubjectsTable, #id)();

  /// Due date and time (stored in UTC)
  DateTimeColumn get dueAt => dateTime().nullable()();

  /// Priority: 0 = normal, 1 = important, 2 = urgent
  IntColumn get priority => integer().withDefault(const Constant(0))();

  /// Completion timestamp (stored in UTC)
  DateTimeColumn get completedAt => dateTime().nullable()();

  /// Reminder offset in minutes before [dueAt]
  IntColumn get reminderOffsetMinutes => integer().nullable()();

  /// Unique notification ID for Android alarms
  IntColumn get notificationId => integer()();

  /// Timestamps & soft-delete
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  /// Sync state: 0 = clean, 1 = pending sync, 2 = error
  IntColumn get syncState => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Drift table definition for subtasks (checklist items).
class SubtasksTable extends Table {
  @override
  String get tableName => 'subtasks';

  /// UUID string primary key
  TextColumn get id => text()();

  /// Foreign key to parent task (cascade delete)
  TextColumn get taskId =>
      text().references(TasksTable, #id, onDelete: KeyAction.cascade)();

  /// Subtask title
  TextColumn get title => text().withLength(min: 1, max: 200)();

  /// Completion state
  BoolColumn get isDone => boolean().withDefault(const Constant(false))();

  /// Display sort order
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}
