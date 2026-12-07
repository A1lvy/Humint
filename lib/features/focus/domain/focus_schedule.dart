import 'package:flutter/material.dart';

/// Immutable domain model representing a recurring scheduled Focus Mode window.
@immutable
class FocusSchedule {
  const FocusSchedule({
    required this.id,
    required this.name,
    required this.daysOfWeek,
    required this.startMinutes,
    required this.endMinutes,
    required this.isEnabled,
    this.blockedPackages = const [],
    this.allowedPackages = const [],
    this.notifyBeforeMinutes = 5,
    this.colorValue = 0xFF8DB8A0,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.syncState = 0,
  });

  final String id;
  final String name;

  /// Active ISO weekdays: 1 = Senin .. 7 = Minggu.
  final Set<int> daysOfWeek;

  /// Start time in minutes since local midnight (0..1439).
  final int startMinutes;

  /// End time in minutes since local midnight (0..1439).
  final int endMinutes;

  final bool isEnabled;
  final List<String> blockedPackages;
  final List<String> allowedPackages;
  final int notifyBeforeMinutes;
  final int colorValue;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final int syncState;

  bool get isDeleted => deletedAt != null;

  /// True when the schedule spans across midnight (e.g. 22:00 -> 05:00).
  bool get isOvernight => endMinutes <= startMinutes;

  Color get color => Color(colorValue);

  TimeOfDay get startTime =>
      TimeOfDay(hour: startMinutes ~/ 60, minute: startMinutes % 60);

  TimeOfDay get endTime =>
      TimeOfDay(hour: endMinutes ~/ 60, minute: endMinutes % 60);

  int get daysMask => encodeDaysMask(daysOfWeek);

  String get formattedTimeRange =>
      '${formatMinutes(startMinutes)} – ${formatMinutes(endMinutes)}';

  String get formattedDaysSummary => formatDaysSummary(daysOfWeek);

  static String formatMinutes(int minutes) {
    final normalized = minutes.clamp(0, 1439);
    final h = (normalized ~/ 60).toString().padLeft(2, '0');
    final m = (normalized % 60).toString().padLeft(2, '0');
    return '$h.$m';
  }

  static const List<String> _shortDayNames = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  static String formatDaysSummary(Set<int> days) {
    if (days.isEmpty) return 'Tidak ada hari';
    final sorted = days.toList()..sort();
    if (sorted.length == 7) return 'Setiap hari';
    if (days.length == 5 &&
        days.containsAll(const [1, 2, 3, 4, 5])) {
      return 'Sen – Jum';
    }
    if (days.length == 2 && days.containsAll(const [6, 7])) {
      return 'Akhir pekan';
    }
    return sorted
        .where((d) => d >= 1 && d <= 7)
        .map((d) => _shortDayNames[d - 1])
        .join(', ');
  }

  /// Encodes ISO weekdays (1..7) into a 7-bit integer mask.
  static int encodeDaysMask(Set<int> days) {
    var mask = 0;
    for (final day in days) {
      if (day >= 1 && day <= 7) {
        mask |= 1 << (day - 1);
      }
    }
    return mask;
  }

  /// Decodes a 7-bit mask into ISO weekdays (1..7).
  static Set<int> decodeDaysMask(int mask) {
    final days = <int>{};
    for (var day = 1; day <= 7; day++) {
      if ((mask & (1 << (day - 1))) != 0) {
        days.add(day);
      }
    }
    return days;
  }

  /// Returns `true` if this schedule is active at [localNow].
  bool isActiveAt(DateTime localNow) {
    if (!isEnabled || isDeleted || daysOfWeek.isEmpty) return false;
    final current = localNow.toLocal();
    final nowMinutes = current.hour * 60 + current.minute;

    if (!isOvernight) {
      return daysOfWeek.contains(current.weekday) &&
          nowMinutes >= startMinutes &&
          nowMinutes < endMinutes;
    }

    // Overnight: active after startMinutes on an active day, OR before
    // endMinutes on the day following an active day.
    if (daysOfWeek.contains(current.weekday) && nowMinutes >= startMinutes) {
      return true;
    }
    final previousWeekday = current.weekday == 1 ? 7 : current.weekday - 1;
    return daysOfWeek.contains(previousWeekday) && nowMinutes < endMinutes;
  }

  /// If this schedule is active at [localNow], returns the local end [DateTime]
  /// of the currently active window; otherwise returns `null`.
  DateTime? currentWindowEnd(DateTime localNow) {
    if (!isActiveAt(localNow)) return null;
    final current = localNow.toLocal();
    final nowMinutes = current.hour * 60 + current.minute;
    final todayStart = DateTime(current.year, current.month, current.day);

    if (!isOvernight) {
      return todayStart.add(Duration(minutes: endMinutes));
    }

    if (daysOfWeek.contains(current.weekday) && nowMinutes >= startMinutes) {
      return todayStart
          .add(const Duration(days: 1))
          .add(Duration(minutes: endMinutes));
    }
    return todayStart.add(Duration(minutes: endMinutes));
  }

  /// Returns the next upcoming window `(start, end)` after [localNow], or `null`
  /// if the schedule is disabled, deleted, or has no days selected.
  ({DateTime start, DateTime end})? nextOccurrenceWindow(DateTime localNow) {
    if (!isEnabled || isDeleted || daysOfWeek.isEmpty) return null;
    final current = localNow.toLocal();
    final baseDay = DateTime(current.year, current.month, current.day);

    for (var offset = 0; offset <= 7; offset++) {
      final candidateDay = baseDay.add(Duration(days: offset));
      if (!daysOfWeek.contains(candidateDay.weekday)) continue;

      final start = candidateDay.add(Duration(minutes: startMinutes));
      if (!start.isAfter(current)) continue;

      final end = isOvernight
          ? candidateDay
              .add(const Duration(days: 1))
              .add(Duration(minutes: endMinutes))
          : candidateDay.add(Duration(minutes: endMinutes));
      return (start: start, end: end);
    }
    return null;
  }

  /// Convenience helper returning just the next start [DateTime] after [localNow].
  DateTime? nextStartAfter(DateTime localNow) {
    return nextOccurrenceWindow(localNow)?.start;
  }

  /// Deterministic occurrence key matching native `FocusScheduleEngine.occurrenceKey`.
  String occurrenceKeyForWindowEnd(DateTime windowEndLocal) {
    final local = windowEndLocal.toLocal();
    return '$id|${local.year}-${local.month}-${local.day}|$endMinutes';
  }

  FocusSchedule copyWith({
    String? id,
    String? name,
    Set<int>? daysOfWeek,
    int? startMinutes,
    int? endMinutes,
    bool? isEnabled,
    List<String>? blockedPackages,
    List<String>? allowedPackages,
    int? notifyBeforeMinutes,
    int? colorValue,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    int? syncState,
  }) {
    return FocusSchedule(
      id: id ?? this.id,
      name: name ?? this.name,
      daysOfWeek: daysOfWeek ?? this.daysOfWeek,
      startMinutes: startMinutes ?? this.startMinutes,
      endMinutes: endMinutes ?? this.endMinutes,
      isEnabled: isEnabled ?? this.isEnabled,
      blockedPackages: blockedPackages ?? this.blockedPackages,
      allowedPackages: allowedPackages ?? this.allowedPackages,
      notifyBeforeMinutes: notifyBeforeMinutes ?? this.notifyBeforeMinutes,
      colorValue: colorValue ?? this.colorValue,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      syncState: syncState ?? this.syncState,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FocusSchedule && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
