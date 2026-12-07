import 'package:drift/drift.dart';

/// Drift table definition for scheduled Focus Mode windows.
class FocusSchedulesTable extends Table {
  @override
  String get tableName => 'focus_schedules';

  /// UUID string primary key
  TextColumn get id => text()();

  /// User-facing schedule name (e.g. "Belajar Malam", "Ujian SMK")
  TextColumn get name => text().withLength(min: 1, max: 100)();

  /// Bitmask of active ISO weekdays (bit 0 = Mon .. bit 6 = Sun, default Mon-Fri = 31)
  IntColumn get daysMask => integer().withDefault(const Constant(31))();

  /// Start time in minutes since local midnight (0..1439)
  IntColumn get startMinutes => integer()();

  /// End time in minutes since local midnight (0..1439)
  IntColumn get endMinutes => integer()();

  /// Whether automatic activation is enabled
  BoolColumn get isEnabled => boolean().withDefault(const Constant(true))();

  /// Optional per-schedule JSON list of additional blocked package IDs
  TextColumn get blockedPackagesJson =>
      text().withDefault(const Constant('[]'))();

  /// Optional per-schedule JSON list of exception/allowed package IDs
  TextColumn get allowedPackagesJson =>
      text().withDefault(const Constant('[]'))();

  /// Minutes before start to fire a reminder notification (0 disables pre-start alert)
  IntColumn get notifyBeforeMinutes =>
      integer().withDefault(const Constant(5))();

  /// ARGB accent color value from Humint subject palette
  IntColumn get colorValue => integer().withDefault(const Constant(0xFF8DB8A0))();

  /// Timestamps & soft-delete
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  /// Sync state: 0 = clean, 1 = pending sync, 2 = error
  IntColumn get syncState => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Drift table definition for global blocked / allowed-exception app rules.
class FocusAppRulesTable extends Table {
  @override
  String get tableName => 'focus_app_rules';

  /// Package identifier (Android packageName or iOS bundle/preset identifier)
  TextColumn get packageId => text()();

  /// Display name of the app
  TextColumn get appName => text().withLength(min: 1, max: 120)();

  /// 0 = blocked, 1 = allowedException
  IntColumn get ruleType => integer()();

  /// Whether this entry came from a curated preset
  BoolColumn get isSystemPreset =>
      boolean().withDefault(const Constant(false))();

  /// Last update timestamp (stored in UTC)
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {packageId};
}

/// Drift table definition for focus session history and active session state.
class FocusSessionsTable extends Table {
  @override
  String get tableName => 'focus_sessions';

  /// UUID string primary key
  TextColumn get id => text()();

  /// Optional foreign key to the triggering schedule
  TextColumn get scheduleId => text()
      .nullable()
      .references(FocusSchedulesTable, #id, onDelete: KeyAction.setNull)();

  /// Session label shown in UI and notifications
  TextColumn get label => text().withLength(min: 1, max: 120)();

  /// Start timestamp (stored in UTC)
  DateTimeColumn get startedAt => dateTime()();

  /// Planned end timestamp (stored in UTC)
  DateTimeColumn get plannedEndAt => dateTime()();

  /// Actual end timestamp when completed or cancelled (stored in UTC)
  DateTimeColumn get endedAt => dateTime().nullable()();

  /// Whether this session was activated automatically by a schedule
  BoolColumn get wasAutomatic =>
      boolean().withDefault(const Constant(false))();

  /// Number of blocked app launch attempts intercepted during this session
  IntColumn get blockedAttemptsCount =>
      integer().withDefault(const Constant(0))();

  /// 0 = active, 1 = completed, 2 = cancelled
  IntColumn get status => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}
