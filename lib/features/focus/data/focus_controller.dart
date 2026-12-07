import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:humint/core/notifications/notification_service.dart';
import 'package:humint/features/focus/data/focus_platform_bridge.dart';
import 'package:humint/features/focus/domain/focus_app_rule.dart';
import 'package:humint/features/focus/domain/focus_policy.dart';
import 'package:humint/features/focus/domain/focus_repository.dart';
import 'package:humint/features/focus/domain/focus_schedule.dart';
import 'package:humint/features/focus/domain/focus_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persistence contract for dismissed scheduled focus occurrences so
/// manually stopped scheduled sessions do not reactivate within the same window.
abstract class FocusDismissedStore {
  Future<Set<String>> loadAll({DateTime? now});
  Future<void> add(String occurrenceKey, {DateTime? now});
  Future<bool> contains(String occurrenceKey, {DateTime? now});
}

/// SharedPreferences-backed [FocusDismissedStore].
class SharedPreferencesFocusDismissedStore implements FocusDismissedStore {
  const SharedPreferencesFocusDismissedStore();

  static const String prefsKey = 'pref_focus_dismissed_occurrences';

  Set<String> _prune(Iterable<String> raw, DateTime nowLocal) {
    final cutoff = DateTime(nowLocal.year, nowLocal.month, nowLocal.day)
        .subtract(const Duration(days: 2));
    final kept = <String>{};
    for (final entry in raw) {
      final parts = entry.split('|');
      if (parts.length != 3) continue;
      final dateParts = parts[1].split('-');
      if (dateParts.length != 3) continue;
      final y = int.tryParse(dateParts[0]);
      final m = int.tryParse(dateParts[1]);
      final d = int.tryParse(dateParts[2]);
      if (y == null || m == null || d == null) continue;
      final dt = DateTime(y, m, d);
      if (!dt.isBefore(cutoff)) {
        kept.add(entry);
      }
    }
    return kept;
  }

  @override
  Future<Set<String>> loadAll({DateTime? now}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(prefsKey) ?? const [];
      return _prune(list, (now ?? DateTime.now()).toLocal());
    } catch (_) {
      return const {};
    }
  }

  @override
  Future<void> add(String occurrenceKey, {DateTime? now}) async {
    if (occurrenceKey.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final current = prefs.getStringList(prefsKey) ?? const [];
      final updated = _prune(
        [...current, occurrenceKey],
        (now ?? DateTime.now()).toLocal(),
      );
      await prefs.setStringList(prefsKey, updated.toList());
    } catch (_) {}
  }

  @override
  Future<bool> contains(String occurrenceKey, {DateTime? now}) async {
    final all = await loadAll(now: now);
    return all.contains(occurrenceKey);
  }
}

/// Immutable UI/controller state for Focus Mode orchestration.
@immutable
class FocusControllerState {
  const FocusControllerState({
    this.isSyncing = false,
    this.capabilities = FocusPlatformCapabilities.fallback,
    this.hyperOsBackgroundConfirmed = false,
    this.installedApps = const [],
    this.nativeBlockedAttempts = 0,
    this.isEnforcementActive = false,
    this.enforcementError,
    this.lastError,
  });

  final bool isSyncing;
  final FocusPlatformCapabilities capabilities;
  final bool hyperOsBackgroundConfirmed;
  final List<InstalledAppInfo> installedApps;
  final int nativeBlockedAttempts;
  final bool isEnforcementActive;
  final String? enforcementError;
  final String? lastError;

  int get totalSetupStepCount {
    if (!capabilities.supportsSystemAppBlocking) return 0;
    return capabilities.isXiaomiHyperOs ? 6 : 5;
  }

  int get grantedSetupStepCount {
    if (!capabilities.supportsSystemAppBlocking) return 0;
    var count = 0;
    if (capabilities.hasUsageAccessPermission) count++;
    if (capabilities.hasOverlayPermission) count++;
    if (capabilities.hasNotificationPermission) count++;
    if (capabilities.hasExactAlarmPermission) count++;
    if (capabilities.isIgnoringBatteryOptimizations) count++;
    if (capabilities.isXiaomiHyperOs && hyperOsBackgroundConfirmed) count++;
    return count;
  }

  bool get isAndroidSetupComplete =>
      !capabilities.supportsSystemAppBlocking ||
      (capabilities.hasAllRequiredFocusSetupPermissions &&
          (!capabilities.isXiaomiHyperOs || hyperOsBackgroundConfirmed));

  FocusControllerState copyWith({
    bool? isSyncing,
    FocusPlatformCapabilities? capabilities,
    bool? hyperOsBackgroundConfirmed,
    List<InstalledAppInfo>? installedApps,
    int? nativeBlockedAttempts,
    bool? isEnforcementActive,
    String? enforcementError,
    bool clearEnforcementError = false,
    String? lastError,
    bool clearError = false,
  }) {
    return FocusControllerState(
      isSyncing: isSyncing ?? this.isSyncing,
      capabilities: capabilities ?? this.capabilities,
      hyperOsBackgroundConfirmed:
          hyperOsBackgroundConfirmed ?? this.hyperOsBackgroundConfirmed,
      installedApps: installedApps ?? this.installedApps,
      nativeBlockedAttempts:
          nativeBlockedAttempts ?? this.nativeBlockedAttempts,
      isEnforcementActive: isEnforcementActive ?? this.isEnforcementActive,
      enforcementError: clearEnforcementError
          ? null
          : (enforcementError ?? this.enforcementError),
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

/// Coordinates Focus Mode schedules, automatic session activation,
/// app block/exception policies, focus notifications, and native bridges.
class FocusController extends StateNotifier<FocusControllerState> {
  FocusController({
    required FocusRepository repository,
    required FocusPlatformBridge bridge,
    required NotificationService notifications,
    FocusDismissedStore? dismissedStore,
    bool Function()? focusNotificationsEnabledProvider,
    Future<void> Function()? ensurePreferencesReady,
    DateTime Function()? nowProvider,
    bool enablePeriodicTicker = true,
  })  : _repo = repository,
        _bridge = bridge,
        _notifications = notifications,
        _dismissedStore =
            dismissedStore ?? const SharedPreferencesFocusDismissedStore(),
        _focusNotificationsEnabled = focusNotificationsEnabledProvider ??
            (() => notifications.focusNotificationsEnabled),
        _ensurePreferencesReady = ensurePreferencesReady,
        _now = nowProvider ?? DateTime.now,
        super(const FocusControllerState()) {
    if (enablePeriodicTicker) {
      _ticker = Timer.periodic(
        const Duration(seconds: 15),
        (_) => unawaited(evaluateAutomaticSchedules()),
      );
    }
  }

  static const String hyperOsConfirmedPrefsKey =
      'pref_focus_hyperos_bg_confirmed';

  final FocusRepository _repo;
  final FocusPlatformBridge _bridge;
  final NotificationService _notifications;
  final FocusDismissedStore _dismissedStore;
  final bool Function() _focusNotificationsEnabled;
  final Future<void> Function()? _ensurePreferencesReady;
  final DateTime Function() _now;
  Timer? _ticker;
  bool _syncInFlight = false;
  bool _capabilitiesLoaded = false;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<bool> _loadHyperOsBackgroundConfirmed() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(hyperOsConfirmedPrefsKey) ?? false;
    } catch (_) {
      return state.hyperOsBackgroundConfirmed;
    }
  }

  /// Persists the user's manual confirmation that HyperOS / MIUI background
  /// restrictions (Autostart + Background pop-up windows) have been enabled.
  Future<void> setHyperOsBackgroundConfirmed(bool confirmed) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(hyperOsConfirmedPrefsKey, confirmed);
    } catch (_) {}
    if (mounted) {
      state = state.copyWith(hyperOsBackgroundConfirmed: confirmed);
    }
  }

  /// Re-reads Android platform capabilities and HyperOS confirmation status
  /// without stalling on full app enumeration (ideal on lifecycle resume).
  Future<FocusPlatformCapabilities> refreshCapabilities() async {
    final capabilities = await _bridge.getCapabilities();
    final hyperOsConfirmed = await _loadHyperOsBackgroundConfirmed();
    _capabilitiesLoaded = true;
    if (mounted) {
      state = state.copyWith(
        capabilities: capabilities,
        hyperOsBackgroundConfirmed: hyperOsConfirmed,
      );
    }
    if (capabilities.supportsSystemAppBlocking &&
        capabilities.hasAllAndroidBlockingPermissions) {
      final activeDb = await _repo.getActiveSession();
      if (activeDb != null) {
        await _reconcileNativeState();
      }
    }
    return capabilities;
  }

  Future<FocusPlatformCapabilities> _ensureCapabilitiesLoaded({
    bool forceRefresh = false,
  }) async {
    if (!_capabilitiesLoaded || forceRefresh) {
      final capabilities = await _bridge.getCapabilities();
      final hyperOsConfirmed = await _loadHyperOsBackgroundConfirmed();
      _capabilitiesLoaded = true;
      if (mounted) {
        state = state.copyWith(
          capabilities: capabilities,
          hyperOsBackgroundConfirmed: hyperOsConfirmed,
        );
      }
      return capabilities;
    }
    return state.capabilities;
  }

  /// Refreshes platform capabilities, installed apps, native state, schedule
  /// activation, focus notifications, and native config sync.
  Future<void> syncEverything({bool loadApps = false}) async {
    if (_syncInFlight) return;
    _syncInFlight = true;
    state = state.copyWith(isSyncing: true, clearError: true);

    try {
      await _ensurePreferencesReady?.call();
      await _ensureCapabilitiesLoaded(forceRefresh: true);
      List<InstalledAppInfo> apps = state.installedApps;
      if (loadApps || apps.isEmpty) {
        apps = await _bridge.getInstalledApps();
        if (mounted) {
          state = state.copyWith(installedApps: apps);
        }
      }

      await _reconcileNativeState();
      await evaluateAutomaticSchedules();
      await _syncNotificationsAndNativeConfig();
    } catch (e) {
      state = state.copyWith(lastError: e.toString());
    } finally {
      _syncInFlight = false;
      if (mounted) {
        state = state.copyWith(isSyncing: false);
      }
    }
  }

  /// Syncs notification preferences and native schedules after a settings change.
  Future<void> onFocusNotificationsPreferenceChanged() async {
    await _syncNotificationsAndNativeConfig();
  }

  Future<void> refreshCapabilitiesAndApps() async {
    final capabilities = await _bridge.getCapabilities();
    final apps = await _bridge.getInstalledApps();
    if (mounted) {
      state = state.copyWith(
        capabilities: capabilities,
        installedApps: apps,
      );
    }
  }

  Future<void> _updateEnforcementFromNative(NativeFocusState nativeState) async {
    if (!mounted) return;
    final caps = state.capabilities;
    final canEnforce = caps.hasAllAndroidBlockingPermissions;
    final effectiveActive =
        nativeState.isActive && nativeState.isEnforcementActive && canEnforce;
    String? error = nativeState.enforcementError;
    if (nativeState.isActive &&
        caps.supportsSystemAppBlocking &&
        !canEnforce &&
        error == null) {
      error = !caps.hasUsageAccessPermission
          ? 'missing_usage_access'
          : 'missing_overlay_permission';
    }
    state = state.copyWith(
      nativeBlockedAttempts: nativeState.blockedAttemptsCount,
      isEnforcementActive: effectiveActive,
      enforcementError: error,
      clearEnforcementError: error == null,
    );
  }

  Future<void> _reconcileNativeState() async {
    var nativeState = await _bridge.getNativeFocusState();
    final activeDb = await _repo.getActiveSession();

    if (activeDb != null &&
        nativeState.blockedAttemptsCount > activeDb.blockedAttemptsCount) {
      await _repo.updateBlockedAttempts(
        activeDb.id,
        nativeState.blockedAttemptsCount,
      );
    }

    // Recover native enforcement if a valid session is active in Drift and
    // Android blocking permissions are now available, without restarting
    // a service that is already active and enforcing.
    final nowUtc = _now().toUtc();
    if (activeDb != null &&
        activeDb.plannedEndAt.toUtc().isAfter(nowUtc) &&
        state.capabilities.supportsSystemAppBlocking &&
        state.capabilities.hasAllAndroidBlockingPermissions) {
      if (!nativeState.isActive) {
        final rules = await _repo.getAppRules();
        final schedule = activeDb.scheduleId != null
            ? await _repo.getScheduleById(activeDb.scheduleId!)
            : null;
        final blocked = FocusBlockPolicy.effectiveBlockedPackages(
          schedule: schedule,
          globalRules: rules,
        );
        final allowed = FocusBlockPolicy.effectiveAllowedExceptions(
          schedule: schedule,
          globalRules: rules,
        );
        await _bridge.startNativeBlockingSession(
          sessionId: activeDb.id,
          scheduleId: activeDb.scheduleId,
          label: activeDb.label,
          endAtUtc: activeDb.plannedEndAt.toUtc(),
          blockedPackages: blocked,
          allowedPackages: allowed,
          wasAutomatic: activeDb.wasAutomatic,
        );
        nativeState = await _bridge.getNativeFocusState();
      } else if (!nativeState.isEnforcementActive) {
        await _bridge.ensureNativeEnforcement();
        nativeState = await _bridge.getNativeFocusState();
      }
    }

    await _updateEnforcementFromNative(nativeState);

    // If Android AlarmManager started a scheduled session while Flutter was closed,
    // mirror it into Drift so UI shows the live session.
    if (activeDb == null &&
        nativeState.isActive &&
        nativeState.plannedEndUtc != null &&
        nativeState.plannedEndUtc!.isAfter(_now().toUtc())) {
      await _repo.startSession(
        scheduleId: nativeState.scheduleId,
        label: nativeState.label?.trim().isNotEmpty == true
            ? nativeState.label!.trim()
            : 'Mode Fokus Terjadwal',
        startedAt: _now().toUtc(),
        plannedEndAt: nativeState.plannedEndUtc!,
        wasAutomatic: nativeState.wasAutomatic,
      );
    }
  }

  /// Checks whether the active session has elapsed or an enabled schedule
  /// should automatically start a session now.
  Future<void> evaluateAutomaticSchedules() async {
    final nowLocal = _now().toLocal();
    final nowUtc = nowLocal.toUtc();
    final schedules = await _repo.getSchedules();
    final rules = await _repo.getAppRules();
    final active = await _repo.getActiveSession();
    final caps = await _ensureCapabilitiesLoaded(forceRefresh: true);

    // 1. Complete any active session whose planned end time has passed.
    if (active != null && !active.plannedEndAt.toUtc().isAfter(nowUtc)) {
      final nativeState = await _bridge.getNativeFocusState();
      final attempts =
          nativeState.blockedAttemptsCount > active.blockedAttemptsCount
              ? nativeState.blockedAttemptsCount
              : active.blockedAttemptsCount;
      await _repo.endSession(
        active.id,
        status: FocusSessionStatus.completed,
        blockedAttemptsCount: attempts,
      );
      await _bridge.stopNativeBlockingSession();

      // Avoid duplicate session-end notifications on Android when native receiver
      // already ended and notified for an automatic schedule.
      final nativeAlreadyNotifiedEnd =
          caps.supportsSystemAppBlocking &&
              active.wasAutomatic &&
              nativeState.endedByAlarm;
      if (!nativeAlreadyNotifiedEnd && _focusNotificationsEnabled()) {
        await _notifications.showFocusSessionEnded(
          label: active.label,
          blockedAttempts: attempts,
        );
      }

      if (mounted) {
        state = state.copyWith(
          nativeBlockedAttempts: 0,
          isEnforcementActive: false,
          clearEnforcementError: true,
        );
      }
    }

    // 2. If no active session exists now, reconcile native state first in case
    // Android's ACTION_FOCUS_START already started it, then check schedules.
    final currentActive = await _repo.getActiveSession();
    if (currentActive != null) return;

    await _reconcileNativeState();
    if (await _repo.getActiveSession() != null) return;

    final dismissedKeys = await _dismissedStore.loadAll(now: nowLocal);

    FocusSchedule? matchingSchedule;
    DateTime? matchingEndLocal;
    for (final schedule in schedules) {
      if (!schedule.isActiveAt(nowLocal)) continue;
      final endLocal = schedule.currentWindowEnd(nowLocal);
      if (endLocal == null) continue;
      final occKey = schedule.occurrenceKeyForWindowEnd(endLocal);
      if (dismissedKeys.contains(occKey)) continue;
      matchingSchedule = schedule;
      matchingEndLocal = endLocal;
      break;
    }

    if (matchingSchedule != null && matchingEndLocal != null) {
      final endUtc = matchingEndLocal.toUtc();
      if (!endUtc.isAfter(nowUtc)) return;

      final session = await _repo.startSession(
        scheduleId: matchingSchedule.id,
        label: matchingSchedule.name,
        startedAt: nowUtc,
        plannedEndAt: endUtc,
        wasAutomatic: true,
      );

      final blocked = FocusBlockPolicy.effectiveBlockedPackages(
        schedule: matchingSchedule,
        globalRules: rules,
      );
      final allowed = FocusBlockPolicy.effectiveAllowedExceptions(
        schedule: matchingSchedule,
        globalRules: rules,
      );

      await _bridge.startNativeBlockingSession(
        sessionId: session.id,
        scheduleId: matchingSchedule.id,
        label: session.label,
        endAtUtc: endUtc,
        blockedPackages: blocked,
        allowedPackages: allowed,
        wasAutomatic: true,
      );

      final updatedNative = await _bridge.getNativeFocusState();
      await _updateEnforcementFromNative(updatedNative);

      if (_focusNotificationsEnabled()) {
        final durationMinutes =
            matchingEndLocal.difference(nowLocal).inMinutes.clamp(1, 1440);
        await _notifications.showFocusSessionStarted(
          label: matchingSchedule.name,
          durationMinutes: durationMinutes,
        );
      }
    }
  }

  /// Starts a manual Focus Mode session for [duration].
  Future<FocusSession> startManualSession({
    required Duration duration,
    String label = 'Sesi Fokus Cepat',
  }) async {
    final existing = await _repo.getActiveSession();
    if (existing != null) {
      await stopActiveSession(completed: false, silent: true);
    }

    final nowUtc = _now().toUtc();
    final endUtc = nowUtc.add(duration);
    final rules = await _repo.getAppRules();
    final blocked = FocusBlockPolicy.effectiveBlockedPackages(
      globalRules: rules,
    );
    final allowed = FocusBlockPolicy.effectiveAllowedExceptions(
      globalRules: rules,
    );

    final session = await _repo.startSession(
      label: label,
      startedAt: nowUtc,
      plannedEndAt: endUtc,
      wasAutomatic: false,
    );

    await _bridge.startNativeBlockingSession(
      sessionId: session.id,
      label: session.label,
      endAtUtc: endUtc,
      blockedPackages: blocked,
      allowedPackages: allowed,
      wasAutomatic: false,
    );

    final updatedNative = await _bridge.getNativeFocusState();
    await _updateEnforcementFromNative(updatedNative);

    if (_focusNotificationsEnabled()) {
      await _notifications.showFocusSessionStarted(
        label: session.label,
        durationMinutes: duration.inMinutes.clamp(1, 1440),
      );
    }
    await _syncNotificationsAndNativeConfig();
    return session;
  }

  /// Stops the active session (if any). If a scheduled session is manually ended
  /// early (`completed == false` and `recordDismissal == true`), records its
  /// occurrence key as dismissed so it does not reactivate during the same window.
  Future<void> stopActiveSession({
    bool completed = false,
    bool silent = false,
    bool recordDismissal = true,
  }) async {
    final nowLocal = _now().toLocal();
    final active = await _repo.getActiveSession();
    if (active == null) {
      await _bridge.stopNativeBlockingSession();
      if (mounted) {
        state = state.copyWith(
          isEnforcementActive: false,
          clearEnforcementError: true,
        );
      }
      return;
    }

    // Record dismissed occurrence key only when the user manually cancels a scheduled session.
    if (!completed && recordDismissal && active.scheduleId != null) {
      final schedule = await _repo.getScheduleById(active.scheduleId!);
      final windowEnd = schedule?.currentWindowEnd(nowLocal) ??
          active.plannedEndAt.toLocal();
      if (schedule != null) {
        final key = schedule.occurrenceKeyForWindowEnd(windowEnd);
        await _dismissedStore.add(key, now: nowLocal);
      }
    }

    final nativeState = await _bridge.getNativeFocusState();
    final attempts =
        nativeState.blockedAttemptsCount > active.blockedAttemptsCount
            ? nativeState.blockedAttemptsCount
            : active.blockedAttemptsCount;

    await _repo.endSession(
      active.id,
      status:
          completed ? FocusSessionStatus.completed : FocusSessionStatus.cancelled,
      blockedAttemptsCount: attempts,
    );
    await _bridge.stopNativeBlockingSession();

    if (!silent && _focusNotificationsEnabled()) {
      await _notifications.showFocusSessionEnded(
        label: active.label,
        blockedAttempts: attempts,
      );
    }

    if (mounted) {
      state = state.copyWith(
        nativeBlockedAttempts: 0,
        isEnforcementActive: false,
        clearEnforcementError: true,
      );
    }
    await _syncNotificationsAndNativeConfig();
  }

  // ── Schedule CRUD ──────────────────────────────────────────────────────────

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
    await _notifications.requestPermissionsContextually();
    final schedule = await _repo.createSchedule(
      name: name,
      daysOfWeek: daysOfWeek,
      startMinutes: startMinutes,
      endMinutes: endMinutes,
      isEnabled: isEnabled,
      blockedPackages: blockedPackages,
      allowedPackages: allowedPackages,
      notifyBeforeMinutes: notifyBeforeMinutes,
      colorValue: colorValue,
    );
    await evaluateAutomaticSchedules();
    await _syncNotificationsAndNativeConfig();
    return schedule;
  }

  Future<FocusSchedule> updateSchedule(FocusSchedule schedule) async {
    final updated = await _repo.updateSchedule(schedule);
    final active = await _repo.getActiveSession();
    if (active != null && active.wasAutomatic && active.scheduleId == updated.id) {
      final nowLocal = _now().toLocal();
      if (!updated.isEnabled ||
          updated.isDeleted ||
          !updated.isActiveAt(nowLocal)) {
        await stopActiveSession(
          completed: false,
          silent: true,
          recordDismissal: false,
        );
      } else {
        final newEndLocal = updated.currentWindowEnd(nowLocal);
        if (newEndLocal != null) {
          final newEndUtc = newEndLocal.toUtc();
          final rules = await _repo.getAppRules();
          final blocked = FocusBlockPolicy.effectiveBlockedPackages(
            schedule: updated,
            globalRules: rules,
          );
          final allowed = FocusBlockPolicy.effectiveAllowedExceptions(
            schedule: updated,
            globalRules: rules,
          );
          await _repo.updateActiveSession(
            active.id,
            label: updated.name,
            plannedEndAt: newEndUtc,
          );
          await _bridge.updateNativeBlockingSession(
            label: updated.name,
            endAtUtc: newEndUtc,
            blockedPackages: blocked,
            allowedPackages: allowed,
          );
        }
      }
    }
    await evaluateAutomaticSchedules();
    await _syncNotificationsAndNativeConfig();
    return updated;
  }

  Future<void> toggleSchedule(String id, bool isEnabled) async {
    if (isEnabled) {
      await _notifications.requestPermissionsContextually();
    }
    await _repo.setScheduleEnabled(id, isEnabled);
    if (!isEnabled) {
      await _notifications.cancelFocusScheduleNotifications(id);
      final active = await _repo.getActiveSession();
      if (active != null && active.wasAutomatic && active.scheduleId == id) {
        await stopActiveSession(
          completed: false,
          silent: true,
          recordDismissal: false,
        );
      }
    }
    await evaluateAutomaticSchedules();
    await _syncNotificationsAndNativeConfig();
  }

  Future<void> deleteSchedule(String id) async {
    await _repo.softDeleteSchedule(id);
    await _notifications.cancelFocusScheduleNotifications(id);
    final active = await _repo.getActiveSession();
    if (active != null && active.wasAutomatic && active.scheduleId == id) {
      await stopActiveSession(
        completed: false,
        silent: true,
        recordDismissal: false,
      );
    }
    await _syncNotificationsAndNativeConfig();
  }

  Future<void> restoreSchedule(String id) async {
    await _repo.restoreSchedule(id);
    await evaluateAutomaticSchedules();
    await _syncNotificationsAndNativeConfig();
  }

  // ── App Rules CRUD ─────────────────────────────────────────────────────────

  Future<void> setAppRule(InstalledAppInfo app, FocusAppRuleType type) async {
    await _repo.upsertAppRule(
      packageId: app.packageId,
      appName: app.appName,
      ruleType: type,
    );
    await _syncNotificationsAndNativeConfig();
  }

  Future<void> removeAppRule(String packageId) async {
    await _repo.deleteAppRule(packageId);
    await _syncNotificationsAndNativeConfig();
  }

  // ── Internal Sync ──────────────────────────────────────────────────────────

  Future<void> _syncNotificationsAndNativeConfig() async {
    await _ensurePreferencesReady?.call();
    final caps = await _ensureCapabilitiesLoaded();
    final nowLocal = _now().toLocal();
    final schedules = await _repo.getSchedules();
    final rules = await _repo.getAppRules();
    final dismissedKeys = await _dismissedStore.loadAll(now: nowLocal);
    final focusNotifEnabled = _focusNotificationsEnabled();
    _notifications.focusNotificationsEnabled = focusNotifEnabled;

    final globalBlocked = FocusBlockPolicy.effectiveBlockedPackages(
      globalRules: rules,
    );
    final globalAllowed = FocusBlockPolicy.effectiveAllowedExceptions(
      globalRules: rules,
    );

    await _bridge.syncFocusConfig(
      blockedPackages: globalBlocked,
      allowedPackages: globalAllowed,
      schedules: schedules,
      focusNotificationsEnabled: focusNotifEnabled,
      dismissedOccurrences: dismissedKeys,
    );

    // Always cancel old Dart scheduled notifications first to avoid stale duplicates.
    for (final schedule in schedules) {
      await _notifications.cancelFocusScheduleNotifications(schedule.id);
    }

    // On Android (`supportsSystemAppBlocking == true`), native FocusScheduleAlarmReceiver
    // is the sole authoritative emitter of pre-start/start/end notifications.
    // Dart only schedules focus notifications on guided platforms (iOS/tests without native alarms).
    if (caps.supportsSystemAppBlocking || !focusNotifEnabled) {
      return;
    }

    final scheduledSlots = <String>{};
    final baseDay = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);

    for (final schedule in schedules) {
      if (!schedule.isEnabled || schedule.isDeleted) continue;

      // Overnight post-midnight END recovery from yesterday (offset = -1)
      if (schedule.isOvernight) {
        final yesterday = baseDay.subtract(const Duration(days: 1));
        if (schedule.daysOfWeek.contains(yesterday.weekday)) {
          final end = baseDay.add(Duration(minutes: schedule.endMinutes));
          final key = schedule.occurrenceKeyForWindowEnd(end);
          if (end.isAfter(nowLocal) && !dismissedKeys.contains(key)) {
            final slot = '${schedule.id}:${yesterday.weekday}:end';
            if (scheduledSlots.add(slot)) {
              await _notifications.scheduleFocusEnd(
                scheduleId: schedule.id,
                scheduleName: schedule.name,
                weekday: yesterday.weekday,
                triggerLocal: end,
                now: nowLocal,
              );
            }
          }
        }
      }

      // Rolling 8-day scan (offset 0..7) so weekly 1-day schedules roll over cleanly.
      for (var offset = 0; offset <= 7; offset++) {
        final day = baseDay.add(Duration(days: offset));
        if (!schedule.daysOfWeek.contains(day.weekday)) continue;

        final start = day.add(Duration(minutes: schedule.startMinutes));
        final end = schedule.isOvernight
            ? day
                .add(const Duration(days: 1))
                .add(Duration(minutes: schedule.endMinutes))
            : day.add(Duration(minutes: schedule.endMinutes));
        final key = schedule.occurrenceKeyForWindowEnd(end);
        final isDismissed = dismissedKeys.contains(key);

        if (schedule.notifyBeforeMinutes > 0 && !isDismissed) {
          final preStart =
              start.subtract(Duration(minutes: schedule.notifyBeforeMinutes));
          if (preStart.isAfter(nowLocal)) {
            final slot = '${schedule.id}:${day.weekday}:pre';
            if (scheduledSlots.add(slot)) {
              await _notifications.scheduleFocusPreStart(
                scheduleId: schedule.id,
                scheduleName: schedule.name,
                weekday: day.weekday,
                triggerLocal: preStart,
                minutesBefore: schedule.notifyBeforeMinutes,
                now: nowLocal,
              );
            }
          }
        }

        if (start.isAfter(nowLocal) && !isDismissed) {
          final slot = '${schedule.id}:${day.weekday}:start';
          if (scheduledSlots.add(slot)) {
            await _notifications.scheduleFocusStart(
              scheduleId: schedule.id,
              scheduleName: schedule.name,
              weekday: day.weekday,
              triggerLocal: start,
              now: nowLocal,
            );
          }
        }

        if (end.isAfter(nowLocal) && !isDismissed) {
          final slot = '${schedule.id}:${day.weekday}:end';
          if (scheduledSlots.add(slot)) {
            await _notifications.scheduleFocusEnd(
              scheduleId: schedule.id,
              scheduleName: schedule.name,
              weekday: day.weekday,
              triggerLocal: end,
              now: nowLocal,
            );
          }
        }
      }
    }
  }
}
