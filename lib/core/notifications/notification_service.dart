import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    as fln;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/utils/human_time.dart';
import 'package:humint/features/tasks/domain/task.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Status summary of OS-level notification and exact-alarm permissions.
@immutable
class NotificationPermissionStatus {
  const NotificationPermissionStatus({
    required this.notificationsEnabled,
    required this.exactAlarmsAllowed,
  });

  final bool notificationsEnabled;
  final bool exactAlarmsAllowed;
}

/// Abstract contract for task notification scheduling and cancellation.
/// Allows [LocalTaskRepository] and tests to interact cleanly without
/// binding directly to native platform channels.
abstract class NotificationScheduler {
  Future<void> scheduleForTask(Task task, {String? subjectName});

  Future<void> cancelForTask(int notificationId);

  Future<void> reschedulePendingTasks(
    List<Task> pendingTasks, {
    Map<String, String> subjectNames = const {},
  });
}

/// Low-level platform adapter around [fln.FlutterLocalNotificationsPlugin]
/// so [NotificationService] can be unit-tested with mock backends.
abstract class NotificationBackend {
  Future<void> initialize({
    required void Function(String? payload) onTap,
    void Function(String? payload, String actionId)? onAction,
  });

  Future<String?> getLaunchPayload();

  Future<bool> areNotificationsEnabled();

  Future<bool> requestNotificationsPermission();

  Future<bool> canScheduleExactNotifications();

  Future<bool> requestExactAlarmsPermission();

  Future<void> zonedSchedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required bool exact,
    required String payload,
    bool isFocusChannel = false,
    bool includeTaskActions = false,
  });

  Future<void> showInstant({
    required int id,
    required String title,
    required String body,
    required String payload,
    bool isFocusChannel = false,
  });

  Future<void> cancel(int id);

  Future<void> cancelAll();

  Future<String> getLocalTimezoneName();
}

/// Real Android/iOS Flutter plugin implementation of [NotificationBackend].
class FlutterNotificationBackend implements NotificationBackend {
  FlutterNotificationBackend([fln.FlutterLocalNotificationsPlugin? plugin])
      : _plugin = plugin ?? fln.FlutterLocalNotificationsPlugin();

  final fln.FlutterLocalNotificationsPlugin _plugin;

  static const String channelId = 'humint_reminders';
  static const String channelName = 'Pengingat deadline';
  static const String channelDescription =
      'Notifikasi pengingat tugas yang akan segera tenggat';

  static const String focusChannelId = 'humint_focus';
  static const String focusChannelName = 'Mode Fokus';
  static const String focusChannelDescription =
      'Notifikasi jadwal, pengingat, dan status sesi fokus';

  static const String taskCategoryId = 'humint_task_reminder';
  static const String actionMarkDone = 'mark_done';
  static const String actionSnooze15m = 'snooze_15m';

  fln.AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          fln.AndroidFlutterLocalNotificationsPlugin>();

  fln.IOSFlutterLocalNotificationsPlugin? get _ios =>
      _plugin.resolvePlatformSpecificImplementation<
          fln.IOSFlutterLocalNotificationsPlugin>();

  @override
  Future<void> initialize({
    required void Function(String? payload) onTap,
    void Function(String? payload, String actionId)? onAction,
  }) async {
    const androidSettings =
        fln.AndroidInitializationSettings('@mipmap/ic_launcher');
    final darwinSettings = fln.DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      notificationCategories: [
        fln.DarwinNotificationCategory(
          taskCategoryId,
          actions: [
            fln.DarwinNotificationAction.plain(
              actionMarkDone,
              'Tandai selesai',
            ),
            fln.DarwinNotificationAction.plain(
              actionSnooze15m,
              'Tunda 15 mnt',
            ),
          ],
        ),
      ],
    );
    final settings = fln.InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (response) {
        final actionId = response.actionId;
        if (actionId != null && actionId.isNotEmpty) {
          onAction?.call(response.payload, actionId);
        } else {
          onTap(response.payload);
        }
      },
    );

    const reminderChannel = fln.AndroidNotificationChannel(
      channelId,
      channelName,
      description: channelDescription,
      importance: fln.Importance.high,
    );
    await _android?.createNotificationChannel(reminderChannel);

    const focusChannel = fln.AndroidNotificationChannel(
      focusChannelId,
      focusChannelName,
      description: focusChannelDescription,
      importance: fln.Importance.high,
    );
    await _android?.createNotificationChannel(focusChannel);
  }

  @override
  Future<String?> getLaunchPayload() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details != null && details.didNotificationLaunchApp) {
      return details.notificationResponse?.payload;
    }
    return null;
  }

  @override
  Future<bool> areNotificationsEnabled() async {
    final android = _android;
    if (android != null) {
      return (await android.areNotificationsEnabled()) ?? true;
    }
    final ios = _ios;
    if (ios != null) {
      final permissions = await ios.checkPermissions();
      return permissions?.isEnabled ?? false;
    }
    return true;
  }

  @override
  Future<bool> requestNotificationsPermission() async {
    final android = _android;
    if (android != null) {
      return (await android.requestNotificationsPermission()) ?? true;
    }
    final ios = _ios;
    if (ios != null) {
      return (await ios.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          )) ??
          false;
    }
    return true;
  }

  @override
  Future<bool> canScheduleExactNotifications() async {
    final android = _android;
    if (android != null) {
      return (await android.canScheduleExactNotifications()) ?? false;
    }
    return true;
  }

  @override
  Future<bool> requestExactAlarmsPermission() async {
    final android = _android;
    if (android != null) {
      return (await android.requestExactAlarmsPermission()) ?? false;
    }
    return true;
  }

  fln.NotificationDetails _buildDetails({
    required bool isFocusChannel,
    required bool includeTaskActions,
  }) {
    final androidActions = includeTaskActions
        ? const <fln.AndroidNotificationAction>[
            fln.AndroidNotificationAction(
              actionMarkDone,
              'Tandai selesai',
              showsUserInterface: true,
              cancelNotification: true,
            ),
            fln.AndroidNotificationAction(
              actionSnooze15m,
              'Tunda 15 mnt',
              showsUserInterface: true,
              cancelNotification: true,
            ),
          ]
        : null;

    return fln.NotificationDetails(
      android: fln.AndroidNotificationDetails(
        isFocusChannel ? focusChannelId : channelId,
        isFocusChannel ? focusChannelName : channelName,
        channelDescription:
            isFocusChannel ? focusChannelDescription : channelDescription,
        importance: fln.Importance.high,
        priority: fln.Priority.high,
        color: AppColors.ember,
        actions: androidActions,
      ),
      iOS: fln.DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        presentBanner: true,
        presentList: true,
        categoryIdentifier: includeTaskActions ? taskCategoryId : null,
      ),
    );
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
    final details = _buildDetails(
      isFocusChannel: isFocusChannel,
      includeTaskActions: includeTaskActions,
    );

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduledDate,
      details,
      androidScheduleMode: exact
          ? fln.AndroidScheduleMode.exactAllowWhileIdle
          : fln.AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          fln.UILocalNotificationDateInterpretation.absoluteTime,
      payload: payload,
    );
  }

  @override
  Future<void> showInstant({
    required int id,
    required String title,
    required String body,
    required String payload,
    bool isFocusChannel = false,
  }) async {
    final details = _buildDetails(
      isFocusChannel: isFocusChannel,
      includeTaskActions: false,
    );
    await _plugin.show(id, title, body, details, payload: payload);
  }

  @override
  Future<void> cancel(int id) async {
    await _plugin.cancel(id);
  }

  @override
  Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }

  @override
  Future<String> getLocalTimezoneName() async {
    return FlutterTimezone.getLocalTimezone();
  }
}

/// Central notification service for Humint.
///
/// Handles:
/// - Lazy timezone & notification channel initialization
/// - Contextual Android 13+ notification & Android 14+ exact alarm permissions
/// - Exact alarm scheduling with automatic inexact fallback
/// - Reboot / timezone-change rescheduling
/// - Deep-link payload extraction (`humint://task/{id}` & `humint://focus`)
/// - Task reminder actions (mark done / snooze 15m)
/// - Focus Mode pre-start, start, and completion notifications
class NotificationService implements NotificationScheduler {
  NotificationService._({
    NotificationBackend? backend,
    DateTime Function()? nowProvider,
  })  : _backend = backend ?? FlutterNotificationBackend(),
        _now = nowProvider ?? DateTime.now;

  /// Testable constructor allowing injection of a fake/mock [NotificationBackend].
  @visibleForTesting
  NotificationService.forTesting(
    NotificationBackend backend, {
    DateTime Function()? nowProvider,
  })  : _backend = backend,
        _now = nowProvider ?? DateTime.now;

  static final NotificationService instance = NotificationService._();

  final NotificationBackend _backend;
  final DateTime Function() _now;

  bool _initialized = false;
  bool _timezonesLoaded = false;
  bool _exactPermissionPrompted = false;
  bool remindersEnabled = true;
  bool focusNotificationsEnabled = true;
  String? _currentTimezoneName;
  void Function(String taskId)? _onTaskTap;
  VoidCallback? _onFocusTap;
  Future<void> Function(String taskId, String actionId)? _onTaskAction;

  String? get currentTimezoneName => _currentTimezoneName;

  /// Deterministic, collision-resistant positive 31-bit notification ID
  /// mapped from a task UUID string using FNV-1a.
  static int notificationIdForTaskId(String taskId) {
    return _fnv1a31(taskId);
  }

  /// Deterministic positive 31-bit notification ID for focus schedule events.
  static int notificationIdForFocusEvent(
    String scheduleId,
    int weekday,
    String kind,
  ) {
    return _fnv1a31('focus:$scheduleId:$weekday:$kind');
  }

  static int _fnv1a31(String input) {
    var hash = 0x811C9DC5;
    for (var i = 0; i < input.length; i++) {
      hash ^= input.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0x7FFFFFFF;
    }
    return hash == 0 ? 1 : hash;
  }

  /// Compute local trigger [DateTime] from UTC/local [dueAt] and [offsetMinutes].
  /// Returns `null` if there is no deadline, no reminder, or the trigger time
  /// has already passed relative to [now].
  static DateTime? computeTriggerTime(
    DateTime? dueAt,
    int? offsetMinutes, {
    DateTime? now,
  }) {
    if (dueAt == null || offsetMinutes == null || offsetMinutes < 0) {
      return null;
    }
    final localNow = (now ?? DateTime.now()).toLocal();
    final trigger = dueAt.toLocal().subtract(Duration(minutes: offsetMinutes));
    if (!trigger.isAfter(localNow)) {
      return null;
    }
    return trigger;
  }

  /// Deep-link payload encoding for task notifications.
  static String buildPayload(String taskId) => 'humint://task/$taskId';

  /// Deep-link payload encoding for focus notifications.
  static String buildFocusPayload([String? scheduleId]) {
    if (scheduleId == null || scheduleId.trim().isEmpty) {
      return 'humint://focus';
    }
    return 'humint://focus/${scheduleId.trim()}';
  }

  /// Returns `true` if [payload] targets the Mode Fokus screen.
  static bool isFocusPayload(String? payload) {
    if (payload == null) return false;
    final trimmed = payload.trim();
    if (trimmed == '/focus' || trimmed == 'focus') return true;
    final uri = Uri.tryParse(trimmed);
    return uri != null && uri.scheme == 'humint' && uri.host == 'focus';
  }

  /// Extracts an optional focus schedule ID from `humint://focus/{id}`.
  static String? extractFocusScheduleIdFromPayload(String? payload) {
    if (!isFocusPayload(payload)) return null;
    final uri = Uri.tryParse(payload!.trim());
    if (uri != null && uri.pathSegments.isNotEmpty) {
      final id = uri.pathSegments.first.trim();
      return id.isEmpty ? null : id;
    }
    return null;
  }

  /// Extracts a task ID from notification payload (`humint://task/{id}` or `/task/{id}` or raw ID).
  static String? extractTaskIdFromPayload(String? payload) {
    if (payload == null) return null;
    final trimmed = payload.trim();
    if (trimmed.isEmpty || isFocusPayload(trimmed)) return null;

    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.scheme == 'humint' && uri.host == 'task') {
      return uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
    }
    if (trimmed.startsWith('/task/')) {
      final id = trimmed.substring('/task/'.length);
      return id.isNotEmpty ? id : null;
    }
    if (!trimmed.contains('/') && !trimmed.contains(':')) {
      return trimmed;
    }
    return null;
  }

  /// Human-readable Indonesian description for full task detail view.
  static String formatReminderOffset(int? minutes) {
    if (minutes == null) return 'Tidak ada pengingat';
    if (minutes == 60) return '1 jam sebelum tenggat';
    if (minutes == 180) return '3 jam sebelum tenggat';
    if (minutes == 1440) return '1 hari sebelum tenggat';
    if (minutes >= 1440 && minutes % 1440 == 0) {
      return '${minutes ~/ 1440} hari sebelum tenggat';
    }
    if (minutes >= 60 && minutes % 60 == 0) {
      return '${minutes ~/ 60} jam sebelum tenggat';
    }
    return '$minutes menit sebelum tenggat';
  }

  /// Compact Indonesian label for chips in Add/Edit sheet.
  static String formatShortOffset(int minutes) {
    if (minutes == 60) return '1 jam sblm';
    if (minutes == 180) return '3 jam sblm';
    if (minutes == 1440) return '1 hari sblm';
    if (minutes >= 1440 && minutes % 1440 == 0) {
      return '${minutes ~/ 1440} hari sblm';
    }
    if (minutes >= 60 && minutes % 60 == 0) {
      return '${minutes ~/ 60} jam sblm';
    }
    return '$minutes mnt sblm';
  }

  void _ensureTimezonesLoaded() {
    if (!_timezonesLoaded) {
      tzdata.initializeTimeZones();
      _timezonesLoaded = true;
    }
  }

  Future<void> _syncLocalTimezone() async {
    _ensureTimezonesLoaded();
    try {
      final name = await _backend.getLocalTimezoneName();
      tz.setLocalLocation(_resolveLocation(name));
      _currentTimezoneName = name;
    } catch (_) {
      tz.setLocalLocation(_resolveLocation('Asia/Jakarta'));
      _currentTimezoneName ??= 'Asia/Jakarta';
    }
  }

  tz.Location _resolveLocation(String name) {
    try {
      return tz.getLocation(name);
    } catch (_) {
      try {
        return tz.getLocation('Asia/Jakarta');
      } catch (_) {
        return tz.UTC;
      }
    }
  }

  /// Initialize local notifications & timezone data. Does NOT request runtime
  /// permissions on app launch (per DECISIONS.md).
  Future<void> initialize({
    void Function(String taskId)? onTaskTap,
    VoidCallback? onFocusTap,
    Future<void> Function(String taskId, String actionId)? onTaskAction,
  }) async {
    if (onTaskTap != null) {
      _onTaskTap = onTaskTap;
    }
    if (onFocusTap != null) {
      _onFocusTap = onFocusTap;
    }
    if (onTaskAction != null) {
      _onTaskAction = onTaskAction;
    }
    if (_initialized) return;

    await _syncLocalTimezone();

    try {
      await _backend.initialize(
        onTap: _handlePayloadTap,
        onAction: (payload, actionId) {
          final taskId = extractTaskIdFromPayload(payload);
          if (taskId != null && _onTaskAction != null) {
            unawaited(_onTaskAction!.call(taskId, actionId));
            return;
          }
          _handlePayloadTap(payload);
        },
      );
      _initialized = true;
    } on MissingPluginException {
      // Safe no-op in non-Android test environments without channel mocks.
    } catch (e) {
      debugPrint('NotificationService initialize skipped: $e');
    }
  }

  void _handlePayloadTap(String? payload) {
    if (isFocusPayload(payload)) {
      _onFocusTap?.call();
      return;
    }
    final taskId = extractTaskIdFromPayload(payload);
    if (taskId != null) {
      _onTaskTap?.call(taskId);
    }
  }

  void setOnTaskTap(void Function(String taskId) callback) {
    _onTaskTap = callback;
  }

  void setOnFocusTap(VoidCallback callback) {
    _onFocusTap = callback;
  }

  void setOnTaskAction(
    Future<void> Function(String taskId, String actionId) callback,
  ) {
    _onTaskAction = callback;
  }

  /// Returns raw notification launch payload if app was cold-launched by a notification.
  Future<String?> getLaunchPayload() async {
    try {
      return await _backend.getLaunchPayload();
    } catch (_) {
      return null;
    }
  }

  /// Returns the task ID if the app was cold-launched by tapping a notification.
  Future<String?> getLaunchTaskId() async {
    final payload = await getLaunchPayload();
    return extractTaskIdFromPayload(payload);
  }

  /// Checks current OS-level notification and exact-alarm permissions without prompting.
  Future<NotificationPermissionStatus> getPermissionStatus() async {
    if (kIsWeb) {
      return const NotificationPermissionStatus(
        notificationsEnabled: false,
        exactAlarmsAllowed: false,
      );
    }
    try {
      final enabled = await _backend.areNotificationsEnabled();
      final exact = await _backend.canScheduleExactNotifications();
      return NotificationPermissionStatus(
        notificationsEnabled: enabled,
        exactAlarmsAllowed: exact,
      );
    } on MissingPluginException {
      return const NotificationPermissionStatus(
        notificationsEnabled: true,
        exactAlarmsAllowed: true,
      );
    } catch (_) {
      return const NotificationPermissionStatus(
        notificationsEnabled: false,
        exactAlarmsAllowed: false,
      );
    }
  }

  /// Contextual permission request invoked only when the user selects a reminder
  /// or requests notifications from settings. Never invoked on app launch.
  Future<bool> requestPermissionsContextually() async {
    if (!_initialized) {
      await initialize();
    }
    try {
      var enabled = await _backend.areNotificationsEnabled();
      if (!enabled) {
        enabled = await _backend.requestNotificationsPermission();
      }
      if (enabled && !_exactPermissionPrompted) {
        final canExact = await _backend.canScheduleExactNotifications();
        if (!canExact) {
          _exactPermissionPrompted = true;
          await _backend.requestExactAlarmsPermission();
        }
      }
      return enabled;
    } on MissingPluginException {
      return true;
    } catch (e) {
      debugPrint('Contextual notification permission request failed: $e');
      return false;
    }
  }

  Future<void> _zonedScheduleWithFallback({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required String payload,
    bool isFocusChannel = false,
    bool includeTaskActions = false,
  }) async {
    try {
      final canExact = await _backend.canScheduleExactNotifications();
      try {
        await _backend.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: scheduledDate,
          exact: canExact,
          payload: payload,
          isFocusChannel: isFocusChannel,
          includeTaskActions: includeTaskActions,
        );
      } on PlatformException {
        // Fallback to inexact alarm if exact scheduling is denied at OS level.
        if (canExact) {
          await _backend.zonedSchedule(
            id: id,
            title: title,
            body: body,
            scheduledDate: scheduledDate,
            exact: false,
            payload: payload,
            isFocusChannel: isFocusChannel,
            includeTaskActions: includeTaskActions,
          );
        } else {
          rethrow;
        }
      }
    } on MissingPluginException {
      // Safe no-op in widget/unit test environments without plugin channels.
    } catch (e) {
      debugPrint('Failed to schedule notification $id: $e');
    }
  }

  @override
  Future<void> scheduleForTask(Task task, {String? subjectName}) async {
    if (kIsWeb) return;

    if (!remindersEnabled || task.isDone || task.isDeleted) {
      await cancelForTask(task.notificationId);
      return;
    }

    final triggerLocal = computeTriggerTime(
      task.dueAt,
      task.reminderOffsetMinutes,
      now: _now(),
    );
    if (triggerLocal == null) {
      await cancelForTask(task.notificationId);
      return;
    }

    if (!_initialized) {
      await initialize();
    }

    final scheduledDate = tz.TZDateTime.from(triggerLocal, tz.local);
    final title = (subjectName != null && subjectName.trim().isNotEmpty)
        ? 'Pengingat • $subjectName'
        : 'Pengingat Tugas';
    final dueLabel = HumanTime.format(task.dueAt!);
    final body = '${task.title} — $dueLabel';
    final payload = buildPayload(task.id);

    await _zonedScheduleWithFallback(
      id: task.notificationId,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      payload: payload,
      isFocusChannel: false,
      includeTaskActions: true,
    );
  }

  /// Snoozes a task reminder by [duration] from now (defaults to 15 minutes).
  Future<void> snoozeTask(
    Task task, {
    Duration duration = const Duration(minutes: 15),
    String? subjectName,
    DateTime? now,
  }) async {
    if (kIsWeb || !remindersEnabled || task.isDone || task.isDeleted) return;
    if (!_initialized) {
      await initialize();
    }

    final triggerLocal = (now ?? _now()).toLocal().add(duration);
    final scheduledDate = tz.TZDateTime.from(triggerLocal, tz.local);
    final title = (subjectName != null && subjectName.trim().isNotEmpty)
        ? 'Ditunda • $subjectName'
        : 'Pengingat Ditunda';
    final body = task.dueAt != null
        ? '${task.title} — ${HumanTime.format(task.dueAt!)}'
        : task.title;

    await _zonedScheduleWithFallback(
      id: task.notificationId,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      payload: buildPayload(task.id),
      isFocusChannel: false,
      includeTaskActions: true,
    );
  }

  /// Sends an immediate test notification so users can verify OS notification delivery.
  Future<void> sendTestNotification() async {
    if (kIsWeb) return;
    if (!_initialized) {
      await initialize();
    }
    try {
      await _backend.showInstant(
        id: 900001,
        title: 'Pengingat Humint Aktif',
        body: 'Notifikasi tugas dan Mode Fokus siap berjalan di perangkat ini.',
        payload: buildFocusPayload(),
        isFocusChannel: false,
      );
    } on MissingPluginException {
      // Safe no-op in tests.
    } catch (e) {
      debugPrint('Failed to send test notification: $e');
    }
  }

  @override
  Future<void> cancelForTask(int notificationId) async {
    if (kIsWeb) return;
    try {
      await _backend.cancel(notificationId);
    } on MissingPluginException {
      // Safe no-op in widget/unit test environments.
    } catch (e) {
      debugPrint('Failed to cancel notification $notificationId: $e');
    }
  }

  /// Cancels all scheduled reminders for [tasks].
  Future<void> cancelAllTaskReminders(List<Task> tasks) async {
    for (final task in tasks) {
      await cancelForTask(task.notificationId);
    }
  }

  @override
  Future<void> reschedulePendingTasks(
    List<Task> pendingTasks, {
    Map<String, String> subjectNames = const {},
  }) async {
    if (kIsWeb) return;
    if (!_initialized) {
      await initialize();
    }

    for (final task in pendingTasks) {
      final subjectName =
          task.subjectId != null ? subjectNames[task.subjectId!] : null;
      await scheduleForTask(task, subjectName: subjectName);
    }
  }

  /// Checks whether device timezone changed (e.g. WIB -> WITA -> WIT).
  /// When changed, updates local timezone and reschedules all [pendingTasks].
  /// Returns `true` if a timezone change triggered rescheduling.
  Future<bool> checkTimezoneAndReschedule(
    List<Task> pendingTasks, {
    Map<String, String> subjectNames = const {},
  }) async {
    if (kIsWeb) return false;
    _ensureTimezonesLoaded();

    String detected;
    try {
      detected = await _backend.getLocalTimezoneName();
    } catch (_) {
      return false;
    }

    if (_currentTimezoneName != null && _currentTimezoneName == detected) {
      return false;
    }

    tz.setLocalLocation(_resolveLocation(detected));
    _currentTimezoneName = detected;

    await reschedulePendingTasks(pendingTasks, subjectNames: subjectNames);
    return true;
  }

  // ── Focus Mode Notifications ─────────────────────────────────────────────

  tz.TZDateTime _wallClockTzDateTime(DateTime triggerLocal) {
    final local = triggerLocal.isUtc ? triggerLocal.toLocal() : triggerLocal;
    return tz.TZDateTime(
      tz.local,
      local.year,
      local.month,
      local.day,
      local.hour,
      local.minute,
      local.second,
    );
  }

  /// Schedules a pre-start reminder before a focus schedule begins.
  Future<void> scheduleFocusPreStart({
    required String scheduleId,
    required String scheduleName,
    required int weekday,
    required DateTime triggerLocal,
    required int minutesBefore,
    DateTime? now,
  }) async {
    if (kIsWeb || !focusNotificationsEnabled) return;
    if (!triggerLocal.isAfter(now ?? _now())) return;
    if (!_initialized) await initialize();

    final id = notificationIdForFocusEvent(scheduleId, weekday, 'pre_start');
    await _zonedScheduleWithFallback(
      id: id,
      title: 'Mode Fokus Sebentar Lagi',
      body: '$scheduleName dimulai dalam $minutesBefore menit.',
      scheduledDate: _wallClockTzDateTime(triggerLocal),
      payload: buildFocusPayload(scheduleId),
      isFocusChannel: true,
    );
  }

  /// Schedules a notification when a focus schedule starts.
  Future<void> scheduleFocusStart({
    required String scheduleId,
    required String scheduleName,
    required int weekday,
    required DateTime triggerLocal,
    DateTime? now,
  }) async {
    if (kIsWeb || !focusNotificationsEnabled) return;
    if (!triggerLocal.isAfter(now ?? _now())) return;
    if (!_initialized) await initialize();

    final id = notificationIdForFocusEvent(scheduleId, weekday, 'start');
    await _zonedScheduleWithFallback(
      id: id,
      title: 'Mode Fokus Dimulai',
      body: '$scheduleName aktif. Aplikasi pengganggu diblokir.',
      scheduledDate: _wallClockTzDateTime(triggerLocal),
      payload: buildFocusPayload(scheduleId),
      isFocusChannel: true,
    );
  }

  /// Schedules a notification when a focus schedule finishes.
  Future<void> scheduleFocusEnd({
    required String scheduleId,
    required String scheduleName,
    required int weekday,
    required DateTime triggerLocal,
    DateTime? now,
  }) async {
    if (kIsWeb || !focusNotificationsEnabled) return;
    if (!triggerLocal.isAfter(now ?? _now())) return;
    if (!_initialized) await initialize();

    final id = notificationIdForFocusEvent(scheduleId, weekday, 'end');
    await _zonedScheduleWithFallback(
      id: id,
      title: 'Sesi Fokus Selesai',
      body: '$scheduleName berakhir. Bagus! Aplikasi dibuka kembali.',
      scheduledDate: _wallClockTzDateTime(triggerLocal),
      payload: buildFocusPayload(scheduleId),
      isFocusChannel: true,
    );
  }

  /// Shows an immediate notification when a focus session begins.
  Future<void> showFocusSessionStarted({
    required String label,
    required int durationMinutes,
  }) async {
    if (kIsWeb || !focusNotificationsEnabled) return;
    if (!_initialized) await initialize();
    try {
      await _backend.showInstant(
        id: 900101,
        title: 'Mode Fokus Aktif',
        body: '$label berjalan selama $durationMinutes menit.',
        payload: buildFocusPayload(),
        isFocusChannel: true,
      );
    } on MissingPluginException {
      // Safe no-op in tests.
    } catch (e) {
      debugPrint('Failed to show focus start notification: $e');
    }
  }

  /// Shows an immediate notification when a focus session finishes.
  Future<void> showFocusSessionEnded({
    required String label,
    int blockedAttempts = 0,
  }) async {
    if (kIsWeb || !focusNotificationsEnabled) return;
    if (!_initialized) await initialize();
    final body = blockedAttempts > 0
        ? '$label selesai • $blockedAttempts gangguan berhasil dicegah.'
        : '$label selesai. Hebat, terus pertahankan!';
    try {
      await _backend.showInstant(
        id: 900102,
        title: 'Sesi Fokus Selesai',
        body: body,
        payload: buildFocusPayload(),
        isFocusChannel: true,
      );
    } on MissingPluginException {
      // Safe no-op in tests.
    } catch (e) {
      debugPrint('Failed to show focus end notification: $e');
    }
  }

  /// Cancels all pre-start, start, and end notifications for a focus schedule.
  Future<void> cancelFocusScheduleNotifications(String scheduleId) async {
    if (kIsWeb) return;
    const kinds = ['pre_start', 'start', 'end'];
    for (var weekday = 1; weekday <= 7; weekday++) {
      for (final kind in kinds) {
        await cancelForTask(
          notificationIdForFocusEvent(scheduleId, weekday, kind),
        );
      }
    }
  }
}

/// Riverpod provider for [NotificationService] / [NotificationScheduler].
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService.instance;
});
