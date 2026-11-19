import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/utils/human_time.dart';

void main() {
  // Wednesday, Nov 6 2024 at 10:00:00 local time
  final baseNow = DateTime(2024, 11, 6, 10, 0);

  group('HumanTime.format (Indonesian phrasing)', () {
    test('overdue by days', () {
      final due = DateTime(2024, 11, 4, 8, 0); // 2 days ago
      final result = HumanTime.format(due, now: baseNow);
      expect(result, contains('Terlambat'));
      expect(result, contains('2 hari'));
    });

    test('overdue by minutes', () {
      final due = baseNow.subtract(const Duration(minutes: 25));
      final result = HumanTime.format(due, now: baseNow);
      expect(result, equals('Terlambat 25 menit'));
    });

    test('due in minutes (< 60m)', () {
      final due = baseNow.add(const Duration(minutes: 45));
      final result = HumanTime.format(due, now: baseNow);
      expect(result, equals('45 menit lagi'));
    });

    test('due today with 24h dot separator', () {
      final due = DateTime(2024, 11, 6, 14, 0);
      final result = HumanTime.format(due, now: baseNow);
      expect(result, equals('Hari ini 14.00'));
    });

    test('due tomorrow with 24h dot separator', () {
      final due = DateTime(2024, 11, 7, 7, 0);
      final result = HumanTime.format(due, now: baseNow);
      expect(result, equals('Besok 07.00'));
    });

    test('due later this week (e.g. Friday)', () {
      final due = DateTime(2024, 11, 8, 8, 0); // Friday
      final result = HumanTime.format(due, now: baseNow);
      expect(result, equals('Jum, 8 Nov 08.00'));
    });
  });

  group('HumanTime.groupFor (Today screen buckets)', () {
    test('overdue bucket', () {
      final due = baseNow.subtract(const Duration(hours: 1));
      expect(HumanTime.groupFor(due, now: baseNow), TaskGroup.overdue);
    });

    test('today bucket', () {
      final due = DateTime(2024, 11, 6, 23, 59);
      expect(HumanTime.groupFor(due, now: baseNow), TaskGroup.today);
    });

    test('tomorrow bucket', () {
      final due = DateTime(2024, 11, 7, 12, 0);
      expect(HumanTime.groupFor(due, now: baseNow), TaskGroup.tomorrow);
    });

    test('this week bucket', () {
      final due = DateTime(2024, 11, 10, 18, 0); // Sunday
      expect(HumanTime.groupFor(due, now: baseNow), TaskGroup.thisWeek);
    });

    test('later bucket', () {
      final due = DateTime(2024, 11, 15, 12, 0);
      expect(HumanTime.groupFor(due, now: baseNow), TaskGroup.later);
    });

    test('no deadline bucket', () {
      expect(HumanTime.groupFor(null, now: baseNow), TaskGroup.noDeadline);
    });

    test('done bucket overrides deadline', () {
      final due = baseNow.subtract(const Duration(days: 3));
      expect(
        HumanTime.groupFor(due, now: baseNow, isDone: true),
        TaskGroup.done,
      );
    });
  });
}
