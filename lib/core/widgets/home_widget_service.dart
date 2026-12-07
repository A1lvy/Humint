import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:humint/core/notifications/notification_service.dart';
import 'package:humint/core/utils/human_time.dart';
import 'package:humint/features/subjects/domain/subject.dart';
import 'package:humint/features/tasks/domain/task.dart';

/// Abstraction over `home_widget` plugin calls so [HomeWidgetService] can be
/// thoroughly unit-tested without native platform channels.
abstract class HomeWidgetBackend {
  Future<void> setAppGroupId(String groupId);

  Future<void> saveData<T>(String id, T? data);

  Future<void> updateWidget({
    String? name,
    String? androidName,
    String? iOSName,
    String? qualifiedAndroidName,
  });

  Future<Uri?> initiallyLaunchedFromHomeWidget();
}

/// Default production [HomeWidgetBackend] delegating to `HomeWidget`.
class DefaultHomeWidgetBackend implements HomeWidgetBackend {
  const DefaultHomeWidgetBackend();

  @override
  Future<void> setAppGroupId(String groupId) async {
    await HomeWidget.setAppGroupId(groupId);
  }

  @override
  Future<void> saveData<T>(String id, T? data) {
    return HomeWidget.saveWidgetData<T>(id, data);
  }

  @override
  Future<void> updateWidget({
    String? name,
    String? androidName,
    String? iOSName,
    String? qualifiedAndroidName,
  }) {
    return HomeWidget.updateWidget(
      name: name,
      androidName: androidName,
      iOSName: iOSName,
      qualifiedAndroidName: qualifiedAndroidName,
    );
  }

  @override
  Future<Uri?> initiallyLaunchedFromHomeWidget() {
    return HomeWidget.initiallyLaunchedFromHomeWidget();
  }
}

/// Canonical task deadline entry synchronized to native home screen widgets.
@immutable
class WidgetDeadlineItem {
  const WidgetDeadlineItem({
    required this.id,
    required this.title,
    required this.dueAtUtc,
    required this.priority,
    required this.createdAtUtc,
    this.subjectName,
    this.subjectColorValue,
  });

  final String id;
  final String title;
  final DateTime dueAtUtc;
  final Priority priority;
  final DateTime createdAtUtc;
  final String? subjectName;
  final int? subjectColorValue;

  /// Neutral fallback color (#8A949E) for tasks without an active subject.
  static const int neutralColorValue = 0xFF8A949E;

  int get effectiveColorValue => subjectColorValue ?? neutralColorValue;

  bool isOverdueAt(DateTime localNow) => dueAtUtc.toLocal().isBefore(localNow);

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'title': title,
        'dueAtMillis': dueAtUtc.millisecondsSinceEpoch,
        'priority': priority.index,
        'createdAtMillis': createdAtUtc.millisecondsSinceEpoch,
        'subjectName': subjectName,
        'subjectColor': subjectColorValue,
      };
}

/// Computed widget state derived from deduplicated active tasks and subjects.
@immutable
class HomeWidgetSnapshot {
  const HomeWidgetSnapshot({
    required this.todayCount,
    required this.overdueCount,
    required this.upcomingDeadlines,
    required this.computedAtLocal,
  });

  final int todayCount;
  final int overdueCount;
  final List<WidgetDeadlineItem> upcomingDeadlines;
  final DateTime computedAtLocal;

  WidgetDeadlineItem? get nearestDeadline =>
      upcomingDeadlines.isNotEmpty ? upcomingDeadlines.first : null;

  List<WidgetDeadlineItem> get mediumDeadlines =>
      upcomingDeadlines.take(3).toList();

  String get smallHeadline =>
      overdueCount > 0 ? 'Ada Terlambat' : 'Tugas Hari Ini';
}

/// Service for synchronizing Humint task counts, nearest deadlines, and
/// subject colors to Android and iOS Home Widgets (Small and Medium).
abstract final class HomeWidgetService {
  static const String appGroupId = 'group.com.humint.app';
  static const String smallWidgetName = 'HumintSmallWidgetProvider';
  static const String mediumWidgetName = 'HumintMediumWidgetProvider';
  static const String iOSSmallWidgetName = 'HumintSmallWidget';
  static const String iOSMediumWidgetName = 'HumintMediumWidget';
  static const String smallWidgetQualifiedName =
      'com.humint.app.HumintSmallWidgetProvider';
  static const String mediumWidgetQualifiedName =
      'com.humint.app.HumintMediumWidgetProvider';

  static const HomeWidgetBackend _defaultBackend = DefaultHomeWidgetBackend();
  static HomeWidgetBackend? _testBackend;
  static bool _appGroupConfigured = false;

  static HomeWidgetBackend get _backend => _testBackend ?? _defaultBackend;

  /// True in production or when a test backend has been injected.
  static bool get isSyncEnabled =>
      _testBackend != null || !Platform.environment.containsKey('FLUTTER_TEST');

  @visibleForTesting
  static void setBackendForTesting(HomeWidgetBackend? backend) {
    _testBackend = backend;
    _appGroupConfigured = false;
  }

  /// Ensures iOS App Group storage is initialized before reading/writing widget data.
  static Future<void> initialize() async {
    if (!isSyncEnabled || kIsWeb) return;
    if (_appGroupConfigured) return;
    if (defaultTargetPlatform != TargetPlatform.iOS) return;

    try {
      await _backend.setAppGroupId(appGroupId);
      _appGroupConfigured = true;
    } catch (_) {
      // Ignore in environments without native iOS App Group support.
    }
  }

  /// Builds a deterministic, deduplicated [HomeWidgetSnapshot] using the
  /// device's local calendar date and timezone.
  static HomeWidgetSnapshot buildSnapshot(
    List<Task> tasks, {
    List<Subject> subjects = const [],
    DateTime? now,
  }) {
    final localNow = (now ?? DateTime.now()).toLocal();

    // Only active (non-archived) subjects are valid for display.
    final activeSubjectMap = <String, Subject>{
      for (final s in subjects)
        if (!s.isArchived) s.id: s,
    };

    // Deduplicate tasks by unique ID, excluding deleted and completed tasks.
    final uniqueActiveById = <String, Task>{};
    for (final task in tasks) {
      if (task.isDeleted || task.isDone) continue;
      uniqueActiveById[task.id] = task;
    }

    int todayCount = 0;
    int overdueCount = 0;
    final deadlineItems = <WidgetDeadlineItem>[];

    for (final task in uniqueActiveById.values) {
      final dueAt = task.dueAt;
      if (dueAt == null) {
        // Tasks without deadlines must not be included in today's count
        // or nearest deadline selections.
        continue;
      }

      final dueLocal = dueAt.toLocal();
      final isDueToday = dueLocal.year == localNow.year &&
          dueLocal.month == localNow.month &&
          dueLocal.day == localNow.day;
      final isOverdue = dueLocal.isBefore(localNow);

      // Count each unique task at most once per independent metric.
      if (isDueToday) {
        todayCount++;
      }
      if (isOverdue) {
        overdueCount++;
      }

      final subject =
          task.subjectId != null ? activeSubjectMap[task.subjectId!] : null;

      deadlineItems.add(
        WidgetDeadlineItem(
          id: task.id,
          title: task.title,
          dueAtUtc: dueAt.toUtc(),
          priority: task.priority,
          createdAtUtc: task.createdAt.toUtc(),
          subjectName: subject?.name,
          subjectColorValue: subject?.colorValue,
        ),
      );
    }

    // Sort deadlines:
    // 1. Overdue tasks first, ordered by most recently overdue (dueAt desc).
    // 2. Upcoming tasks next, ordered chronologically (dueAt asc).
    // 3. Deterministic tie-breakers: priority desc, createdAt asc, id asc.
    deadlineItems.sort((a, b) {
      final aOverdue = a.isOverdueAt(localNow);
      final bOverdue = b.isOverdueAt(localNow);
      if (aOverdue != bOverdue) {
        return aOverdue ? -1 : 1;
      }

      final dueCompare = aOverdue
          ? b.dueAtUtc.compareTo(a.dueAtUtc)
          : a.dueAtUtc.compareTo(b.dueAtUtc);
      if (dueCompare != 0) return dueCompare;

      final priorityCompare = b.priority.index.compareTo(a.priority.index);
      if (priorityCompare != 0) return priorityCompare;

      final createdCompare = a.createdAtUtc.compareTo(b.createdAtUtc);
      if (createdCompare != 0) return createdCompare;

      return a.id.compareTo(b.id);
    });

    return HomeWidgetSnapshot(
      todayCount: todayCount,
      overdueCount: overdueCount,
      upcomingDeadlines: List.unmodifiable(deadlineItems),
      computedAtLocal: localNow,
    );
  }

  /// Formats a deadline concisely for Small and Medium Android home widgets.
  static String formatWidgetDeadline(DateTime dueAt, {DateTime? now}) {
    final localNow = (now ?? DateTime.now()).toLocal();
    final dueLocal = dueAt.toLocal();

    if (dueLocal.isBefore(localNow)) {
      return HumanTime.format(dueLocal, now: localNow);
    }

    final dueCalendar = DateTime(dueLocal.year, dueLocal.month, dueLocal.day);
    final nowCalendar = DateTime(localNow.year, localNow.month, localNow.day);
    final dayDiff = dueCalendar.difference(nowCalendar).inDays;
    final clock = HumanTime.formatClock(dueLocal);

    if (dayDiff == 0) {
      return 'Hari ini, $clock';
    }
    if (dayDiff == 1) {
      return 'Besok, $clock';
    }

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final monthName = months[(dueLocal.month - 1) % 12];
    return '${dueLocal.day} $monthName, $clock';
  }

  /// Updates Small and Medium home screen widgets with current task and subject data.
  static Future<void> syncFromTasks(
    List<Task> tasks, {
    List<Subject> subjects = const [],
    DateTime? now,
  }) async {
    // Skip native platform channel calls in Flutter tests unless a test backend
    // has been explicitly injected.
    if (_testBackend == null && Platform.environment.containsKey('FLUTTER_TEST')) {
      return;
    }

    try {
      await initialize();
      final snapshot = buildSnapshot(tasks, subjects: subjects, now: now);
      final localNow = snapshot.computedAtLocal;
      final nearest = snapshot.nearestDeadline;
      final mediumItems = snapshot.mediumDeadlines;

      final encodedTasks = jsonEncode(
        snapshot.upcomingDeadlines.map((item) => item.toJson()).toList(),
      );

      await _backend.saveData<String>('widget_tasks_json', encodedTasks);
      await _backend.saveData<int>(
        'widget_synced_at_millis',
        localNow.millisecondsSinceEpoch,
      );

      // Small Widget Data
      await _backend.saveData<int>(
        'small_widget_task_count',
        snapshot.todayCount,
      );
      await _backend.saveData<int>(
        'small_widget_overdue_count',
        snapshot.overdueCount,
      );
      await _backend.saveData<String>(
        'small_widget_headline',
        snapshot.smallHeadline,
      );
      await _backend.saveData<String>(
        'small_widget_nearest_id',
        nearest?.id ?? '',
      );
      await _backend.saveData<String>(
        'small_widget_nearest_title',
        nearest?.title ?? '',
      );
      await _backend.saveData<String>(
        'small_widget_nearest_due',
        nearest != null
            ? formatWidgetDeadline(nearest.dueAtUtc, now: localNow)
            : '',
      );
      await _backend.saveData<String>(
        'small_widget_nearest_subject',
        nearest?.subjectName ?? '',
      );
      await _backend.saveData<int>(
        'small_widget_nearest_color',
        nearest?.effectiveColorValue ?? WidgetDeadlineItem.neutralColorValue,
      );
      await _backend.saveData<bool>(
        'small_widget_nearest_overdue',
        nearest?.isOverdueAt(localNow) ?? false,
      );

      // Medium Widget Data
      await _backend.saveData<int>(
        'medium_widget_today_count',
        snapshot.todayCount,
      );
      await _backend.saveData<int>(
        'medium_widget_overdue_count',
        snapshot.overdueCount,
      );

      for (var i = 0; i < 3; i++) {
        final index = i + 1;
        final item = i < mediumItems.length ? mediumItems[i] : null;
        await _backend.saveData<String>(
          'medium_widget_task_$index',
          item?.title ?? '',
        );
        await _backend.saveData<String>(
          'medium_widget_task_${index}_id',
          item?.id ?? '',
        );
        await _backend.saveData<String>(
          'medium_widget_task_${index}_due',
          item != null ? formatWidgetDeadline(item.dueAtUtc, now: localNow) : '',
        );
        await _backend.saveData<String>(
          'medium_widget_task_${index}_subject',
          item?.subjectName ?? '',
        );
        await _backend.saveData<int>(
          'medium_widget_task_${index}_color',
          item?.effectiveColorValue ?? WidgetDeadlineItem.neutralColorValue,
        );
        await _backend.saveData<bool>(
          'medium_widget_task_${index}_overdue',
          item?.isOverdueAt(localNow) ?? false,
        );
      }

      // Trigger native widget updates for both providers (Android & iOS)
      await _backend.updateWidget(
        name: smallWidgetName,
        androidName: smallWidgetName,
        iOSName: iOSSmallWidgetName,
        qualifiedAndroidName: smallWidgetQualifiedName,
      );
      await _backend.updateWidget(
        name: mediumWidgetName,
        androidName: mediumWidgetName,
        iOSName: iOSMediumWidgetName,
        qualifiedAndroidName: mediumWidgetQualifiedName,
      );
    } catch (_) {
      // Silently ignore in environments without native widget support
    }
  }

  /// Extracts a task ID if the app was cold-launched from a home widget tap.
  static Future<String?> getLaunchTaskId() async {
    if (_testBackend == null && Platform.environment.containsKey('FLUTTER_TEST')) {
      return null;
    }
    try {
      await initialize();
      final uri = await _backend.initiallyLaunchedFromHomeWidget();
      if (uri == null) return null;
      return NotificationService.extractTaskIdFromPayload(uri.toString());
    } catch (_) {
      return null;
    }
  }
}
