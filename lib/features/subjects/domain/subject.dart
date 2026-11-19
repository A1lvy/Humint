import 'package:flutter/material.dart';

/// Pure domain entity representing a school subject (mata pelajaran).
@immutable
class Subject {
  const Subject({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
    this.archivedAt,
  });

  final String id;
  final String name;

  /// Stored as int value of the color (e.g. 0xFF8DB8A0).
  final int colorValue;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? archivedAt;

  Color get color => Color(colorValue);
  bool get isArchived => archivedAt != null;

  Subject copyWith({
    String? id,
    String? name,
    int? colorValue,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? archivedAt,
    bool clearArchivedAt = false,
  }) {
    return Subject(
      id: id ?? this.id,
      name: name ?? this.name,
      colorValue: colorValue ?? this.colorValue,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      archivedAt: clearArchivedAt ? null : (archivedAt ?? this.archivedAt),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Subject &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          colorValue == other.colorValue &&
          sortOrder == other.sortOrder &&
          archivedAt == other.archivedAt;

  @override
  int get hashCode => Object.hash(id, name, colorValue, sortOrder, archivedAt);

  @override
  String toString() => 'Subject(id: $id, name: $name, isArchived: $isArchived)';
}
