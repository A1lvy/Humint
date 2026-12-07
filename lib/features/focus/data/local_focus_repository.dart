import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:humint/core/database/app_database.dart';
import 'package:humint/features/focus/domain/focus_app_rule.dart';
import 'package:humint/features/focus/domain/focus_repository.dart';
import 'package:humint/features/focus/domain/focus_schedule.dart';
import 'package:humint/features/focus/domain/focus_session.dart';
import 'package:uuid/uuid.dart';

/// Drift-backed implementation of [FocusRepository].
class LocalFocusRepository implements FocusRepository {
  LocalFocusRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  List<String> _decodeStringList(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is List) {
        return decoded.whereType<String>().toList();
      }
      return const [];
    } catch (_) {
      return const [];
    }
  }

  String _encodeStringList(List<String> items) => jsonEncode(items);

  FocusSchedule _scheduleFromRow(FocusSchedulesTableData row) {
    return FocusSchedule(
      id: row.id,
      name: row.name,
      daysOfWeek: FocusSchedule.decodeDaysMask(row.daysMask),
      startMinutes: row.startMinutes,
      endMinutes: row.endMinutes,
      isEnabled: row.isEnabled,
      blockedPackages: _decodeStringList(row.blockedPackagesJson),
      allowedPackages: _decodeStringList(row.allowedPackagesJson),
      notifyBeforeMinutes: row.notifyBeforeMinutes,
      colorValue: row.colorValue,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      deletedAt: row.deletedAt,
      syncState: row.syncState,
    );
  }

  FocusAppRule _ruleFromRow(FocusAppRulesTableData row) {
    return FocusAppRule(
      packageId: row.packageId,
      appName: row.appName,
      ruleType: FocusAppRuleType
          .values[row.ruleType.clamp(0, FocusAppRuleType.values.length - 1)],
      isSystemPreset: row.isSystemPreset,
      updatedAt: row.updatedAt,
    );
  }

  FocusSession _sessionFromRow(FocusSessionsTableData row) {
    return FocusSession(
      id: row.id,
      scheduleId: row.scheduleId,
      label: row.label,
      startedAt: row.startedAt,
      plannedEndAt: row.plannedEndAt,
      endedAt: row.endedAt,
      wasAutomatic: row.wasAutomatic,
      blockedAttemptsCount: row.blockedAttemptsCount,
      status: FocusSessionStatus
          .values[row.status.clamp(0, FocusSessionStatus.values.length - 1)],
    );
  }

  // ── Schedules ──────────────────────────────────────────────────────────────

  @override
  Stream<List<FocusSchedule>> watchSchedules() {
    return (_db.select(_db.focusSchedulesTable)
          ..where((s) => s.deletedAt.isNull())
          ..orderBy([
            (s) => OrderingTerm.desc(s.isEnabled),
            (s) => OrderingTerm.asc(s.startMinutes),
            (s) => OrderingTerm.asc(s.createdAt),
          ]))
        .watch()
        .map((rows) => rows.map(_scheduleFromRow).toList());
  }

  @override
  Future<List<FocusSchedule>> getSchedules() async {
    final rows = await (_db.select(_db.focusSchedulesTable)
          ..where((s) => s.deletedAt.isNull())
          ..orderBy([
            (s) => OrderingTerm.desc(s.isEnabled),
            (s) => OrderingTerm.asc(s.startMinutes),
          ]))
        .get();
    return rows.map(_scheduleFromRow).toList();
  }

  @override
  Future<FocusSchedule?> getScheduleById(String id) async {
    final row = await (_db.select(_db.focusSchedulesTable)
          ..where((s) => s.id.equals(id)))
        .getSingleOrNull();
    return row != null ? _scheduleFromRow(row) : null;
  }

  @override
  Future<FocusSchedule> createSchedule({
    required String name,
    required Set<int> daysOfWeek,
    required int startMinutes,
    required int endMinutes,
    bool isEnabled = true,
    List<String> blockedPackages = const [],
    List<String> allowedPackages = const [],
    int notifyBeforeMinutes = 5,
    int colorValue = 0xFF8DB8A0,
  }) async {
    final now = DateTime.now().toUtc();
    final id = _uuid.v4();
    await _db.into(_db.focusSchedulesTable).insert(
          FocusSchedulesTableCompanion.insert(
            id: id,
            name: name.trim(),
            daysMask: Value(FocusSchedule.encodeDaysMask(daysOfWeek)),
            startMinutes: startMinutes,
            endMinutes: endMinutes,
            isEnabled: Value(isEnabled),
            blockedPackagesJson: Value(_encodeStringList(blockedPackages)),
            allowedPackagesJson: Value(_encodeStringList(allowedPackages)),
            notifyBeforeMinutes: Value(notifyBeforeMinutes),
            colorValue: Value(colorValue),
            createdAt: now,
            updatedAt: now,
          ),
        );
    return (await getScheduleById(id))!;
  }

  @override
  Future<FocusSchedule> updateSchedule(FocusSchedule schedule) async {
    final now = DateTime.now().toUtc();
    final updated = schedule.copyWith(updatedAt: now);
    await (_db.update(_db.focusSchedulesTable)
          ..where((s) => s.id.equals(schedule.id)))
        .write(
      FocusSchedulesTableCompanion(
        name: Value(updated.name.trim()),
        daysMask: Value(updated.daysMask),
        startMinutes: Value(updated.startMinutes),
        endMinutes: Value(updated.endMinutes),
        isEnabled: Value(updated.isEnabled),
        blockedPackagesJson:
            Value(_encodeStringList(updated.blockedPackages)),
        allowedPackagesJson:
            Value(_encodeStringList(updated.allowedPackages)),
        notifyBeforeMinutes: Value(updated.notifyBeforeMinutes),
        colorValue: Value(updated.colorValue),
        updatedAt: Value(now),
        deletedAt: Value(updated.deletedAt?.toUtc()),
        syncState: Value(updated.syncState),
      ),
    );
    return updated;
  }

  @override
  Future<void> setScheduleEnabled(String id, bool isEnabled) async {
    final now = DateTime.now().toUtc();
    await (_db.update(_db.focusSchedulesTable)..where((s) => s.id.equals(id)))
        .write(
      FocusSchedulesTableCompanion(
        isEnabled: Value(isEnabled),
        updatedAt: Value(now),
      ),
    );
  }

  @override
  Future<void> softDeleteSchedule(String id) async {
    final now = DateTime.now().toUtc();
    await (_db.update(_db.focusSchedulesTable)..where((s) => s.id.equals(id)))
        .write(
      FocusSchedulesTableCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  @override
  Future<void> restoreSchedule(String id) async {
    final now = DateTime.now().toUtc();
    await (_db.update(_db.focusSchedulesTable)..where((s) => s.id.equals(id)))
        .write(
      FocusSchedulesTableCompanion(
        deletedAt: const Value(null),
        updatedAt: Value(now),
      ),
    );
  }

  // ── App Rules ──────────────────────────────────────────────────────────────

  @override
  Stream<List<FocusAppRule>> watchAppRules() {
    return (_db.select(_db.focusAppRulesTable)
          ..orderBy([(r) => OrderingTerm.asc(r.appName)]))
        .watch()
        .map((rows) => rows.map(_ruleFromRow).toList());
  }

  @override
  Future<List<FocusAppRule>> getAppRules() async {
    final rows = await (_db.select(_db.focusAppRulesTable)
          ..orderBy([(r) => OrderingTerm.asc(r.appName)]))
        .get();
    return rows.map(_ruleFromRow).toList();
  }

  @override
  Future<FocusAppRule> upsertAppRule({
    required String packageId,
    required String appName,
    required FocusAppRuleType ruleType,
    bool isSystemPreset = false,
  }) async {
    final now = DateTime.now().toUtc();
    final trimmedPkg = packageId.trim();
    final trimmedName = appName.trim();
    await _db.into(_db.focusAppRulesTable).insertOnConflictUpdate(
          FocusAppRulesTableCompanion.insert(
            packageId: trimmedPkg,
            appName: trimmedName,
            ruleType: ruleType.index,
            isSystemPreset: Value(isSystemPreset),
            updatedAt: now,
          ),
        );
    final row = await (_db.select(_db.focusAppRulesTable)
          ..where((r) => r.packageId.equals(trimmedPkg)))
        .getSingle();
    return _ruleFromRow(row);
  }

  @override
  Future<void> deleteAppRule(String packageId) async {
    await (_db.delete(_db.focusAppRulesTable)
          ..where((r) => r.packageId.equals(packageId)))
        .go();
  }

  // ── Sessions ───────────────────────────────────────────────────────────────

  @override
  Stream<FocusSession?> watchActiveSession() {
    return (_db.select(_db.focusSessionsTable)
          ..where((s) => s.status.equals(FocusSessionStatus.active.index))
          ..orderBy([(s) => OrderingTerm.desc(s.startedAt)])
          ..limit(1))
        .watchSingleOrNull()
        .map((row) => row != null ? _sessionFromRow(row) : null);
  }

  @override
  Future<FocusSession?> getActiveSession() async {
    final row = await (_db.select(_db.focusSessionsTable)
          ..where((s) => s.status.equals(FocusSessionStatus.active.index))
          ..orderBy([(s) => OrderingTerm.desc(s.startedAt)])
          ..limit(1))
        .getSingleOrNull();
    return row != null ? _sessionFromRow(row) : null;
  }

  @override
  Stream<List<FocusSession>> watchRecentSessions({int limit = 10}) {
    return (_db.select(_db.focusSessionsTable)
          ..where(
            (s) => s.status.isNotValue(FocusSessionStatus.active.index),
          )
          ..orderBy([(s) => OrderingTerm.desc(s.startedAt)])
          ..limit(limit))
        .watch()
        .map((rows) => rows.map(_sessionFromRow).toList());
  }

  @override
  Future<FocusSession> startSession({
    String? scheduleId,
    required String label,
    required DateTime startedAt,
    required DateTime plannedEndAt,
    bool wasAutomatic = false,
  }) async {
    final id = _uuid.v4();
    await _db.into(_db.focusSessionsTable).insert(
          FocusSessionsTableCompanion.insert(
            id: id,
            scheduleId: Value(scheduleId),
            label: label.trim(),
            startedAt: startedAt.toUtc(),
            plannedEndAt: plannedEndAt.toUtc(),
            wasAutomatic: Value(wasAutomatic),
            status: Value(FocusSessionStatus.active.index),
          ),
        );
    final row = await (_db.select(_db.focusSessionsTable)
          ..where((s) => s.id.equals(id)))
        .getSingle();
    return _sessionFromRow(row);
  }

  @override
  Future<void> updateBlockedAttempts(
    String sessionId,
    int blockedAttemptsCount,
  ) async {
    await (_db.update(_db.focusSessionsTable)
          ..where((s) => s.id.equals(sessionId)))
        .write(
      FocusSessionsTableCompanion(
        blockedAttemptsCount: Value(blockedAttemptsCount),
      ),
    );
  }

  @override
  Future<FocusSession?> updateActiveSession(
    String sessionId, {
    String? label,
    DateTime? plannedEndAt,
  }) async {
    await (_db.update(_db.focusSessionsTable)
          ..where((s) => s.id.equals(sessionId)))
        .write(
      FocusSessionsTableCompanion(
        label: label != null ? Value(label.trim()) : const Value.absent(),
        plannedEndAt: plannedEndAt != null
            ? Value(plannedEndAt.toUtc())
            : const Value.absent(),
      ),
    );
    final row = await (_db.select(_db.focusSessionsTable)
          ..where((s) => s.id.equals(sessionId)))
        .getSingleOrNull();
    return row != null ? _sessionFromRow(row) : null;
  }

  @override
  Future<FocusSession?> endSession(
    String sessionId, {
    required FocusSessionStatus status,
    int? blockedAttemptsCount,
  }) async {
    final now = DateTime.now().toUtc();
    await (_db.update(_db.focusSessionsTable)
          ..where((s) => s.id.equals(sessionId)))
        .write(
      FocusSessionsTableCompanion(
        status: Value(status.index),
        endedAt: Value(now),
        blockedAttemptsCount: blockedAttemptsCount != null
            ? Value(blockedAttemptsCount)
            : const Value.absent(),
      ),
    );
    final row = await (_db.select(_db.focusSessionsTable)
          ..where((s) => s.id.equals(sessionId)))
        .getSingleOrNull();
    return row != null ? _sessionFromRow(row) : null;
  }
}
