/// Task grouping categories for the task lists.
enum TaskGroup {
  overdue,
  today,
  tomorrow,
  thisWeek,
  later,
  noDeadline,
  done,
}

extension TaskGroupLabel on TaskGroup {
  String get labelKey => switch (this) {
        TaskGroup.overdue => 'groupOverdue',
        TaskGroup.today => 'groupToday',
        TaskGroup.tomorrow => 'groupTomorrow',
        TaskGroup.thisWeek => 'groupThisWeek',
        TaskGroup.later => 'groupLater',
        TaskGroup.noDeadline => 'groupNoDeadline',
        TaskGroup.done => 'groupDone',
      };
}

/// Formats dates and times into casual, polite Indonesian human phrases.
///
/// Rules:
/// - 24-hour clock with dot separator (e.g. 14.00)
/// - "45 menit lagi"
/// - "Hari ini 14.00"
/// - "Besok 07.00"
/// - "Jum, 7 Nov 08.00"
/// - "Terlambat 2 hari"
abstract final class HumanTime {
  static const List<String> _shortDays = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  static const List<String> _shortMonths = [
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

  /// Format time as "14.00"
  static String formatClock(DateTime dateTime) {
    final local = dateTime.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$hour.$minute';
  }

  /// Format a deadline date relative to [now].
  static String format(DateTime due, {DateTime? now}) {
    final n = (now ?? DateTime.now()).toLocal();
    final d = due.toLocal();

    final dueCalendar = DateTime(d.year, d.month, d.day);
    final nowCalendar = DateTime(n.year, n.month, n.day);
    final dayDiff = dueCalendar.difference(nowCalendar).inDays;
    final timeStr = formatClock(d);

    // Overdue
    if (d.isBefore(n)) {
      final diffMinutes = n.difference(d).inMinutes;
      if (diffMinutes < 60) {
        return 'Terlambat $diffMinutes menit';
      }
      final diffHours = n.difference(d).inHours;
      if (diffHours < 24 && dayDiff == 0) {
        return 'Terlambat $diffHours jam';
      }
      final diffDays = nowCalendar.difference(dueCalendar).inDays;
      return 'Terlambat ${diffDays == 0 ? 1 : diffDays} hari';
    }

    // Future
    final minutesLeft = d.difference(n).inMinutes;
    if (minutesLeft < 60) {
      return '$minutesLeft menit lagi';
    }

    if (dayDiff == 0) {
      return 'Hari ini $timeStr';
    } else if (dayDiff == 1) {
      return 'Besok $timeStr';
    } else {
      final dayName = _shortDays[(d.weekday - 1) % 7];
      final monthName = _shortMonths[(d.month - 1) % 12];
      return '$dayName, ${d.day} $monthName $timeStr';
    }
  }

  /// Categorize a task into its [TaskGroup] bucket.
  static TaskGroup groupFor(
    DateTime? due, {
    DateTime? now,
    bool isDone = false,
  }) {
    if (isDone) return TaskGroup.done;
    if (due == null) return TaskGroup.noDeadline;

    final n = (now ?? DateTime.now()).toLocal();
    final d = due.toLocal();

    if (d.isBefore(n)) return TaskGroup.overdue;

    final dueCalendar = DateTime(d.year, d.month, d.day);
    final nowCalendar = DateTime(n.year, n.month, n.day);
    final diff = dueCalendar.difference(nowCalendar).inDays;

    if (diff == 0) return TaskGroup.today;
    if (diff == 1) return TaskGroup.tomorrow;

    // This week: within current week (up to Sunday)
    final daysUntilSunday = DateTime.sunday - nowCalendar.weekday;
    final endOfWeek = nowCalendar.add(Duration(days: daysUntilSunday));
    if (!dueCalendar.isAfter(endOfWeek)) return TaskGroup.thisWeek;

    return TaskGroup.later;
  }
}
