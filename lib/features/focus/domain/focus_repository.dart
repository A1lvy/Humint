import 'package:humint/features/focus/domain/focus_app_rule.dart';
import 'package:humint/features/focus/domain/focus_schedule.dart';
import 'package:humint/features/focus/domain/focus_session.dart';

/// Abstract repository contract for Focus Mode schedules, app rules, and sessions.
abstract class FocusRepository {
  // ── Schedules ──────────────────────────────────────────────────────────────

  Stream<List<FocusSchedule>> watchSchedules();

  Future<List<FocusSchedule>> getSchedules();

  Future<FocusSchedule?> getScheduleById(String id);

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
  });

  Future<FocusSchedule> updateSchedule(FocusSchedule schedule);

  Future<void> setScheduleEnabled(String id, bool isEnabled);

  Future<void> softDeleteSchedule(String id);

  Future<void> restoreSchedule(String id);

  // ── App Rules ──────────────────────────────────────────────────────────────

  Stream<List<FocusAppRule>> watchAppRules();

  Future<List<FocusAppRule>> getAppRules();

  Future<FocusAppRule> upsertAppRule({
    required String packageId,
    required String appName,
    required FocusAppRuleType ruleType,
    bool isSystemPreset = false,
  });

  Future<void> deleteAppRule(String packageId);

  // ── Sessions ───────────────────────────────────────────────────────────────

  Stream<FocusSession?> watchActiveSession();

  Future<FocusSession?> getActiveSession();

  Stream<List<FocusSession>> watchRecentSessions({int limit = 10});

  Future<FocusSession> startSession({
    String? scheduleId,
    required String label,
    required DateTime startedAt,
    required DateTime plannedEndAt,
    bool wasAutomatic = false,
  });

  Future<void> updateBlockedAttempts(String sessionId, int blockedAttemptsCount);

  Future<FocusSession?> updateActiveSession(
    String sessionId, {
    String? label,
    DateTime? plannedEndAt,
  });

  Future<FocusSession?> endSession(
    String sessionId, {
    required FocusSessionStatus status,
    int? blockedAttemptsCount,
  });
}
