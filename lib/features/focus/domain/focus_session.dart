import 'package:flutter/foundation.dart';

/// Lifecycle status of a Focus Mode session.
enum FocusSessionStatus {
  active,
  completed,
  cancelled,
}

/// Immutable domain model representing a Focus Mode session instance.
@immutable
class FocusSession {
  const FocusSession({
    required this.id,
    this.scheduleId,
    required this.label,
    required this.startedAt,
    required this.plannedEndAt,
    this.endedAt,
    this.wasAutomatic = false,
    this.blockedAttemptsCount = 0,
    this.status = FocusSessionStatus.active,
  });

  final String id;
  final String? scheduleId;
  final String label;
  final DateTime startedAt;
  final DateTime plannedEndAt;
  final DateTime? endedAt;
  final bool wasAutomatic;
  final int blockedAttemptsCount;
  final FocusSessionStatus status;

  bool get isActive => status == FocusSessionStatus.active;

  Duration get plannedDuration => plannedEndAt.difference(startedAt);

  /// Remaining time at [now] (clamped to zero).
  Duration remainingAt(DateTime now) {
    final diff = plannedEndAt.toUtc().difference(now.toUtc());
    return diff.isNegative ? Duration.zero : diff;
  }

  /// Progress in `0.0..1.0` at [now].
  double progressAt(DateTime now) {
    final totalMs = plannedDuration.inMilliseconds;
    if (totalMs <= 0) return 1.0;
    final elapsedMs = now.toUtc().difference(startedAt.toUtc()).inMilliseconds;
    return (elapsedMs / totalMs).clamp(0.0, 1.0);
  }

  FocusSession copyWith({
    String? id,
    String? scheduleId,
    bool clearScheduleId = false,
    String? label,
    DateTime? startedAt,
    DateTime? plannedEndAt,
    DateTime? endedAt,
    bool clearEndedAt = false,
    bool? wasAutomatic,
    int? blockedAttemptsCount,
    FocusSessionStatus? status,
  }) {
    return FocusSession(
      id: id ?? this.id,
      scheduleId: clearScheduleId ? null : (scheduleId ?? this.scheduleId),
      label: label ?? this.label,
      startedAt: startedAt ?? this.startedAt,
      plannedEndAt: plannedEndAt ?? this.plannedEndAt,
      endedAt: clearEndedAt ? null : (endedAt ?? this.endedAt),
      wasAutomatic: wasAutomatic ?? this.wasAutomatic,
      blockedAttemptsCount: blockedAttemptsCount ?? this.blockedAttemptsCount,
      status: status ?? this.status,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FocusSession && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
