import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:humint/features/focus/data/focus_table.dart';
import 'package:humint/features/subjects/data/subjects_table.dart';
import 'package:humint/features/tasks/data/tasks_table.dart';

part 'app_database.g.dart';

/// Central Drift SQLite database for Humint.
///
/// Features:
/// - Versioned migrations from v1
/// - Strict PRAGMA foreign_keys = ON
/// - Soft-delete via [deletedAt]
/// - Sync-ready columns ([updatedAt], [deletedAt], [syncState])
@DriftDatabase(
  tables: [
    SubjectsTable,
    TasksTable,
    SubtasksTable,
    FocusSchedulesTable,
    FocusAppRulesTable,
    FocusSessionsTable,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'humint'));

  /// In-memory testing constructor
  AppDatabase.forTesting(super.connection);
  AppDatabase.forTestingExecutor(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(focusSchedulesTable);
            await m.createTable(focusAppRulesTable);
            await m.createTable(focusSessionsTable);
          }
        },
        beforeOpen: (details) async {
          // Enforce foreign key constraints
          await customStatement('PRAGMA foreign_keys = ON;');
        },
      );
}
