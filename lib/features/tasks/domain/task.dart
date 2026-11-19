import 'package:flutter/material.dart';

/// Task priority enumeration:
/// - 0: normal
/// - 1: important
/// - 2: urgent
enum Priority { normal, important, urgent }

/// Pure domain entity representing a task.
@immutable
class Task {
  const Task({
    required this.id,
    required this.title,
    required this.priority,
    required this.notificationId,
    required this.syncState,
    required this.createdAt,
    required this.updatedAt,
    this.note,
    this.subjectId,
    this.dueAt,
    this.completedAt,
    this.reminderOffsetMinutes,
    this.deletedAt,
  });

  final String id;
  final String title;
  final String? note;
  final String? subjectId;
  final DateTime? dueAt;
  final Priority priority;
  final DateTime? completedAt;
  final int? reminderOffsetMinutes;
  final int notificationId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final int syncState;

  bool get isDone => completedAt != null;
  bool get isDeleted => deletedAt != null;
  bool get isOverdue =>
      !isDone && dueAt != null && dueAt!.isBefore(DateTime.now());

  Task copyWith({
    String? id,
    String? title,
    String? note,
    String? subjectId,
    DateTime? dueAt,
    Priority? priority,
    DateTime? completedAt,
    int? reminderOffsetMinutes,
    int? notificationId,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    int? syncState,
    bool clearNote = false,
    bool clearSubjectId = false,
    bool clearDueAt = false,
    bool clearCompletedAt = false,
    bool clearReminderOffset = false,
    bool clearDeletedAt = false,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      note: clearNote ? null : (note ?? this.note),
      subjectId: clearSubjectId ? null : (subjectId ?? this.subjectId),
      dueAt: clearDueAt ? null : (dueAt ?? this.dueAt),
      priority: priority ?? this.priority,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      reminderOffsetMinutes: clearReminderOffset
          ? null
          : (reminderOffsetMinutes ?? this.reminderOffsetMinutes),
      notificationId: notificationId ?? this.notificationId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      syncState: syncState ?? this.syncState,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Task &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          note == other.note &&
          subjectId == other.subjectId &&
          dueAt == other.dueAt &&
          priority == other.priority &&
          completedAt == other.completedAt &&
          reminderOffsetMinutes == other.reminderOffsetMinutes &&
          notificationId == other.notificationId &&
          deletedAt == other.deletedAt &&
          syncState == other.syncState;

  @override
  int get hashCode => Object.hash(
        id,
        title,
        note,
        subjectId,
        dueAt,
        priority,
        completedAt,
        reminderOffsetMinutes,
        notificationId,
        deletedAt,
        syncState,
      );

  @override
  String toString() => 'Task(id: $id, title: $title, isDone: $isDone)';
}
