import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/database/app_database.dart';
import 'package:humint/core/notifications/notification_service.dart';
import 'package:humint/features/focus/data/focus_controller.dart';
import 'package:humint/features/focus/data/focus_platform_bridge.dart';
import 'package:humint/features/focus/data/local_focus_repository.dart';
import 'package:humint/features/focus/domain/focus_app_rule.dart';
import 'package:humint/features/focus/domain/focus_schedule.dart';
import 'package:timezone/timezone.dart' as tz;

class _InMemoryDismissedStore implements FocusDismissedStore {
  final Set<String> keys = {};

  @override
  Future<void> add(String occurrenceKey, {DateTime? now}) async {
    keys.add(occurrenceKey);
  }

  @override
  Future<bool> contains(String occurrenceKey, {DateTime? now}) async {
    return keys.contains(occurrenceKey);
  }

  @override
  Future<Set<String>> loadAll({DateTime? now}) async => Set.of(keys);
}

class _FakeBridge implements FocusPlatformBridge {
  FocusPlatformCapabilities capabilities = const FocusPlatformCapabilities(
    supportsSystemAppBlocking: true,
    supportsInstalledAppsQuery: true,
    hasUsageAccessPermission: true,
    hasOverlayPermission: true,
    hasExactAlarmPermission: true,
    platformMode: 'android_native',
  );
  List<InstalledAppInfo> installedApps = const [
    InstalledAppInfo(
      packageId: 'com.instagram.android',
      appName: 'Instagram',
    ),
    InstalledAppInfo(
      packageId: 'com.whatsapp',
      appName: 'WhatsApp',
    ),
  ];

  NativeFocusState nativeState = NativeFocusState.inactive;
  Set<String> syncedBlocked = {};
  Set<String> syncedAllowed = {};
  Set<String> lastStartedBlocked = {};
  Set<String> lastStartedAllowed = {};
  List<FocusSchedule> syncedSchedules = [];
  bool syncedFocusNotificationsEnabled = true;
  Set<String> syncedDismissedOccurrences = {};
  int getCapabilitiesCount = 0;
  int startNativeCount = 0;
  int stopNativeCount = 0;
  int ensureEnforcementCount = 0;
  int updateNativeCount = 0;
  String? lastUpdatedLabel;
  DateTime? lastUpdatedEndAtUtc;
  bool simulateFgsRejected = false;

  @override
  Future<FocusPlatformCapabilities> getCapabilities() async {
    getCapabilitiesCount++;
    return capabilities;
  }

  @override
  Future<List<InstalledAppInfo>> getInstalledApps() async => installedApps;

  @override
  Future<NativeFocusState> getNativeFocusState() async => nativeState;

  @override
  Future<void> openAppNotificationSettings() async {}

  @override
  Future<void> openOemAutostartSettings() async {}

  @override
  Future<void> openOemBackgroundSettings() async {}

  @override
  Future<void> requestIgnoreBatteryOptimizations() async {}

  @override
  Future<void> requestExactAlarmPermission() async {}

  @override
  Future<void> requestOverlayPermission() async {}

  @override
  Future<void> requestUsageAccessPermission() async {}

  @override
  Future<void> startNativeBlockingSession({
    required String sessionId,
    String? scheduleId,
    required String label,
    required DateTime endAtUtc,
    required Set<String> blockedPackages,
    required Set<String> allowedPackages,
    required bool wasAutomatic,
  }) async {
    startNativeCount++;
    lastStartedBlocked = blockedPackages;
    lastStartedAllowed = allowedPackages;
    final hasPerms = capabilities.hasAllAndroidBlockingPermissions;
    nativeState = NativeFocusState(
      isActive: true,
      sessionId: sessionId,
      scheduleId: scheduleId,
      label: label,
      endEpochMs: endAtUtc.millisecondsSinceEpoch,
      wasAutomatic: wasAutomatic,
      isEnforcementActive:
          capabilities.supportsSystemAppBlocking && hasPerms && !simulateFgsRejected,
      enforcementError: simulateFgsRejected
          ? 'fgs_start_rejected'
          : (!hasPerms ? 'missing_overlay_permission' : null),
    );
  }

  @override
  Future<void> stopNativeBlockingSession() async {
    stopNativeCount++;
    nativeState = NativeFocusState.inactive;
  }

  @override
  Future<bool> ensureNativeEnforcement() async {
    ensureEnforcementCount++;
    if (!nativeState.isActive) return false;
    final canEnforce = capabilities.supportsSystemAppBlocking &&
        capabilities.hasAllAndroidBlockingPermissions &&
        !simulateFgsRejected;
    nativeState = NativeFocusState(
      isActive: nativeState.isActive,
      sessionId: nativeState.sessionId,
      scheduleId: nativeState.scheduleId,
      label: nativeState.label,
      endEpochMs: nativeState.endEpochMs,
      blockedAttemptsCount: nativeState.blockedAttemptsCount,
      wasAutomatic: nativeState.wasAutomatic,
      isEnforcementActive: canEnforce,
      enforcementError: simulateFgsRejected
          ? 'fgs_start_rejected'
          : (!capabilities.hasOverlayPermission
              ? 'missing_overlay_permission'
              : null),
    );
    return canEnforce;
  }

  @override
  Future<void> updateNativeBlockingSession({
    required String label,
    required DateTime endAtUtc,
    required Set<String> blockedPackages,
    required Set<String> allowedPackages,
  }) async {
    updateNativeCount++;
    lastUpdatedLabel = label;
    lastUpdatedEndAtUtc = endAtUtc;
    nativeState = NativeFocusState(
      isActive: nativeState.isActive,
      sessionId: nativeState.sessionId,
      scheduleId: nativeState.scheduleId,
      label: label,
      endEpochMs: endAtUtc.millisecondsSinceEpoch,
      blockedAttemptsCount: nativeState.blockedAttemptsCount,
      wasAutomatic: nativeState.wasAutomatic,
      isEnforcementActive: nativeState.isEnforcementActive,
      enforcementError: nativeState.enforcementError,
    );
  }

  @override
  Future<void> syncFocusConfig({
    required Set<String> blockedPackages,
    required Set<String> allowedPackages,
    required List<FocusSchedule> schedules,
    bool focusNotificationsEnabled = true,
    Set<String> dismissedOccurrences = const {},
  }) async {
    syncedBlocked = blockedPackages;
    syncedAllowed = allowedPackages;
    syncedSchedules = schedules;
    syncedFocusNotificationsEnabled = focusNotificationsEnabled;
    syncedDismissedOccurrences = dismissedOccurrences;
  }
}

class _FakeNotifBackend implements NotificationBackend {
  final List<({int id, String title, tz.TZDateTime scheduledDate, bool isFocusChannel})>
      scheduled = [];
  final List<({int id, String title, String body, bool isFocusChannel})>
      instants = [];
  final List<int> cancelled = [];

  @override
  Future<bool> areNotificationsEnabled() async => true;

  @override
  Future<bool> canScheduleExactNotifications() async => true;

  @override
  Future<void> cancel(int id) async => cancelled.add(id);

  @override
  Future<void> cancelAll() async {}

  @override
  Future<String?> getLaunchPayload() async => null;

  @override
  Future<String> getLocalTimezoneName() async => 'Asia/Jakarta';

  @override
  Future<void> initialize({
    required void Function(String? payload) onTap,
    void Function(String? payload, String actionId)? onAction,
  }) async {}

  @override
  Future<bool> requestExactAlarmsPermission() async => true;

  @override
  Future<bool> requestNotificationsPermission() async => true;

  @override
  Future<void> showInstant({
    required int id,
    required String title,
    required String body,
    required String payload,
    bool isFocusChannel = false,
  }) async {
    instants.add((
      id: id,
      title: title,
      body: body,
      isFocusChannel: isFocusChannel,
    ));
  }

  @override
  Future<void> zonedSchedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required bool exact,
    required String payload,
    bool isFocusChannel = false,
    bool includeTaskActions = false,
  }) async {
    scheduled.add((
      id: id,
      title: title,
      scheduledDate: scheduledDate,
      isFocusChannel: isFocusChannel,
    ));
  }
}

void main() {
  late AppDatabase db;
  late LocalFocusRepository repo;
  late _FakeBridge bridge;
  late _FakeNotifBackend notifBackend;
  late NotificationService notifService;
  late _InMemoryDismissedStore dismissedStore;
  late DateTime fakeNow;
  late bool focusNotifEnabled;
  late FocusController controller;

  FocusController createController({
    Future<void> Function()? ensurePreferencesReady,
  }) {
    return FocusController(
      repository: repo,
      bridge: bridge,
      notifications: notifService,
      dismissedStore: dismissedStore,
      focusNotificationsEnabledProvider: () => focusNotifEnabled,
      ensurePreferencesReady: ensurePreferencesReady,
      nowProvider: () => fakeNow,
      enablePeriodicTicker: false,
    );
  }

  setUp(() {
    db = AppDatabase.forTestingExecutor(NativeDatabase.memory());
    repo = LocalFocusRepository(db);
    bridge = _FakeBridge();
    notifBackend = _FakeNotifBackend();
    fakeNow = DateTime(2026, 12, 7, 19, 30);
    notifService = NotificationService.forTesting(
      notifBackend,
      nowProvider: () => fakeNow,
    );
    dismissedStore = _InMemoryDismissedStore();
    focusNotifEnabled = true;
    controller = createController();
  });

  tearDown(() async {
    controller.dispose();
    await db.close();
  });

  group('FocusController P0 Orchestration & Regression', () {
    test('automatically activates and completes scheduled focus session',
        () async {
      await controller.setAppRule(
        const InstalledAppInfo(
          packageId: 'com.instagram.android',
          appName: 'Instagram',
        ),
        FocusAppRuleType.blocked,
      );
      await controller.setAppRule(
        const InstalledAppInfo(
          packageId: 'com.whatsapp',
          appName: 'WhatsApp',
        ),
        FocusAppRuleType.allowedException,
      );

      final schedule = await controller.createSchedule(
        name: 'Belajar Malam',
        daysOfWeek: const {1},
        startMinutes: 19 * 60,
        endMinutes: 21 * 60,
      );

      final active = await repo.getActiveSession();
      expect(active, isNotNull);
      expect(active?.scheduleId, schedule.id);
      expect(active?.wasAutomatic, isTrue);
      expect(bridge.startNativeCount, 1);
      expect(bridge.syncedBlocked, {'com.instagram.android'});
      expect(bridge.syncedAllowed, {'com.whatsapp'});
      expect(controller.state.isEnforcementActive, isTrue);

      // Advance clock past 21:00 -> automatic completion
      fakeNow = DateTime(2026, 12, 7, 21, 5);
      await controller.evaluateAutomaticSchedules();

      expect(await repo.getActiveSession(), isNull);
      expect(bridge.stopNativeCount, 1);
      expect(controller.state.isEnforcementActive, isFalse);
    });

    test(
        'manually stopping scheduled session suppresses same occurrence across restarts but allows next week',
        () async {
      final schedule = await controller.createSchedule(
        name: 'Belajar Senin',
        daysOfWeek: const {1}, // Monday
        startMinutes: 19 * 60,
        endMinutes: 21 * 60,
      );
      expect(await repo.getActiveSession(), isNotNull);

      // User manually stops early at 19:35
      fakeNow = DateTime(2026, 12, 7, 19, 35);
      await controller.stopActiveSession(completed: false);
      expect(await repo.getActiveSession(), isNull);
      expect(dismissedStore.keys, isNotEmpty);
      expect(bridge.syncedDismissedOccurrences, dismissedStore.keys);

      // Simulate 15-second ticker firing 15s later -> MUST NOT reactivate
      fakeNow = DateTime(2026, 12, 7, 19, 35, 15);
      await controller.evaluateAutomaticSchedules();
      expect(await repo.getActiveSession(), isNull);

      // Simulate app restart (new FocusController reading persisted dismissed store)
      final restarted = createController();
      addTearDown(restarted.dispose);
      await restarted.evaluateAutomaticSchedules();
      expect(await repo.getActiveSession(), isNull);

      // Next Monday (2026-12-14 19:10) -> valid new occurrence MUST activate!
      fakeNow = DateTime(2026, 12, 14, 19, 10);
      await restarted.evaluateAutomaticSchedules();
      final nextActive = await repo.getActiveSession();
      expect(nextActive, isNotNull);
      expect(nextActive?.scheduleId, schedule.id);
    });

    test(
        'weekly 1-day schedule rolls over to offset=7 on guided mode and recovers overnight end after midnight',
        () async {
      // Guided/iOS mode where Dart schedules focus notifications across past & future dates
      bridge.capabilities = const FocusPlatformCapabilities(
        supportsSystemAppBlocking: false,
        supportsInstalledAppsQuery: false,
        hasUsageAccessPermission: false,
        hasOverlayPermission: false,
        hasExactAlarmPermission: true,
        platformMode: 'ios_guided',
      );

      // Historical Monday 2025-01-06 21:05: must remain valid regardless of real DateTime.now()
      fakeNow = DateTime(2025, 1, 6, 21, 5);
      await controller.syncEverything();
      final mondaySched = await controller.createSchedule(
        name: 'Senin Saja',
        daysOfWeek: const {1},
        startMinutes: 19 * 60,
        endMinutes: 21 * 60,
      );

      var startNotifs = notifBackend.scheduled
          .where((n) => n.title == 'Mode Fokus Dimulai')
          .toList();
      expect(startNotifs.length, 1);
      expect(startNotifs.first.scheduledDate.day, 13); // Next Monday Jan 13

      // Future Monday 2027-03-15 21:05 -> rolls over to Monday Mar 22
      await repo.softDeleteSchedule(mondaySched.id);
      notifBackend.scheduled.clear();
      fakeNow = DateTime(2027, 3, 15, 21, 5);
      await controller.createSchedule(
        name: 'Senin Masa Depan',
        daysOfWeek: const {1},
        startMinutes: 19 * 60,
        endMinutes: 21 * 60,
      );
      startNotifs = notifBackend.scheduled
          .where((n) => n.title == 'Mode Fokus Dimulai')
          .toList();
      expect(startNotifs.length, 1);
      expect(startNotifs.first.scheduledDate.day, 22);

      // Overnight Friday 22:00 - Saturday 05:00 synced on Saturday 2025-01-11 01:00
      notifBackend.scheduled.clear();
      fakeNow = DateTime(2025, 1, 11, 1, 0); // Saturday 01:00
      await repo.createSchedule(
        name: 'Fokus Malam',
        daysOfWeek: const {5}, // Friday
        startMinutes: 22 * 60,
        endMinutes: 5 * 60,
      );
      await controller.syncEverything();

      final endNotifs = notifBackend.scheduled
          .where((n) => n.title == 'Sesi Fokus Selesai')
          .toList();
      expect(
        endNotifs.any(
          (n) => n.scheduledDate.day == 11 && n.scheduledDate.hour == 5,
        ),
        isTrue,
      );
    });

    test(
        'Android mode avoids duplicate Dart scheduled focus notifications and respects focusNotificationsEnabled=false',
        () async {
      await controller.syncEverything();
      await controller.createSchedule(
        name: 'Belajar',
        daysOfWeek: const {1, 2, 3},
        startMinutes: 20 * 60,
        endMinutes: 22 * 60,
      );

      // Android native handles schedule pre/start/end alarms -> 0 Dart zonedSchedules!
      expect(notifBackend.scheduled, isEmpty);
      expect(bridge.syncedFocusNotificationsEnabled, isTrue);

      // Turn off focus notifications and switch to guided mode -> still 0 notifications
      focusNotifEnabled = false;
      bridge.capabilities = FocusPlatformCapabilities.fallback;
      await controller.syncEverything();
      expect(bridge.syncedFocusNotificationsEnabled, isFalse);
      expect(notifBackend.scheduled, isEmpty);

      notifBackend.instants.clear();
      await controller.startManualSession(
        duration: const Duration(minutes: 25),
      );
      expect(notifBackend.instants, isEmpty);
    });

    test(
        'missing permissions or rejected FGS does not crash or falsely report active enforcement',
        () async {
      bridge.capabilities = const FocusPlatformCapabilities(
        supportsSystemAppBlocking: true,
        supportsInstalledAppsQuery: true,
        hasUsageAccessPermission: true,
        hasOverlayPermission: false,
        hasExactAlarmPermission: false,
        platformMode: 'android_native',
      );
      await controller.syncEverything();
      await controller.startManualSession(duration: const Duration(minutes: 25));

      expect(controller.state.isEnforcementActive, isFalse);
      expect(controller.state.enforcementError, 'missing_overlay_permission');

      // Now grant permissions, but OS rejects FGS start
      bridge.capabilities = const FocusPlatformCapabilities(
        supportsSystemAppBlocking: true,
        supportsInstalledAppsQuery: true,
        hasUsageAccessPermission: true,
        hasOverlayPermission: true,
        hasExactAlarmPermission: true,
        platformMode: 'android_native',
      );
      bridge.simulateFgsRejected = true;
      await controller.startManualSession(duration: const Duration(minutes: 25));

      expect(controller.state.isEnforcementActive, isFalse);
      expect(controller.state.enforcementError, 'fgs_start_rejected');
    });

    test(
        'per-schedule rules stay isolated from global syncedBlocked/syncedAllowed',
        () async {
      await controller.setAppRule(
        const InstalledAppInfo(
          packageId: 'com.instagram.android',
          appName: 'Instagram',
        ),
        FocusAppRuleType.blocked,
      );
      await controller.setAppRule(
        const InstalledAppInfo(
          packageId: 'com.whatsapp',
          appName: 'WhatsApp',
        ),
        FocusAppRuleType.allowedException,
      );

      await controller.createSchedule(
        name: 'Belajar Khusus',
        daysOfWeek: const {1},
        startMinutes: 19 * 60,
        endMinutes: 21 * 60,
        blockedPackages: const ['com.zhiliaoapp.musically'],
        allowedPackages: const ['com.spotify.music'],
      );

      // Active native session receives merged global + per-schedule rules.
      expect(bridge.lastStartedBlocked, {
        'com.instagram.android',
        'com.zhiliaoapp.musically',
      });
      expect(bridge.lastStartedAllowed, {
        'com.whatsapp',
        'com.spotify.music',
      });

      // Global config sync must remain uncontaminated by per-schedule overrides.
      expect(bridge.syncedBlocked, {'com.instagram.android'});
      expect(bridge.syncedAllowed, {'com.whatsapp'});
    });

    test(
        'deduplicates automatic end notification using native endedByAlarm flag',
        () async {
      // Case 1: Native alarm already ended and notified (endedByAlarm == true).
      await controller.createSchedule(
        name: 'Sesi 1',
        daysOfWeek: const {1},
        startMinutes: 19 * 60,
        endMinutes: 21 * 60,
      );
      notifBackend.instants.clear();
      bridge.nativeState = const NativeFocusState(
        isActive: false,
        endedByAlarm: true,
        blockedAttemptsCount: 3,
      );
      fakeNow = DateTime(2026, 12, 7, 21, 5);
      await controller.evaluateAutomaticSchedules();
      expect(notifBackend.instants, isEmpty);

      // Case 2: Native alarm did NOT end/notify (endedByAlarm == false) -> Dart notifies once.
      fakeNow = DateTime(2026, 12, 14, 19, 30);
      await controller.evaluateAutomaticSchedules();
      expect(await repo.getActiveSession(), isNotNull);

      notifBackend.instants.clear();
      bridge.nativeState = const NativeFocusState(
        isActive: false,
        endedByAlarm: false,
      );
      fakeNow = DateTime(2026, 12, 14, 21, 5);
      await controller.evaluateAutomaticSchedules();
      expect(
        notifBackend.instants
            .where((n) => n.title == 'Sesi Fokus Selesai')
            .length,
        1,
      );
    });

    test(
        'active session recovers enforcement once permissions are granted without duplicate service starts',
        () async {
      bridge.capabilities = const FocusPlatformCapabilities(
        supportsSystemAppBlocking: true,
        supportsInstalledAppsQuery: true,
        hasUsageAccessPermission: true,
        hasOverlayPermission: false,
        hasExactAlarmPermission: true,
        platformMode: 'android_native',
      );
      await controller.syncEverything();
      await controller.startManualSession(duration: const Duration(minutes: 25));

      expect(controller.state.isEnforcementActive, isFalse);
      expect(controller.state.enforcementError, 'missing_overlay_permission');
      expect(bridge.ensureEnforcementCount, 0);

      // User grants Overlay permission in Android Settings & returns to Humint
      bridge.capabilities = const FocusPlatformCapabilities(
        supportsSystemAppBlocking: true,
        supportsInstalledAppsQuery: true,
        hasUsageAccessPermission: true,
        hasOverlayPermission: true,
        hasExactAlarmPermission: true,
        platformMode: 'android_native',
      );
      await controller.syncEverything();

      expect(bridge.ensureEnforcementCount, 1);
      expect(controller.state.isEnforcementActive, isTrue);
      expect(controller.state.enforcementError, isNull);

      // Repeated syncs must NOT call ensureNativeEnforcement again while already enforcing
      await controller.syncEverything();
      await controller.syncEverything();
      expect(bridge.ensureEnforcementCount, 1);

      // Failed recovery surfaces truthful error state
      bridge.nativeState = NativeFocusState(
        isActive: true,
        sessionId: bridge.nativeState.sessionId,
        label: bridge.nativeState.label,
        endEpochMs: bridge.nativeState.endEpochMs,
        isEnforcementActive: false,
      );
      bridge.simulateFgsRejected = true;
      await controller.syncEverything();
      expect(controller.state.isEnforcementActive, isFalse);
      expect(controller.state.enforcementError, 'fgs_start_rejected');
    });

    test(
        'cold-start waits for persisted notification preference and resolves capabilities before scheduling',
        () async {
      final prefsCompleter = Completer<void>();
      final coldController = createController(
        ensurePreferencesReady: () => prefsCompleter.future,
      );
      addTearDown(coldController.dispose);

      // Start with default true before prefs finish loading; persisted value is false.
      focusNotifEnabled = true;
      final syncFuture = coldController.syncEverything();

      // Simulate prefs finishing asynchronously with focusNotificationsEnabled=false.
      await Future<void>.delayed(Duration.zero);
      focusNotifEnabled = false;
      prefsCompleter.complete();
      await syncFuture;

      expect(bridge.syncedFocusNotificationsEnabled, isFalse);

      // Mutations executed before syncEverything() still resolve Android capabilities first
      // so Dart never schedules duplicate focus alarms on Android.
      final freshController = createController();
      addTearDown(freshController.dispose);
      focusNotifEnabled = true;
      notifBackend.scheduled.clear();

      await repo.createSchedule(
        name: 'Pagi',
        daysOfWeek: const {2},
        startMinutes: 8 * 60,
        endMinutes: 9 * 60,
      );
      await freshController.setAppRule(
        const InstalledAppInfo(
          packageId: 'com.instagram.android',
          appName: 'Instagram',
        ),
        FocusAppRuleType.blocked,
      );
      await freshController.startManualSession(
        duration: const Duration(minutes: 25),
      );

      expect(freshController.state.capabilities.supportsSystemAppBlocking, isTrue);
      expect(notifBackend.scheduled, isEmpty);
    });

    test(
        'toggling, deleting/restoring, and editing active schedules stay consistent without false dismissal',
        () async {
      await controller.syncEverything();
      // Monday 19:30 -> inside 19:00-21:00 window
      final schedule = await controller.createSchedule(
        name: 'Belajar Senin',
        daysOfWeek: const {1},
        startMinutes: 19 * 60,
        endMinutes: 21 * 60,
      );
      expect(await repo.getActiveSession(), isNotNull);

      // Disable and immediately re-enable -> MUST reactivate today's occurrence
      await controller.toggleSchedule(schedule.id, false);
      expect(await repo.getActiveSession(), isNull);
      expect(dismissedStore.keys, isEmpty);

      await controller.toggleSchedule(schedule.id, true);
      expect(await repo.getActiveSession(), isNotNull);

      // Delete and undo restore -> MUST reactivate today's occurrence
      await controller.deleteSchedule(schedule.id);
      expect(await repo.getActiveSession(), isNull);
      expect(dismissedStore.keys, isEmpty);

      await controller.restoreSchedule(schedule.id);
      expect(await repo.getActiveSession(), isNotNull);

      // Edit active schedule end time from 21:00 -> 22:00
      final extended = schedule.copyWith(endMinutes: 22 * 60);
      await controller.updateSchedule(extended);
      final updatedSession = await repo.getActiveSession();
      expect(updatedSession, isNotNull);
      expect(
        updatedSession!.plannedEndAt.toUtc(),
        DateTime(2026, 12, 7, 22, 0).toUtc(),
      );
      expect(bridge.updateNativeCount, 1);
      expect(
        bridge.lastUpdatedEndAtUtc,
        DateTime(2026, 12, 7, 22, 0).toUtc(),
      );

      // Edit active schedule start time into the future (20:00-22:00 at 19:30) -> stops active session
      final movedFuture = extended.copyWith(startMinutes: 20 * 60);
      await controller.updateSchedule(movedFuture);
      expect(await repo.getActiveSession(), isNull);
    });
  });
}
