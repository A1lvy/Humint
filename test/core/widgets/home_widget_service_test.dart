import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/widgets/home_widget_service.dart';
import 'package:humint/features/tasks/domain/task.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Task makeTask({
    required String id,
    required String title,
    DateTime? dueAt,
    DateTime? completedAt,
  }) {
    return Task(
      id: id,
      title: title,
      priority: Priority.normal,
      notificationId: 100,
      syncState: 0,
      createdAt: DateTime.utc(2026, 1, 1),
      updatedAt: DateTime.utc(2026, 1, 1),
      dueAt: dueAt,
      completedAt: completedAt,
    );
  }

  group('HomeWidgetService Tests', () {
    test('syncFromTasks runs smoothly without throwing in test environment',
        () async {
      final now = DateTime.now();
      final tasks = [
        makeTask(
          id: '1',
          title: 'Tugas Hari Ini',
          dueAt: DateTime(now.year, now.month, now.day, 18, 0),
        ),
        makeTask(
          id: '2',
          title: 'Tugas Terlambat',
          dueAt: DateTime(now.year, now.month, now.day)
              .subtract(const Duration(days: 1)),
        ),
        makeTask(
          id: '3',
          title: 'Tugas Selesai',
          dueAt: now,
          completedAt: now,
        ),
      ];

      // Should complete without error even without native platform channel
      await expectLater(
        HomeWidgetService.syncFromTasks(tasks),
        completes,
      );
    });
  });
}
