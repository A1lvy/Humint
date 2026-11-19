/// Date utility functions for Humint deadline presets and helpers.
abstract final class AppDateUtils {
  /// Today at 23:59.
  static DateTime todayEndOfDay({DateTime? now}) {
    final n = (now ?? DateTime.now()).toLocal();
    return DateTime(n.year, n.month, n.day, 23, 59);
  }

  /// Tomorrow at 23:59.
  static DateTime tomorrowEndOfDay({DateTime? now}) {
    final n = (now ?? DateTime.now()).toLocal();
    final tomorrow = n.add(const Duration(days: 1));
    return DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 23, 59);
  }

  /// Next Friday at 23:59.
  static DateTime nextFriday({DateTime? now}) {
    final n = (now ?? DateTime.now()).toLocal();
    int daysToAdd = (DateTime.friday - n.weekday + 7) % 7;
    if (daysToAdd == 0) daysToAdd = 7; // next Friday if today is Friday
    final target = n.add(Duration(days: daysToAdd));
    return DateTime(target.year, target.month, target.day, 23, 59);
  }

  /// Next week (next Monday at 23:59).
  static DateTime nextWeek({DateTime? now}) {
    final n = (now ?? DateTime.now()).toLocal();
    int daysToAdd = (DateTime.monday - n.weekday + 7) % 7;
    if (daysToAdd == 0) daysToAdd = 7;
    final target = n.add(Duration(days: daysToAdd));
    return DateTime(target.year, target.month, target.day, 23, 59);
  }

  /// Check if two dates fall on the same calendar day.
  static bool isSameDay(DateTime a, DateTime b) {
    final localA = a.toLocal();
    final localB = b.toLocal();
    return localA.year == localB.year &&
        localA.month == localB.month &&
        localA.day == localB.day;
  }
}
