import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/database/app_database.dart';
import 'package:humint/core/notifications/notification_service.dart';
import 'package:humint/features/subjects/data/local_subject_repository.dart';
import 'package:humint/features/tasks/data/local_task_repository.dart';
import 'package:humint/features/tasks/domain/task.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class _ScheduledCall {
  _ScheduledCall({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledDate,
    required this.exact,
    required this.payload,
  });

  final int id;
  final String title;
  final String body;
  final tz.TZDateTime scheduledDate;
  final bool exact;
  final String payload;
}

class _FakeNotificationBackend implements NotificationBackend {
  bool notificationsEnabled = true;
  bool exactAllowed = true;
  bool throwPlatformOnExact = false;
  String timezoneName = 'Asia/Jakarta';
  String? launchPayload;

  final List<_ScheduledCall> scheduledCalls = [];
  final List<({int id, String title, String body, String payload, bool isFocusChannel})>
      instantCalls = [];
  final List<int> cancelledIds = [];
  bool initialized = false;
  void Function(String? payload)? _onTap;
  void Function(String? payload, String actionId)? _onAction;

  @override
  Future<void> initialize({
    required void Function(String? payload) onTap,
    void Function(String? payload, String actionId)? onAction,
  }) async {
    initialized = true;
    _onTap = onTap;
    _onAction = onAction;
  }

  void simulateTap(String payload) => _onTap?.call(payload);

  void simulateAction(String payload, String actionId) =>
      _onAction?.call(payload, actionId);

  @override
  Future<String?> getLaunchPayload() async => launchPayload;

  @override
  Future<bool> areNotificationsEnabled() async => notificationsEnabled;

  @override
  Future<bool> requestNotificationsPermission() async => notificationsEnabled;

  @override
  Future<bool> canScheduleExactNotifications() async => exactAllowed;

  @override
  Future<bool> requestExactAlarmsPermission() async => exactAllowed;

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
    if (exact && throwPlatformOnExact) {
      throw PlatformException(code: 'exact_alarms_not_permitted');
    }
    scheduledCalls.add(
      _ScheduledCall(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        exact: exact,
        payload: payload,
      ),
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
    instantCalls.add((
      id: id,
      title: title,
      body: body,
      payload: payload,
      isFocusChannel: isFocusChannel,
    ));
  }

  @override
  Future<void> cancel(int id) async {
    cancelledIds.add(id);
  }

  @override
  Future<void> cancelAll() async {}

  @override
  Future<String> getLocalTimezoneName() async => timezoneName;
}

class _SpyScheduler implements NotificationScheduler {
  final List<Task> scheduled = [];
  final List<int> cancelled = [];

  @override
  Future<void> scheduleForTask(Task task, {String? subjectName}) async {
    scheduled.add(task);
  }

  @override
  Future<void> cancelForTask(int notificationId) async {
    cancelled.add(notificationId);
  }

  @override
  Future<void> reschedulePendingTasks(
    List<Task> pendingTasks, {
    Map<String, String> subjectNames = const {},
  }) async {
    scheduled.addAll(pendingTasks);
  }
}

void main() {
  group('NotificationService Helpers', () {
    test('notificationIdForTaskId produces deterministic positive 31-bit IDs',
        () {
      final id1 = NotificationService.notificationIdForTaskId('task-uuid-1');
      final id2 = NotificationService.notificationIdForTaskId('task-uuid-2');
      final id1Repeat =
          NotificationService.notificationIdForTaskId('task-uuid-1');

      expect(id1, id1Repeat);
      expect(id1, isNot(id2));
      expect(id1, greaterThan(0));
      expect(id1, lessThanOrEqualTo(0x7FFFFFFF));
    });

    test('computeTriggerTime returns null for missing or past reminders', () {
      final now = DateTime(2026, 11, 26, 12, 0);

      expect(
          NotificationService.computeTriggerTime(null, 60, now: now), isNull);
      expect(
        NotificationService.computeTriggerTime(
          now.add(const Duration(hours: 2)),
          null,
          now: now,
        ),
        isNull,
      );
      // 30 min from now with 60 min offset => 30 min ago (past)
      expect(
        NotificationService.computeTriggerTime(
          now.add(const Duration(minutes: 30)),
          60,
          now: now,
        ),
        isNull,
      );
      // 3 hours from now with 60 min offset => 2 hours from now (future)
      final trigger = NotificationService.computeTriggerTime(
        now.add(const Duration(hours: 3)),
        60,
        now: now,
      );
      expect(trigger, DateTime(2026, 11, 26, 14, 0));
    });

    test('extractTaskIdFromPayload parses deep links and raw IDs', () {
      expect(
        NotificationService.extractTaskIdFromPayload('humint://task/abc-123'),
        'abc-123',
      );
      expect(
        NotificationService.extractTaskIdFromPayload('/task/xyz-789'),
        'xyz-789',
      );
      expect(
        NotificationService.extractTaskIdFromPayload('raw-id-456'),
        'raw-id-456',
      );
      expect(NotificationService.extractTaskIdFromPayload(''), isNull);
      expect(NotificationService.extractTaskIdFromPayload(null), isNull);
    });

    test('formats standard and custom reminder offsets in Indonesian', () {
      expect(
        NotificationService.formatReminderOffset(null),
        'Tidak ada pengingat',
      );
      expect(
        NotificationService.formatReminderOffset(60),
        '1 jam sebelum tenggat',
      );
      expect(
        NotificationService.formatReminderOffset(180),
        '3 jam sebelum tenggat',
      );
      expect(
        NotificationService.formatReminderOffset(1440),
        '1 hari sebelum tenggat',
      );
      expect(
        NotificationService.formatReminderOffset(30),
        '30 menit sebelum tenggat',
      );
      expect(
        NotificationService.formatReminderOffset(120),
        '2 jam sebelum tenggat',
      );
      expect(
        NotificationService.formatReminderOffset(2880),
        '2 hari sebelum tenggat',
      );
      expect(NotificationService.formatShortOffset(30), '30 mnt sblm');
      expect(NotificationService.formatShortOffset(120), '2 jam sblm');
    });
  });

  group('NotificationService Scheduling & Timezone', () {
    late _FakeNotificationBackend backend;
    late NotificationService service;

    setUp(() {
      backend = _FakeNotificationBackend();
      service = NotificationService.forTesting(backend);
    });

    Task makeFutureTask({
      String id = 't1',
      int? offset = 60,
      DateTime? completedAt,
    }) {
      final now = DateTime.now().toUtc();
      return Task(
        id: id,
        title: 'Praktikum Basis Data',
        subjectId: 'sub-1',
        dueAt: now.add(const Duration(hours: 4)),
        priority: Priority.urgent,
        completedAt: completedAt,
        reminderOffsetMinutes: offset,
        notificationId: NotificationService.notificationIdForTaskId(id),
        createdAt: now,
        updatedAt: now,
        syncState: 0,
      );
    }

    test('schedules exact alarm when granted and fires deep-link callback',
        () async {
      String? tappedId;
      await service.initialize(onTaskTap: (id) => tappedId = id);

      final task = makeFutureTask();
      await service.scheduleForTask(task, subjectName: 'Pemrograman');

      expect(backend.scheduledCalls.length, 1);
      final call = backend.scheduledCalls.first;
      expect(call.exact, isTrue);
      expect(call.title, 'Pengingat • Pemrograman');
      expect(call.payload, 'humint://task/t1');

      backend.simulateTap(call.payload);
      expect(tappedId, 't1');
    });

    test(
        'falls back to inexact alarm when exact permission is denied or throws',
        () async {
      backend.exactAllowed = false;
      await service.initialize();
      await service.scheduleForTask(makeFutureTask(id: 't-inexact'));
      expect(backend.scheduledCalls.last.exact, isFalse);

      // Now simulate canScheduleExactNotifications returning true, but OS throwing
      backend.exactAllowed = true;
      backend.throwPlatformOnExact = true;
      await service.scheduleForTask(makeFutureTask(id: 't-fallback'));
      expect(backend.scheduledCalls.last.exact, isFalse);
      expect(backend.scheduledCalls.last.payload, 'humint://task/t-fallback');
    });

    test('cancels notification when task is completed or has no reminder',
        () async {
      await service.initialize();
      final doneTask = makeFutureTask(
        id: 't-done',
        completedAt: DateTime.now().toUtc(),
      );
      await service.scheduleForTask(doneTask);

      expect(backend.scheduledCalls, isEmpty);
      expect(backend.cancelledIds, [doneTask.notificationId]);
    });

    test('detects timezone changes and reschedules pending reminders',
        () async {
      await service.initialize();
      expect(service.currentTimezoneName, 'Asia/Jakarta');

      final pending = [makeFutureTask(id: 'tz-task')];

      // Same timezone -> no reschedule
      final unchanged = await service.checkTimezoneAndReschedule(
        pending,
        subjectNames: {'sub-1': 'TKJ'},
      );
      expect(unchanged, isFalse);
      expect(backend.scheduledCalls, isEmpty);

      // Device travels from WIB -> WITA
      backend.timezoneName = 'Asia/Makassar';
      final changed = await service.checkTimezoneAndReschedule(
        pending,
        subjectNames: {'sub-1': 'TKJ'},
      );
      expect(changed, isTrue);
      expect(service.currentTimezoneName, 'Asia/Makassar');
      expect(backend.scheduledCalls.length, 1);
      expect(backend.scheduledCalls.first.title, 'Pengingat • TKJ');
    });

    test('supports focus payloads, task actions, snooze, and remindersEnabled gating',
        () async {
      expect(NotificationService.isFocusPayload('humint://focus'), isTrue);
      expect(
        NotificationService.extractFocusScheduleIdFromPayload(
          'humint://focus/sched-9',
        ),
        'sched-9',
      );
      expect(
        NotificationService.extractTaskIdFromPayload('humint://focus'),
        isNull,
      );

      String? actionTaskId;
      String? actionId;
      bool focusTapped = false;
      await service.initialize(
        onFocusTap: () => focusTapped = true,
        onTaskAction: (tId, aId) async {
          actionTaskId = tId;
          actionId = aId;
        },
      );

      backend.simulateTap('humint://focus');
      expect(focusTapped, isTrue);

      backend.simulateAction('humint://task/t-act', 'mark_done');
      expect(actionTaskId, 't-act');
      expect(actionId, 'mark_done');

      final status = await service.getPermissionStatus();
      expect(status.notificationsEnabled, isTrue);
      expect(status.exactAlarmsAllowed, isTrue);

      await service.snoozeTask(makeFutureTask(id: 't-snooze'));
      expect(backend.scheduledCalls.last.payload, 'humint://task/t-snooze');

      await service.sendTestNotification();
      expect(backend.instantCalls.length, 1);

      // Gating when remindersEnabled is false
      service.remindersEnabled = false;
      final gatedTask = makeFutureTask(id: 't-gated');
      await service.scheduleForTask(gatedTask);
      expect(backend.cancelledIds, contains(gatedTask.notificationId));
    });

    test('schedules and cancels focus pre-start, start, and end events',
        () async {
      await service.initialize();
      final future = DateTime.now().add(const Duration(hours: 1));

      await service.scheduleFocusPreStart(
        scheduleId: 'f1',
        scheduleName: 'Belajar',
        weekday: 1,
        triggerLocal: future,
        minutesBefore: 5,
      );
      await service.scheduleFocusStart(
        scheduleId: 'f1',
        scheduleName: 'Belajar',
        weekday: 1,
        triggerLocal: future.add(const Duration(minutes: 5)),
      );
      await service.scheduleFocusEnd(
        scheduleId: 'f1',
        scheduleName: 'Belajar',
        weekday: 1,
        triggerLocal: future.add(const Duration(hours: 2)),
      );

      expect(backend.scheduledCalls.length, 3);
      await service.cancelFocusScheduleNotifications('f1');
      expect(backend.cancelledIds.length, 21); // 7 weekdays * 3 kinds
    });
  });

  group('LocalTaskRepository Notification Integration', () {
    late AppDatabase db;
    late LocalSubjectRepository subjectRepo;
    late LocalTaskRepository taskRepo;
    late _SpyScheduler spy;

    setUp(() {
      db = AppDatabase.forTestingExecutor(NativeDatabase.memory());
      subjectRepo = LocalSubjectRepository(db);
      spy = _SpyScheduler();
      taskRepo = LocalTaskRepository(db, scheduler: spy);
    });

    tearDown(() async {
      await db.close();
    });

    test(
        'schedules on create, cancels on done/delete, reschedules on undo/restore',
        () async {
      final subject = await subjectRepo.create(
        name: 'Informatika',
        colorValue: 0xFFE3AE7D,
      );

      final task = await taskRepo.create(
        title: 'Upload Tugas Web',
        subjectId: subject.id,
        dueAt: DateTime.now().toUtc().add(const Duration(days: 1)),
        reminderOffsetMinutes: 60,
      );
      expect(spy.scheduled.length, 1);
      expect(spy.scheduled.first.id, task.id);

      await taskRepo.markDone(task.id);
      expect(spy.cancelled, [task.notificationId]);

      await taskRepo.markUndone(task.id);
      expect(spy.scheduled.length, 2);

      await taskRepo.softDelete(task.id);
      expect(spy.cancelled, [task.notificationId, task.notificationId]);

      await taskRepo.restore(task.id);
      expect(spy.scheduled.length, 3);
    });
  });

  group('FlutterNotificationBackend iOS support', () {
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    late List<MethodCall> methodCalls;

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      tzdata.initializeTimeZones();
      methodCalls = [];
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        methodCalls.add(call);
        switch (call.method) {
          case 'initialize':
            return true;
          case 'checkPermissions':
            return <String, dynamic>{
              'isEnabled': false,
              'isAlertEnabled': false,
              'isBadgeEnabled': false,
              'isSoundEnabled': false,
              'isProvisionalEnabled': false,
              'isCriticalEnabled': false,
            };
          case 'requestPermissions':
            return true;
          default:
            return null;
        }
      });
    });

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('initializes without eager prompt, checks/requests iOS permissions, and schedules',
        () async {
      final backend = FlutterNotificationBackend();
      await backend.initialize(onTap: (_) {});

      final initCall = methodCalls.firstWhere((c) => c.method == 'initialize');
      final initArgs = initCall.arguments as Map<dynamic, dynamic>;
      expect(initArgs['requestAlertPermission'], isFalse);
      expect(initArgs['requestBadgePermission'], isFalse);
      expect(initArgs['requestSoundPermission'], isFalse);

      expect(await backend.areNotificationsEnabled(), isFalse);
      expect(await backend.requestNotificationsPermission(), isTrue);
      expect(await backend.canScheduleExactNotifications(), isTrue);

      final scheduled = tz.TZDateTime.now(tz.UTC).add(const Duration(hours: 2));
      await backend.zonedSchedule(
        id: 42,
        title: 'Pengingat • TKJ',
        body: 'Kerjakan Modul — Besok, 08.00',
        scheduledDate: scheduled,
        exact: true,
        payload: 'humint://task/task-ios-1',
      );

      final scheduleCall =
          methodCalls.firstWhere((c) => c.method == 'zonedSchedule');
      final scheduleArgs = scheduleCall.arguments as Map<dynamic, dynamic>;
      expect(scheduleArgs['id'], 42);
      expect(scheduleArgs['payload'], 'humint://task/task-ios-1');
      final platformSpecifics =
          scheduleArgs['platformSpecifics'] as Map<dynamic, dynamic>;
      expect(platformSpecifics['presentAlert'], isTrue);
      expect(platformSpecifics['presentSound'], isTrue);
    });
  });
}
