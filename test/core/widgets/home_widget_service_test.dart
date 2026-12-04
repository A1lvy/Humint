import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/database/app_database.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/widgets/home_widget_service.dart';
import 'package:humint/features/subjects/data/local_subject_repository.dart';
import 'package:humint/features/subjects/domain/subject.dart';
import 'package:humint/features/tasks/data/local_task_repository.dart';
import 'package:humint/features/tasks/domain/task.dart';

class _FakeHomeWidgetBackend implements HomeWidgetBackend {
  final Map<String, Object?> savedData = {};
  final List<String> appGroupIds = [];
  final List<
      ({
        String? name,
        String? androidName,
        String? iOSName,
        String? qualifiedAndroidName,
      })> updateCalls = [];
  Uri? launchUri;

  @override
  Future<void> setAppGroupId(String groupId) async {
    appGroupIds.add(groupId);
  }

  @override
  Future<void> saveData<T>(String id, T? data) async {
    savedData[id] = data;
  }

  @override
  Future<void> updateWidget({
    String? name,
    String? androidName,
    String? iOSName,
    String? qualifiedAndroidName,
  }) async {
    updateCalls.add((
      name: name,
      androidName: androidName,
      iOSName: iOSName,
      qualifiedAndroidName: qualifiedAndroidName,
    ));
  }

  @override
  Future<Uri?> initiallyLaunchedFromHomeWidget() async => launchUri;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Task makeTask({
    required String id,
    required String title,
    String? subjectId,
    DateTime? dueAt,
    DateTime? completedAt,
    DateTime? deletedAt,
    Priority priority = Priority.normal,
    DateTime? createdAt,
  }) {
    final created = createdAt ?? DateTime.utc(2026, 11, 1);
    return Task(
      id: id,
      title: title,
      subjectId: subjectId,
      priority: priority,
      notificationId: 100,
      syncState: 0,
      createdAt: created,
      updatedAt: created,
      dueAt: dueAt,
      completedAt: completedAt,
      deletedAt: deletedAt,
    );
  }

  Subject makeSubject({
    required String id,
    required String name,
    required int colorValue,
    DateTime? archivedAt,
  }) {
    return Subject(
      id: id,
      name: name,
      colorValue: colorValue,
      sortOrder: 0,
      createdAt: DateTime.utc(2026, 11, 1),
      updatedAt: DateTime.utc(2026, 11, 1),
      archivedAt: archivedAt,
    );
  }

  group('HomeWidgetService.buildSnapshot', () {
    test('counts exactly 1 task when due today and upcoming', () {
      final now = DateTime(2026, 11, 30, 14, 0);
      final tasks = [
        makeTask(
          id: 't1',
          title: 'Matematika Bab 3',
          dueAt: DateTime(2026, 11, 30, 18, 0),
        ),
      ];

      final snapshot = HomeWidgetService.buildSnapshot(tasks, now: now);

      expect(snapshot.todayCount, 1);
      expect(snapshot.overdueCount, 0);
      expect(snapshot.nearestDeadline?.id, 't1');
      expect(snapshot.mediumDeadlines.map((e) => e.id).toList(), ['t1']);
    });

    test(
        'regression: one task due earlier today remains count 1 (never 2) after deadline passes',
        () {
      final dueTodayEarlier = DateTime(2026, 11, 30, 14, 0);
      final afterDeadlineSameDay = DateTime(2026, 11, 30, 15, 30);

      final tasks = [
        makeTask(
          id: 't1',
          title: 'Tugas Jaringan',
          dueAt: dueTodayEarlier,
        ),
      ];

      final snapshot = HomeWidgetService.buildSnapshot(
        tasks,
        now: afterDeadlineSameDay,
      );

      expect(snapshot.todayCount, 1);
      expect(snapshot.overdueCount, 1);
      expect(snapshot.smallHeadline, 'Ada Terlambat');
      expect(snapshot.nearestDeadline?.id, 't1');
      expect(snapshot.mediumDeadlines.length, 1);
    });

    test('excludes completed and soft-deleted tasks', () {
      final now = DateTime(2026, 11, 30, 12, 0);
      final tasks = [
        makeTask(
          id: 'active',
          title: 'Aktif',
          dueAt: DateTime(2026, 11, 30, 18, 0),
        ),
        makeTask(
          id: 'done',
          title: 'Selesai',
          dueAt: DateTime(2026, 11, 30, 17, 0),
          completedAt: DateTime(2026, 11, 30, 11, 0),
        ),
        makeTask(
          id: 'deleted',
          title: 'Terhapus',
          dueAt: DateTime(2026, 11, 30, 16, 0),
          deletedAt: DateTime(2026, 11, 30, 11, 30),
        ),
      ];

      final snapshot = HomeWidgetService.buildSnapshot(tasks, now: now);

      expect(snapshot.todayCount, 1);
      expect(snapshot.overdueCount, 0);
      expect(snapshot.upcomingDeadlines.map((e) => e.id).toList(), ['active']);
    });

    test('excludes tasks without deadlines from today count and deadlines', () {
      final now = DateTime(2026, 11, 30, 12, 0);
      final tasks = [
        makeTask(id: 'no-due', title: 'Tanpa Tenggat'),
        makeTask(
          id: 'with-due',
          title: 'Dengan Tenggat',
          dueAt: DateTime(2026, 11, 30, 20, 0),
        ),
      ];

      final snapshot = HomeWidgetService.buildSnapshot(tasks, now: now);

      expect(snapshot.todayCount, 1);
      expect(snapshot.upcomingDeadlines.map((e) => e.id).toList(), ['with-due']);
    });

    test('deduplicates tasks by unique task ID', () {
      final now = DateTime(2026, 11, 30, 12, 0);
      final duplicateTask = makeTask(
        id: 'dup-1',
        title: 'Tugas Ganda',
        dueAt: DateTime(2026, 11, 30, 10, 0),
      );

      final snapshot = HomeWidgetService.buildSnapshot(
        [duplicateTask, duplicateTask],
        now: now,
      );

      expect(snapshot.todayCount, 1);
      expect(snapshot.overdueCount, 1);
      expect(snapshot.upcomingDeadlines.length, 1);
    });

    test('uses local calendar date conversion for UTC deadlines', () {
      // Choose a local reference and construct a UTC timestamp that lands on
      // the same local calendar day vs next local calendar day.
      final localNow = DateTime(2026, 11, 30, 22, 0);
      final sameLocalDayUtc = DateTime(2026, 11, 30, 23, 30).toUtc();
      final nextLocalDayUtc = DateTime(2026, 12, 1, 0, 30).toUtc();

      final tasks = [
        makeTask(id: 'today-utc', title: 'Hari Ini', dueAt: sameLocalDayUtc),
        makeTask(id: 'tomorrow-utc', title: 'Besok', dueAt: nextLocalDayUtc),
      ];

      final snapshot = HomeWidgetService.buildSnapshot(tasks, now: localNow);

      expect(snapshot.todayCount, 1);
      expect(snapshot.nearestDeadline?.id, 'today-utc');
      expect(
        snapshot.mediumDeadlines.map((e) => e.id).toList(),
        ['today-utc', 'tomorrow-utc'],
      );
    });

    test(
        'sorts most recently overdue first, then upcoming chronologically, and picks 3 nearest',
        () {
      final now = DateTime(2026, 11, 30, 15, 0);
      final tasks = [
        makeTask(
          id: 'overdue-older',
          title: 'Overdue Kemarin',
          dueAt: DateTime(2026, 11, 29, 10, 0),
          priority: Priority.urgent,
        ),
        makeTask(
          id: 'overdue-recent',
          title: 'Overdue Baru Saja',
          dueAt: DateTime(2026, 11, 30, 14, 0),
          priority: Priority.normal,
        ),
        makeTask(
          id: 'upcoming-2',
          title: 'Besok Pagi',
          dueAt: DateTime(2026, 12, 1, 9, 0),
        ),
        makeTask(
          id: 'upcoming-1',
          title: 'Sore Ini',
          dueAt: DateTime(2026, 11, 30, 17, 0),
        ),
        makeTask(
          id: 'upcoming-3',
          title: 'Lusa',
          dueAt: DateTime(2026, 12, 2, 13, 0),
        ),
      ];

      final snapshot = HomeWidgetService.buildSnapshot(tasks, now: now);

      expect(snapshot.todayCount, 2); // overdue-recent + upcoming-1
      expect(snapshot.overdueCount, 2);
      expect(snapshot.nearestDeadline?.id, 'overdue-recent');
      expect(
        snapshot.mediumDeadlines.map((e) => e.id).toList(),
        ['overdue-recent', 'overdue-older', 'upcoming-1'],
      );
    });

    test('uses deterministic tie-breakers when deadlines are identical', () {
      final now = DateTime(2026, 11, 30, 10, 0);
      final sharedDue = DateTime(2026, 11, 30, 18, 0);
      final tasks = [
        makeTask(
          id: 'b',
          title: 'Normal B',
          dueAt: sharedDue,
          priority: Priority.normal,
          createdAt: DateTime.utc(2026, 11, 1, 1),
        ),
        makeTask(
          id: 'a',
          title: 'Urgent A',
          dueAt: sharedDue,
          priority: Priority.urgent,
          createdAt: DateTime.utc(2026, 11, 2, 1),
        ),
        makeTask(
          id: 'c',
          title: 'Normal C earlier',
          dueAt: sharedDue,
          priority: Priority.normal,
          createdAt: DateTime.utc(2026, 11, 1, 0),
        ),
      ];

      final snapshot = HomeWidgetService.buildSnapshot(tasks, now: now);

      expect(
        snapshot.mediumDeadlines.map((e) => e.id).toList(),
        ['a', 'c', 'b'],
      );
    });

    test('maps subject colors accurately and uses neutral fallback when missing or archived',
        () {
      final now = DateTime(2026, 11, 30, 10, 0);
      final subjects = [
        makeSubject(
          id: 's1',
          name: 'Matematika',
          colorValue: AppColors.subjectSage.toARGB32(),
        ),
        makeSubject(
          id: 's-archived',
          name: 'Arsip',
          colorValue: AppColors.subjectRose.toARGB32(),
          archivedAt: DateTime.utc(2026, 11, 10),
        ),
      ];

      final tasks = [
        makeTask(
          id: 't1',
          title: 'Aljabar',
          subjectId: 's1',
          dueAt: DateTime(2026, 11, 30, 12, 0),
        ),
        makeTask(
          id: 't2',
          title: 'Tanpa Mapel',
          subjectId: null,
          dueAt: DateTime(2026, 11, 30, 13, 0),
        ),
        makeTask(
          id: 't3',
          title: 'Mapel Diarsipkan',
          subjectId: 's-archived',
          dueAt: DateTime(2026, 11, 30, 14, 0),
        ),
      ];

      final snapshot = HomeWidgetService.buildSnapshot(
        tasks,
        subjects: subjects,
        now: now,
      );

      final items = snapshot.mediumDeadlines;
      expect(items[0].subjectName, 'Matematika');
      expect(items[0].subjectColorValue, 0xFF8DB8A0);
      expect(items[0].effectiveColorValue, 0xFF8DB8A0);

      expect(items[1].subjectName, isNull);
      expect(items[1].subjectColorValue, isNull);
      expect(items[1].effectiveColorValue, WidgetDeadlineItem.neutralColorValue);

      expect(items[2].subjectName, isNull);
      expect(items[2].subjectColorValue, isNull);
      expect(items[2].effectiveColorValue, WidgetDeadlineItem.neutralColorValue);
    });

    test('handles empty task list cleanly', () {
      final snapshot = HomeWidgetService.buildSnapshot([]);

      expect(snapshot.todayCount, 0);
      expect(snapshot.overdueCount, 0);
      expect(snapshot.nearestDeadline, isNull);
      expect(snapshot.mediumDeadlines, isEmpty);
      expect(snapshot.smallHeadline, 'Tugas Hari Ini');
    });
  });

  group('HomeWidgetService synchronization & deep links', () {
    late _FakeHomeWidgetBackend backend;

    setUp(() {
      backend = _FakeHomeWidgetBackend();
      HomeWidgetService.setBackendForTesting(backend);
    });

    tearDown(() {
      HomeWidgetService.setBackendForTesting(null);
    });

    test('syncFromTasks writes small, medium, and JSON data and updates both providers',
        () async {
      final now = DateTime(2026, 11, 30, 15, 0);
      final subject = makeSubject(
        id: 'math',
        name: 'Matematika',
        colorValue: 0xFF8DB8A0,
      );
      final tasks = [
        makeTask(
          id: 't1',
          title: 'PR Integral',
          subjectId: 'math',
          dueAt: DateTime(2026, 11, 30, 14, 0), // 1h overdue, still due today
        ),
        makeTask(
          id: 't2',
          title: 'Essay Bahasa',
          dueAt: DateTime(2026, 12, 1, 9, 0),
        ),
      ];

      await HomeWidgetService.syncFromTasks(
        tasks,
        subjects: [subject],
        now: now,
      );

      expect(backend.savedData['small_widget_task_count'], 1);
      expect(backend.savedData['small_widget_overdue_count'], 1);
      expect(backend.savedData['small_widget_headline'], 'Ada Terlambat');
      expect(backend.savedData['small_widget_nearest_id'], 't1');
      expect(backend.savedData['small_widget_nearest_title'], 'PR Integral');
      expect(backend.savedData['small_widget_nearest_color'], 0xFF8DB8A0);
      expect(backend.savedData['small_widget_nearest_overdue'], isTrue);

      expect(backend.savedData['medium_widget_today_count'], 1);
      expect(backend.savedData['medium_widget_overdue_count'], 1);
      expect(backend.savedData['medium_widget_task_1'], 'PR Integral');
      expect(backend.savedData['medium_widget_task_1_color'], 0xFF8DB8A0);
      expect(backend.savedData['medium_widget_task_2'], 'Essay Bahasa');
      expect(
        backend.savedData['medium_widget_task_2_color'],
        WidgetDeadlineItem.neutralColorValue,
      );
      expect(backend.savedData['medium_widget_task_3'], '');

      final decodedJson =
          jsonDecode(backend.savedData['widget_tasks_json'] as String)
              as List<dynamic>;
      expect(decodedJson.length, 2);
      expect((decodedJson[0] as Map)['id'], 't1');
      expect((decodedJson[0] as Map)['subjectColor'], 0xFF8DB8A0);

      expect(backend.updateCalls.length, 2);
      expect(
        backend.updateCalls.map((c) => c.qualifiedAndroidName).toList(),
        [
          HomeWidgetService.smallWidgetQualifiedName,
          HomeWidgetService.mediumWidgetQualifiedName,
        ],
      );
      expect(
        backend.updateCalls.map((c) => c.iOSName).toList(),
        [
          HomeWidgetService.iOSSmallWidgetName,
          HomeWidgetService.iOSMediumWidgetName,
        ],
      );
    });

    test('configures iOS App Group once when running on iOS', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      await HomeWidgetService.initialize();
      await HomeWidgetService.syncFromTasks(const []);

      expect(backend.appGroupIds, [HomeWidgetService.appGroupId]);
    });

    test('getLaunchTaskId extracts task ID from Android and iOS widget deep-link URIs',
        () async {
      backend.launchUri = Uri.parse('humint://task/task-42');
      expect(await HomeWidgetService.getLaunchTaskId(), 'task-42');

      backend.launchUri = Uri.parse('humint://task/task-99?homeWidget');
      expect(await HomeWidgetService.getLaunchTaskId(), 'task-99');

      backend.launchUri = Uri.parse('humint://home?homeWidget');
      expect(await HomeWidgetService.getLaunchTaskId(), isNull);

      backend.launchUri = null;
      expect(await HomeWidgetService.getLaunchTaskId(), isNull);
    });

    test('repository mutations automatically trigger widget sync for tasks and subjects',
        () async {
      final db = AppDatabase.forTestingExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final subjectRepo = LocalSubjectRepository(db);
      final taskRepo = LocalTaskRepository(db);

      final subject = await subjectRepo.create(
        name: 'Web Programming',
        colorValue: 0xFF8FB4D6,
      );

      final now = DateTime.now();
      final dueToday = DateTime(now.year, now.month, now.day, 23, 50);

      // 1. Create task
      final task = await taskRepo.create(
        title: 'API Integration',
        subjectId: subject.id,
        dueAt: dueToday,
      );
      expect(backend.savedData['small_widget_task_count'], 1);
      expect(backend.savedData['medium_widget_task_1'], 'API Integration');
      expect(backend.savedData['medium_widget_task_1_color'], 0xFF8FB4D6);

      // 2. Edit subject color -> widget reflects new color
      await subjectRepo.update(subject.copyWith(colorValue: 0xFFD99A82));
      expect(backend.savedData['medium_widget_task_1_color'], 0xFFD99A82);

      // 3. Archive subject -> widget falls back to neutral color
      await subjectRepo.archive(subject.id);
      expect(
        backend.savedData['medium_widget_task_1_color'],
        WidgetDeadlineItem.neutralColorValue,
      );

      // 4. Restore subject -> widget restores color
      await subjectRepo.restore(subject.id);
      expect(backend.savedData['medium_widget_task_1_color'], 0xFFD99A82);

      // 5. Complete task -> count drops to 0 and medium rows clear
      await taskRepo.markDone(task.id);
      expect(backend.savedData['small_widget_task_count'], 0);
      expect(backend.savedData['medium_widget_task_1'], '');

      // 6. Restore undone -> count returns to 1
      await taskRepo.markUndone(task.id);
      expect(backend.savedData['small_widget_task_count'], 1);
      expect(backend.savedData['medium_widget_task_1'], 'API Integration');

      // 7. Soft delete -> count drops to 0; restore -> returns to 1
      await taskRepo.softDelete(task.id);
      expect(backend.savedData['small_widget_task_count'], 0);
      await taskRepo.restore(task.id);
      expect(backend.savedData['small_widget_task_count'], 1);
    });
  });
}
