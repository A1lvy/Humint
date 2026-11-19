import 'package:flutter/material.dart';

/// Pure domain entity representing a subtask (checklist item).
@immutable
class Subtask {
  const Subtask({
    required this.id,
    required this.taskId,
    required this.title,
    required this.isDone,
    required this.sortOrder,
  });

  final String id;
  final String taskId;
  final String title;
  final bool isDone;
  final int sortOrder;

  Subtask copyWith({
    String? id,
    String? taskId,
    String? title,
    bool? isDone,
    int? sortOrder,
  }) {
    return Subtask(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      title: title ?? this.title,
      isDone: isDone ?? this.isDone,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Subtask &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          taskId == other.taskId &&
          title == other.title &&
          isDone == other.isDone &&
          sortOrder == other.sortOrder;

  @override
  int get hashCode => Object.hash(id, taskId, title, isDone, sortOrder);

  @override
  String toString() => 'Subtask(id: $id, title: $title, isDone: $isDone)';
}
