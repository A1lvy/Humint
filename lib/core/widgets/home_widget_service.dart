import 'dart:io';
import 'package:home_widget/home_widget.dart';
import 'package:humint/features/tasks/domain/task.dart';

/// Service for synchronizing Humint task counts and top deadlines to Android Home Widgets.
abstract final class HomeWidgetService {
  static const String smallWidgetName = 'HumintSmallWidgetProvider';
  static const String mediumWidgetName = 'HumintMediumWidgetProvider';

  /// Updates small and medium home screen widgets with current task data.
  static Future<void> syncFromTasks(List<Task> tasks) async {
    // In test environment, skip native platform channel calls
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      return;
    }
    try {
      final now = DateTime.now();
      final nonDeleted = tasks.where((t) => !t.isDeleted).toList();

      final activeTasks = nonDeleted.where((t) => !t.isDone).toList();
      final overdueTasks = activeTasks.where((t) => t.isOverdue).toList();

      // Tasks due today: dueAt is today
      final todayTasks = activeTasks.where((t) {
        if (t.dueAt == null) return false;
        final local = t.dueAt!.toLocal();
        return local.year == now.year &&
            local.month == now.month &&
            local.day == now.day;
      }).toList();

      // Sort urgent tasks: overdue first, then earliest deadline
      final urgentList = [...activeTasks];
      urgentList.sort((a, b) {
        if (a.isOverdue && !b.isOverdue) return -1;
        if (!a.isOverdue && b.isOverdue) return 1;
        final p = b.priority.index.compareTo(a.priority.index);
        if (p != 0) return p;
        if (a.dueAt == null && b.dueAt == null) return 0;
        if (a.dueAt == null) return 1;
        if (b.dueAt == null) return -1;
        return a.dueAt!.compareTo(b.dueAt!);
      });

      // Small Widget Data
      final smallCount = todayTasks.length + overdueTasks.length;
      await HomeWidget.saveWidgetData<int>(
        'small_widget_task_count',
        smallCount,
      );
      await HomeWidget.saveWidgetData<String>(
        'small_widget_headline',
        overdueTasks.isNotEmpty ? 'Ada Terlambat' : 'Tugas Hari Ini',
      );

      // Medium Widget Data
      await HomeWidget.saveWidgetData<int>(
        'medium_widget_today_count',
        todayTasks.length,
      );
      await HomeWidget.saveWidgetData<int>(
        'medium_widget_overdue_count',
        overdueTasks.length,
      );

      final task1 = urgentList.isNotEmpty ? urgentList[0].title : '';
      final task2 = urgentList.length > 1 ? urgentList[1].title : '';
      final task3 = urgentList.length > 2 ? urgentList[2].title : '';

      await HomeWidget.saveWidgetData<String>('medium_widget_task_1', task1);
      await HomeWidget.saveWidgetData<String>('medium_widget_task_2', task2);
      await HomeWidget.saveWidgetData<String>('medium_widget_task_3', task3);

      // Trigger native widget updates
      await HomeWidget.updateWidget(
        name: smallWidgetName,
        androidName: smallWidgetName,
      );
      await HomeWidget.updateWidget(
        name: mediumWidgetName,
        androidName: mediumWidgetName,
      );
    } catch (_) {
      // In tests or environments without native widget support, silently ignore
    }
  }
}
