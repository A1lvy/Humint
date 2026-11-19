import 'package:drift/drift.dart';

/// Drift table definition for school subjects (mata pelajaran).
class SubjectsTable extends Table {
  @override
  String get tableName => 'subjects';

  /// UUID string primary key
  TextColumn get id => text()();

  /// Subject name (e.g. Matematika, Pemrograman)
  TextColumn get name => text().withLength(min: 1, max: 100)();

  /// Color stored as integer value
  IntColumn get colorValue => integer()();

  /// User-defined display order
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  /// UTC timestamps
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get archivedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
