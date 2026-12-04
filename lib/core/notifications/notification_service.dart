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

  fln.AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          fln.AndroidFlutterLocalNotificationsPlugin>();

  fln.IOSFlutterLocalNotificationsPlugin? get _ios =>
      _plugin.resolvePlatformSpecificImplementation<
          fln.IOSFlutterLocalNotificationsPlugin>();

  @override
  Future<void> initialize({
    required void Function(String? payload) onTap,
  }) async {
    const androidSettings =
        fln.AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = fln.DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const settings = fln.InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (response) {
        onTap(response.payload);
      },
    );

    const channel = fln.AndroidNotificationChannel(
      channelId,
      channelName,
      description: channelDescription,
      importance: fln.Importance.high,
    );
    await _android?.createNotificationChannel(channel);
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

  @override
  Future<void> zonedSchedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required bool exact,
    required String payload,
  }) async {
    const details = fln.NotificationDetails(
      android: fln.AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: fln.Importance.high,
        priority: fln.Priority.high,
        color: AppColors.ember,
      ),
      iOS: fln.DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        presentBanner: true,
        presentList: true,
      ),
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
/// - Deep-link payload extraction (`humint://task/{id}`)
class NotificationService implements NotificationScheduler {
  NotificationService._({NotificationBackend? backend})
      : _backend = backend ?? FlutterNotificationBackend();

  /// Testable constructor allowing injection of a fake/mock [NotificationBackend].
  @visibleForTesting
  NotificationService.forTesting(NotificationBackend backend)
      : _backend = backend;

  static final NotificationService instance = NotificationService._();

  final NotificationBackend _backend;

  bool _initialized = false;
  bool _timezonesLoaded = false;
  bool _exactPermissionPrompted = false;
  String? _currentTimezoneName;
  void Function(String taskId)? _onTaskTap;

  String? get currentTimezoneName => _currentTimezoneName;

  /// Deterministic, collision-resistant positive 31-bit notification ID
  /// mapped from a task UUID string using FNV-1a.
  static int notificationIdForTaskId(String taskId) {
    var hash = 0x811C9DC5;
    for (var i = 0; i < taskId.length; i++) {
      hash ^= taskId.codeUnitAt(i);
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

  /// Extracts a task ID from notification payload (`humint://task/{id}` or `/task/{id}` or raw ID).
  static String? extractTaskIdFromPayload(String? payload) {
    if (payload == null) return null;
    final trimmed = payload.trim();
    if (trimmed.isEmpty) return null;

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
  }) async {
    if (onTaskTap != null) {
      _onTaskTap = onTaskTap;
    }
    if (_initialized) return;

    await _syncLocalTimezone();

    try {
      await _backend.initialize(
        onTap: (payload) {
          final taskId = extractTaskIdFromPayload(payload);
          if (taskId != null) {
            _onTaskTap?.call(taskId);
          }
        },
      );
      _initialized = true;
    } on MissingPluginException {
      // Safe no-op in non-Android test environments without channel mocks.
    } catch (e) {
      debugPrint('NotificationService initialize skipped: $e');
    }
  }

  void setOnTaskTap(void Function(String taskId) callback) {
    _onTaskTap = callback;
  }

  /// Returns the task ID if the app was cold-launched by tapping a notification.
  Future<String?> getLaunchTaskId() async {
    try {
      final payload = await _backend.getLaunchPayload();
      return extractTaskIdFromPayload(payload);
    } catch (_) {
      return null;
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

  @override
  Future<void> scheduleForTask(Task task, {String? subjectName}) async {
    if (kIsWeb) return;

    if (task.isDone || task.isDeleted) {
      await cancelForTask(task.notificationId);
      return;
    }

    final triggerLocal = computeTriggerTime(
      task.dueAt,
      task.reminderOffsetMinutes,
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

    try {
      final canExact = await _backend.canScheduleExactNotifications();
      try {
        await _backend.zonedSchedule(
          id: task.notificationId,
          title: title,
          body: body,
          scheduledDate: scheduledDate,
          exact: canExact,
          payload: payload,
        );
      } on PlatformException {
        // Fallback to inexact alarm if exact scheduling is denied at OS level.
        if (canExact) {
          await _backend.zonedSchedule(
            id: task.notificationId,
            title: title,
            body: body,
            scheduledDate: scheduledDate,
            exact: false,
            payload: payload,
          );
        } else {
          rethrow;
        }
      }
    } on MissingPluginException {
      // Safe no-op in widget/unit test environments without plugin channels.
    } catch (e) {
      debugPrint('Failed to schedule notification for ${task.id}: $e');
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
}

/// Riverpod provider for [NotificationService] / [NotificationScheduler].
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService.instance;
});
