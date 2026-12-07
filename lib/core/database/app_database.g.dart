// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $SubjectsTableTable extends SubjectsTable
    with TableInfo<$SubjectsTableTable, SubjectsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SubjectsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 100),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _colorValueMeta =
      const VerificationMeta('colorValue');
  @override
  late final GeneratedColumn<int> colorValue = GeneratedColumn<int>(
      'color_value', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _sortOrderMeta =
      const VerificationMeta('sortOrder');
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
      'sort_order', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _archivedAtMeta =
      const VerificationMeta('archivedAt');
  @override
  late final GeneratedColumn<DateTime> archivedAt = GeneratedColumn<DateTime>(
      'archived_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns =>
      [id, name, colorValue, sortOrder, createdAt, updatedAt, archivedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'subjects';
  @override
  VerificationContext validateIntegrity(Insertable<SubjectsTableData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('color_value')) {
      context.handle(
          _colorValueMeta,
          colorValue.isAcceptableOrUnknown(
              data['color_value']!, _colorValueMeta));
    } else if (isInserting) {
      context.missing(_colorValueMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(_sortOrderMeta,
          sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('archived_at')) {
      context.handle(
          _archivedAtMeta,
          archivedAt.isAcceptableOrUnknown(
              data['archived_at']!, _archivedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SubjectsTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SubjectsTableData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      colorValue: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}color_value'])!,
      sortOrder: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sort_order'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
      archivedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}archived_at']),
    );
  }

  @override
  $SubjectsTableTable createAlias(String alias) {
    return $SubjectsTableTable(attachedDatabase, alias);
  }
}

class SubjectsTableData extends DataClass
    implements Insertable<SubjectsTableData> {
  /// UUID string primary key
  final String id;

  /// Subject name (e.g. Matematika, Pemrograman)
  final String name;

  /// Color stored as integer value
  final int colorValue;

  /// User-defined display order
  final int sortOrder;

  /// UTC timestamps
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? archivedAt;
  const SubjectsTableData(
      {required this.id,
      required this.name,
      required this.colorValue,
      required this.sortOrder,
      required this.createdAt,
      required this.updatedAt,
      this.archivedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['color_value'] = Variable<int>(colorValue);
    map['sort_order'] = Variable<int>(sortOrder);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || archivedAt != null) {
      map['archived_at'] = Variable<DateTime>(archivedAt);
    }
    return map;
  }

  SubjectsTableCompanion toCompanion(bool nullToAbsent) {
    return SubjectsTableCompanion(
      id: Value(id),
      name: Value(name),
      colorValue: Value(colorValue),
      sortOrder: Value(sortOrder),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      archivedAt: archivedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(archivedAt),
    );
  }

  factory SubjectsTableData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SubjectsTableData(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      colorValue: serializer.fromJson<int>(json['colorValue']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      archivedAt: serializer.fromJson<DateTime?>(json['archivedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'colorValue': serializer.toJson<int>(colorValue),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'archivedAt': serializer.toJson<DateTime?>(archivedAt),
    };
  }

  SubjectsTableData copyWith(
          {String? id,
          String? name,
          int? colorValue,
          int? sortOrder,
          DateTime? createdAt,
          DateTime? updatedAt,
          Value<DateTime?> archivedAt = const Value.absent()}) =>
      SubjectsTableData(
        id: id ?? this.id,
        name: name ?? this.name,
        colorValue: colorValue ?? this.colorValue,
        sortOrder: sortOrder ?? this.sortOrder,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        archivedAt: archivedAt.present ? archivedAt.value : this.archivedAt,
      );
  SubjectsTableData copyWithCompanion(SubjectsTableCompanion data) {
    return SubjectsTableData(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      colorValue:
          data.colorValue.present ? data.colorValue.value : this.colorValue,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      archivedAt:
          data.archivedAt.present ? data.archivedAt.value : this.archivedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SubjectsTableData(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('colorValue: $colorValue, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('archivedAt: $archivedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, name, colorValue, sortOrder, createdAt, updatedAt, archivedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SubjectsTableData &&
          other.id == this.id &&
          other.name == this.name &&
          other.colorValue == this.colorValue &&
          other.sortOrder == this.sortOrder &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.archivedAt == this.archivedAt);
}

class SubjectsTableCompanion extends UpdateCompanion<SubjectsTableData> {
  final Value<String> id;
  final Value<String> name;
  final Value<int> colorValue;
  final Value<int> sortOrder;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> archivedAt;
  final Value<int> rowid;
  const SubjectsTableCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.colorValue = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.archivedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SubjectsTableCompanion.insert({
    required String id,
    required String name,
    required int colorValue,
    this.sortOrder = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.archivedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        name = Value(name),
        colorValue = Value(colorValue),
        createdAt = Value(createdAt),
        updatedAt = Value(updatedAt);
  static Insertable<SubjectsTableData> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? colorValue,
    Expression<int>? sortOrder,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? archivedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (colorValue != null) 'color_value': colorValue,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (archivedAt != null) 'archived_at': archivedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SubjectsTableCompanion copyWith(
      {Value<String>? id,
      Value<String>? name,
      Value<int>? colorValue,
      Value<int>? sortOrder,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt,
      Value<DateTime?>? archivedAt,
      Value<int>? rowid}) {
    return SubjectsTableCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      colorValue: colorValue ?? this.colorValue,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      archivedAt: archivedAt ?? this.archivedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (colorValue.present) {
      map['color_value'] = Variable<int>(colorValue.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (archivedAt.present) {
      map['archived_at'] = Variable<DateTime>(archivedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SubjectsTableCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('colorValue: $colorValue, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('archivedAt: $archivedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TasksTableTable extends TasksTable
    with TableInfo<$TasksTableTable, TasksTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TasksTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 300),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
      'note', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _subjectIdMeta =
      const VerificationMeta('subjectId');
  @override
  late final GeneratedColumn<String> subjectId = GeneratedColumn<String>(
      'subject_id', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES subjects (id)'));
  static const VerificationMeta _dueAtMeta = const VerificationMeta('dueAt');
  @override
  late final GeneratedColumn<DateTime> dueAt = GeneratedColumn<DateTime>(
      'due_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _priorityMeta =
      const VerificationMeta('priority');
  @override
  late final GeneratedColumn<int> priority = GeneratedColumn<int>(
      'priority', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _completedAtMeta =
      const VerificationMeta('completedAt');
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
      'completed_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _reminderOffsetMinutesMeta =
      const VerificationMeta('reminderOffsetMinutes');
  @override
  late final GeneratedColumn<int> reminderOffsetMinutes = GeneratedColumn<int>(
      'reminder_offset_minutes', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _notificationIdMeta =
      const VerificationMeta('notificationId');
  @override
  late final GeneratedColumn<int> notificationId = GeneratedColumn<int>(
      'notification_id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _syncStateMeta =
      const VerificationMeta('syncState');
  @override
  late final GeneratedColumn<int> syncState = GeneratedColumn<int>(
      'sync_state', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        title,
        note,
        subjectId,
        dueAt,
        priority,
        completedAt,
        reminderOffsetMinutes,
        notificationId,
        createdAt,
        updatedAt,
        deletedAt,
        syncState
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tasks';
  @override
  VerificationContext validateIntegrity(Insertable<TasksTableData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
          _noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('subject_id')) {
      context.handle(_subjectIdMeta,
          subjectId.isAcceptableOrUnknown(data['subject_id']!, _subjectIdMeta));
    }
    if (data.containsKey('due_at')) {
      context.handle(
          _dueAtMeta, dueAt.isAcceptableOrUnknown(data['due_at']!, _dueAtMeta));
    }
    if (data.containsKey('priority')) {
      context.handle(_priorityMeta,
          priority.isAcceptableOrUnknown(data['priority']!, _priorityMeta));
    }
    if (data.containsKey('completed_at')) {
      context.handle(
          _completedAtMeta,
          completedAt.isAcceptableOrUnknown(
              data['completed_at']!, _completedAtMeta));
    }
    if (data.containsKey('reminder_offset_minutes')) {
      context.handle(
          _reminderOffsetMinutesMeta,
          reminderOffsetMinutes.isAcceptableOrUnknown(
              data['reminder_offset_minutes']!, _reminderOffsetMinutesMeta));
    }
    if (data.containsKey('notification_id')) {
      context.handle(
          _notificationIdMeta,
          notificationId.isAcceptableOrUnknown(
              data['notification_id']!, _notificationIdMeta));
    } else if (isInserting) {
      context.missing(_notificationIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('sync_state')) {
      context.handle(_syncStateMeta,
          syncState.isAcceptableOrUnknown(data['sync_state']!, _syncStateMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TasksTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TasksTableData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      note: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}note']),
      subjectId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}subject_id']),
      dueAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}due_at']),
      priority: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}priority'])!,
      completedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}completed_at']),
      reminderOffsetMinutes: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}reminder_offset_minutes']),
      notificationId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}notification_id'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at']),
      syncState: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sync_state'])!,
    );
  }

  @override
  $TasksTableTable createAlias(String alias) {
    return $TasksTableTable(attachedDatabase, alias);
  }
}

class TasksTableData extends DataClass implements Insertable<TasksTableData> {
  /// UUID string primary key
  final String id;

  /// Task title
  final String title;

  /// Optional description/notes
  final String? note;

  /// Optional foreign key to subjects
  final String? subjectId;

  /// Due date and time (stored in UTC)
  final DateTime? dueAt;

  /// Priority: 0 = normal, 1 = important, 2 = urgent
  final int priority;

  /// Completion timestamp (stored in UTC)
  final DateTime? completedAt;

  /// Reminder offset in minutes before [dueAt]
  final int? reminderOffsetMinutes;

  /// Unique notification ID for Android alarms
  final int notificationId;

  /// Timestamps & soft-delete
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  /// Sync state: 0 = clean, 1 = pending sync, 2 = error
  final int syncState;
  const TasksTableData(
      {required this.id,
      required this.title,
      this.note,
      this.subjectId,
      this.dueAt,
      required this.priority,
      this.completedAt,
      this.reminderOffsetMinutes,
      required this.notificationId,
      required this.createdAt,
      required this.updatedAt,
      this.deletedAt,
      required this.syncState});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || subjectId != null) {
      map['subject_id'] = Variable<String>(subjectId);
    }
    if (!nullToAbsent || dueAt != null) {
      map['due_at'] = Variable<DateTime>(dueAt);
    }
    map['priority'] = Variable<int>(priority);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    if (!nullToAbsent || reminderOffsetMinutes != null) {
      map['reminder_offset_minutes'] = Variable<int>(reminderOffsetMinutes);
    }
    map['notification_id'] = Variable<int>(notificationId);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['sync_state'] = Variable<int>(syncState);
    return map;
  }

  TasksTableCompanion toCompanion(bool nullToAbsent) {
    return TasksTableCompanion(
      id: Value(id),
      title: Value(title),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      subjectId: subjectId == null && nullToAbsent
          ? const Value.absent()
          : Value(subjectId),
      dueAt:
          dueAt == null && nullToAbsent ? const Value.absent() : Value(dueAt),
      priority: Value(priority),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      reminderOffsetMinutes: reminderOffsetMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(reminderOffsetMinutes),
      notificationId: Value(notificationId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      syncState: Value(syncState),
    );
  }

  factory TasksTableData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TasksTableData(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      note: serializer.fromJson<String?>(json['note']),
      subjectId: serializer.fromJson<String?>(json['subjectId']),
      dueAt: serializer.fromJson<DateTime?>(json['dueAt']),
      priority: serializer.fromJson<int>(json['priority']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      reminderOffsetMinutes:
          serializer.fromJson<int?>(json['reminderOffsetMinutes']),
      notificationId: serializer.fromJson<int>(json['notificationId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      syncState: serializer.fromJson<int>(json['syncState']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'note': serializer.toJson<String?>(note),
      'subjectId': serializer.toJson<String?>(subjectId),
      'dueAt': serializer.toJson<DateTime?>(dueAt),
      'priority': serializer.toJson<int>(priority),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'reminderOffsetMinutes': serializer.toJson<int?>(reminderOffsetMinutes),
      'notificationId': serializer.toJson<int>(notificationId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'syncState': serializer.toJson<int>(syncState),
    };
  }

  TasksTableData copyWith(
          {String? id,
          String? title,
          Value<String?> note = const Value.absent(),
          Value<String?> subjectId = const Value.absent(),
          Value<DateTime?> dueAt = const Value.absent(),
          int? priority,
          Value<DateTime?> completedAt = const Value.absent(),
          Value<int?> reminderOffsetMinutes = const Value.absent(),
          int? notificationId,
          DateTime? createdAt,
          DateTime? updatedAt,
          Value<DateTime?> deletedAt = const Value.absent(),
          int? syncState}) =>
      TasksTableData(
        id: id ?? this.id,
        title: title ?? this.title,
        note: note.present ? note.value : this.note,
        subjectId: subjectId.present ? subjectId.value : this.subjectId,
        dueAt: dueAt.present ? dueAt.value : this.dueAt,
        priority: priority ?? this.priority,
        completedAt: completedAt.present ? completedAt.value : this.completedAt,
        reminderOffsetMinutes: reminderOffsetMinutes.present
            ? reminderOffsetMinutes.value
            : this.reminderOffsetMinutes,
        notificationId: notificationId ?? this.notificationId,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        syncState: syncState ?? this.syncState,
      );
  TasksTableData copyWithCompanion(TasksTableCompanion data) {
    return TasksTableData(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      note: data.note.present ? data.note.value : this.note,
      subjectId: data.subjectId.present ? data.subjectId.value : this.subjectId,
      dueAt: data.dueAt.present ? data.dueAt.value : this.dueAt,
      priority: data.priority.present ? data.priority.value : this.priority,
      completedAt:
          data.completedAt.present ? data.completedAt.value : this.completedAt,
      reminderOffsetMinutes: data.reminderOffsetMinutes.present
          ? data.reminderOffsetMinutes.value
          : this.reminderOffsetMinutes,
      notificationId: data.notificationId.present
          ? data.notificationId.value
          : this.notificationId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TasksTableData(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('note: $note, ')
          ..write('subjectId: $subjectId, ')
          ..write('dueAt: $dueAt, ')
          ..write('priority: $priority, ')
          ..write('completedAt: $completedAt, ')
          ..write('reminderOffsetMinutes: $reminderOffsetMinutes, ')
          ..write('notificationId: $notificationId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState')
          ..write(')'))
        .toString();
  }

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
      createdAt,
      updatedAt,
      deletedAt,
      syncState);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TasksTableData &&
          other.id == this.id &&
          other.title == this.title &&
          other.note == this.note &&
          other.subjectId == this.subjectId &&
          other.dueAt == this.dueAt &&
          other.priority == this.priority &&
          other.completedAt == this.completedAt &&
          other.reminderOffsetMinutes == this.reminderOffsetMinutes &&
          other.notificationId == this.notificationId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.syncState == this.syncState);
}

class TasksTableCompanion extends UpdateCompanion<TasksTableData> {
  final Value<String> id;
  final Value<String> title;
  final Value<String?> note;
  final Value<String?> subjectId;
  final Value<DateTime?> dueAt;
  final Value<int> priority;
  final Value<DateTime?> completedAt;
  final Value<int?> reminderOffsetMinutes;
  final Value<int> notificationId;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> syncState;
  final Value<int> rowid;
  const TasksTableCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.note = const Value.absent(),
    this.subjectId = const Value.absent(),
    this.dueAt = const Value.absent(),
    this.priority = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.reminderOffsetMinutes = const Value.absent(),
    this.notificationId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TasksTableCompanion.insert({
    required String id,
    required String title,
    this.note = const Value.absent(),
    this.subjectId = const Value.absent(),
    this.dueAt = const Value.absent(),
    this.priority = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.reminderOffsetMinutes = const Value.absent(),
    required int notificationId,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        title = Value(title),
        notificationId = Value(notificationId),
        createdAt = Value(createdAt),
        updatedAt = Value(updatedAt);
  static Insertable<TasksTableData> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? note,
    Expression<String>? subjectId,
    Expression<DateTime>? dueAt,
    Expression<int>? priority,
    Expression<DateTime>? completedAt,
    Expression<int>? reminderOffsetMinutes,
    Expression<int>? notificationId,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? syncState,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (note != null) 'note': note,
      if (subjectId != null) 'subject_id': subjectId,
      if (dueAt != null) 'due_at': dueAt,
      if (priority != null) 'priority': priority,
      if (completedAt != null) 'completed_at': completedAt,
      if (reminderOffsetMinutes != null)
        'reminder_offset_minutes': reminderOffsetMinutes,
      if (notificationId != null) 'notification_id': notificationId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (syncState != null) 'sync_state': syncState,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TasksTableCompanion copyWith(
      {Value<String>? id,
      Value<String>? title,
      Value<String?>? note,
      Value<String?>? subjectId,
      Value<DateTime?>? dueAt,
      Value<int>? priority,
      Value<DateTime?>? completedAt,
      Value<int?>? reminderOffsetMinutes,
      Value<int>? notificationId,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt,
      Value<DateTime?>? deletedAt,
      Value<int>? syncState,
      Value<int>? rowid}) {
    return TasksTableCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      note: note ?? this.note,
      subjectId: subjectId ?? this.subjectId,
      dueAt: dueAt ?? this.dueAt,
      priority: priority ?? this.priority,
      completedAt: completedAt ?? this.completedAt,
      reminderOffsetMinutes:
          reminderOffsetMinutes ?? this.reminderOffsetMinutes,
      notificationId: notificationId ?? this.notificationId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      syncState: syncState ?? this.syncState,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (subjectId.present) {
      map['subject_id'] = Variable<String>(subjectId.value);
    }
    if (dueAt.present) {
      map['due_at'] = Variable<DateTime>(dueAt.value);
    }
    if (priority.present) {
      map['priority'] = Variable<int>(priority.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (reminderOffsetMinutes.present) {
      map['reminder_offset_minutes'] =
          Variable<int>(reminderOffsetMinutes.value);
    }
    if (notificationId.present) {
      map['notification_id'] = Variable<int>(notificationId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (syncState.present) {
      map['sync_state'] = Variable<int>(syncState.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TasksTableCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('note: $note, ')
          ..write('subjectId: $subjectId, ')
          ..write('dueAt: $dueAt, ')
          ..write('priority: $priority, ')
          ..write('completedAt: $completedAt, ')
          ..write('reminderOffsetMinutes: $reminderOffsetMinutes, ')
          ..write('notificationId: $notificationId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SubtasksTableTable extends SubtasksTable
    with TableInfo<$SubtasksTableTable, SubtasksTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SubtasksTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  @override
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
      'task_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES tasks (id) ON DELETE CASCADE'));
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 200),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _isDoneMeta = const VerificationMeta('isDone');
  @override
  late final GeneratedColumn<bool> isDone = GeneratedColumn<bool>(
      'is_done', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_done" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _sortOrderMeta =
      const VerificationMeta('sortOrder');
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
      'sort_order', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  List<GeneratedColumn> get $columns => [id, taskId, title, isDone, sortOrder];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'subtasks';
  @override
  VerificationContext validateIntegrity(Insertable<SubtasksTableData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('task_id')) {
      context.handle(_taskIdMeta,
          taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta));
    } else if (isInserting) {
      context.missing(_taskIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('is_done')) {
      context.handle(_isDoneMeta,
          isDone.isAcceptableOrUnknown(data['is_done']!, _isDoneMeta));
    }
    if (data.containsKey('sort_order')) {
      context.handle(_sortOrderMeta,
          sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SubtasksTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SubtasksTableData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      taskId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}task_id'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      isDone: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_done'])!,
      sortOrder: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sort_order'])!,
    );
  }

  @override
  $SubtasksTableTable createAlias(String alias) {
    return $SubtasksTableTable(attachedDatabase, alias);
  }
}

class SubtasksTableData extends DataClass
    implements Insertable<SubtasksTableData> {
  /// UUID string primary key
  final String id;

  /// Foreign key to parent task (cascade delete)
  final String taskId;

  /// Subtask title
  final String title;

  /// Completion state
  final bool isDone;

  /// Display sort order
  final int sortOrder;
  const SubtasksTableData(
      {required this.id,
      required this.taskId,
      required this.title,
      required this.isDone,
      required this.sortOrder});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['task_id'] = Variable<String>(taskId);
    map['title'] = Variable<String>(title);
    map['is_done'] = Variable<bool>(isDone);
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  SubtasksTableCompanion toCompanion(bool nullToAbsent) {
    return SubtasksTableCompanion(
      id: Value(id),
      taskId: Value(taskId),
      title: Value(title),
      isDone: Value(isDone),
      sortOrder: Value(sortOrder),
    );
  }

  factory SubtasksTableData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SubtasksTableData(
      id: serializer.fromJson<String>(json['id']),
      taskId: serializer.fromJson<String>(json['taskId']),
      title: serializer.fromJson<String>(json['title']),
      isDone: serializer.fromJson<bool>(json['isDone']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'taskId': serializer.toJson<String>(taskId),
      'title': serializer.toJson<String>(title),
      'isDone': serializer.toJson<bool>(isDone),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  SubtasksTableData copyWith(
          {String? id,
          String? taskId,
          String? title,
          bool? isDone,
          int? sortOrder}) =>
      SubtasksTableData(
        id: id ?? this.id,
        taskId: taskId ?? this.taskId,
        title: title ?? this.title,
        isDone: isDone ?? this.isDone,
        sortOrder: sortOrder ?? this.sortOrder,
      );
  SubtasksTableData copyWithCompanion(SubtasksTableCompanion data) {
    return SubtasksTableData(
      id: data.id.present ? data.id.value : this.id,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      title: data.title.present ? data.title.value : this.title,
      isDone: data.isDone.present ? data.isDone.value : this.isDone,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SubtasksTableData(')
          ..write('id: $id, ')
          ..write('taskId: $taskId, ')
          ..write('title: $title, ')
          ..write('isDone: $isDone, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, taskId, title, isDone, sortOrder);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SubtasksTableData &&
          other.id == this.id &&
          other.taskId == this.taskId &&
          other.title == this.title &&
          other.isDone == this.isDone &&
          other.sortOrder == this.sortOrder);
}

class SubtasksTableCompanion extends UpdateCompanion<SubtasksTableData> {
  final Value<String> id;
  final Value<String> taskId;
  final Value<String> title;
  final Value<bool> isDone;
  final Value<int> sortOrder;
  final Value<int> rowid;
  const SubtasksTableCompanion({
    this.id = const Value.absent(),
    this.taskId = const Value.absent(),
    this.title = const Value.absent(),
    this.isDone = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SubtasksTableCompanion.insert({
    required String id,
    required String taskId,
    required String title,
    this.isDone = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        taskId = Value(taskId),
        title = Value(title);
  static Insertable<SubtasksTableData> custom({
    Expression<String>? id,
    Expression<String>? taskId,
    Expression<String>? title,
    Expression<bool>? isDone,
    Expression<int>? sortOrder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (taskId != null) 'task_id': taskId,
      if (title != null) 'title': title,
      if (isDone != null) 'is_done': isDone,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SubtasksTableCompanion copyWith(
      {Value<String>? id,
      Value<String>? taskId,
      Value<String>? title,
      Value<bool>? isDone,
      Value<int>? sortOrder,
      Value<int>? rowid}) {
    return SubtasksTableCompanion(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      title: title ?? this.title,
      isDone: isDone ?? this.isDone,
      sortOrder: sortOrder ?? this.sortOrder,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (isDone.present) {
      map['is_done'] = Variable<bool>(isDone.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SubtasksTableCompanion(')
          ..write('id: $id, ')
          ..write('taskId: $taskId, ')
          ..write('title: $title, ')
          ..write('isDone: $isDone, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FocusSchedulesTableTable extends FocusSchedulesTable
    with TableInfo<$FocusSchedulesTableTable, FocusSchedulesTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FocusSchedulesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 100),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _daysMaskMeta =
      const VerificationMeta('daysMask');
  @override
  late final GeneratedColumn<int> daysMask = GeneratedColumn<int>(
      'days_mask', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(31));
  static const VerificationMeta _startMinutesMeta =
      const VerificationMeta('startMinutes');
  @override
  late final GeneratedColumn<int> startMinutes = GeneratedColumn<int>(
      'start_minutes', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _endMinutesMeta =
      const VerificationMeta('endMinutes');
  @override
  late final GeneratedColumn<int> endMinutes = GeneratedColumn<int>(
      'end_minutes', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _isEnabledMeta =
      const VerificationMeta('isEnabled');
  @override
  late final GeneratedColumn<bool> isEnabled = GeneratedColumn<bool>(
      'is_enabled', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_enabled" IN (0, 1))'),
      defaultValue: const Constant(true));
  static const VerificationMeta _blockedPackagesJsonMeta =
      const VerificationMeta('blockedPackagesJson');
  @override
  late final GeneratedColumn<String> blockedPackagesJson =
      GeneratedColumn<String>('blocked_packages_json', aliasedName, false,
          type: DriftSqlType.string,
          requiredDuringInsert: false,
          defaultValue: const Constant('[]'));
  static const VerificationMeta _allowedPackagesJsonMeta =
      const VerificationMeta('allowedPackagesJson');
  @override
  late final GeneratedColumn<String> allowedPackagesJson =
      GeneratedColumn<String>('allowed_packages_json', aliasedName, false,
          type: DriftSqlType.string,
          requiredDuringInsert: false,
          defaultValue: const Constant('[]'));
  static const VerificationMeta _notifyBeforeMinutesMeta =
      const VerificationMeta('notifyBeforeMinutes');
  @override
  late final GeneratedColumn<int> notifyBeforeMinutes = GeneratedColumn<int>(
      'notify_before_minutes', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(5));
  static const VerificationMeta _colorValueMeta =
      const VerificationMeta('colorValue');
  @override
  late final GeneratedColumn<int> colorValue = GeneratedColumn<int>(
      'color_value', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0xFF8DB8A0));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _syncStateMeta =
      const VerificationMeta('syncState');
  @override
  late final GeneratedColumn<int> syncState = GeneratedColumn<int>(
      'sync_state', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        name,
        daysMask,
        startMinutes,
        endMinutes,
        isEnabled,
        blockedPackagesJson,
        allowedPackagesJson,
        notifyBeforeMinutes,
        colorValue,
        createdAt,
        updatedAt,
        deletedAt,
        syncState
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'focus_schedules';
  @override
  VerificationContext validateIntegrity(
      Insertable<FocusSchedulesTableData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('days_mask')) {
      context.handle(_daysMaskMeta,
          daysMask.isAcceptableOrUnknown(data['days_mask']!, _daysMaskMeta));
    }
    if (data.containsKey('start_minutes')) {
      context.handle(
          _startMinutesMeta,
          startMinutes.isAcceptableOrUnknown(
              data['start_minutes']!, _startMinutesMeta));
    } else if (isInserting) {
      context.missing(_startMinutesMeta);
    }
    if (data.containsKey('end_minutes')) {
      context.handle(
          _endMinutesMeta,
          endMinutes.isAcceptableOrUnknown(
              data['end_minutes']!, _endMinutesMeta));
    } else if (isInserting) {
      context.missing(_endMinutesMeta);
    }
    if (data.containsKey('is_enabled')) {
      context.handle(_isEnabledMeta,
          isEnabled.isAcceptableOrUnknown(data['is_enabled']!, _isEnabledMeta));
    }
    if (data.containsKey('blocked_packages_json')) {
      context.handle(
          _blockedPackagesJsonMeta,
          blockedPackagesJson.isAcceptableOrUnknown(
              data['blocked_packages_json']!, _blockedPackagesJsonMeta));
    }
    if (data.containsKey('allowed_packages_json')) {
      context.handle(
          _allowedPackagesJsonMeta,
          allowedPackagesJson.isAcceptableOrUnknown(
              data['allowed_packages_json']!, _allowedPackagesJsonMeta));
    }
    if (data.containsKey('notify_before_minutes')) {
      context.handle(
          _notifyBeforeMinutesMeta,
          notifyBeforeMinutes.isAcceptableOrUnknown(
              data['notify_before_minutes']!, _notifyBeforeMinutesMeta));
    }
    if (data.containsKey('color_value')) {
      context.handle(
          _colorValueMeta,
          colorValue.isAcceptableOrUnknown(
              data['color_value']!, _colorValueMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('sync_state')) {
      context.handle(_syncStateMeta,
          syncState.isAcceptableOrUnknown(data['sync_state']!, _syncStateMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FocusSchedulesTableData map(Map<String, dynamic> data,
      {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FocusSchedulesTableData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      daysMask: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}days_mask'])!,
      startMinutes: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}start_minutes'])!,
      endMinutes: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}end_minutes'])!,
      isEnabled: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_enabled'])!,
      blockedPackagesJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}blocked_packages_json'])!,
      allowedPackagesJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}allowed_packages_json'])!,
      notifyBeforeMinutes: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}notify_before_minutes'])!,
      colorValue: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}color_value'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at']),
      syncState: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sync_state'])!,
    );
  }

  @override
  $FocusSchedulesTableTable createAlias(String alias) {
    return $FocusSchedulesTableTable(attachedDatabase, alias);
  }
}

class FocusSchedulesTableData extends DataClass
    implements Insertable<FocusSchedulesTableData> {
  /// UUID string primary key
  final String id;

  /// User-facing schedule name (e.g. "Belajar Malam", "Ujian SMK")
  final String name;

  /// Bitmask of active ISO weekdays (bit 0 = Mon .. bit 6 = Sun, default Mon-Fri = 31)
  final int daysMask;

  /// Start time in minutes since local midnight (0..1439)
  final int startMinutes;

  /// End time in minutes since local midnight (0..1439)
  final int endMinutes;

  /// Whether automatic activation is enabled
  final bool isEnabled;

  /// Optional per-schedule JSON list of additional blocked package IDs
  final String blockedPackagesJson;

  /// Optional per-schedule JSON list of exception/allowed package IDs
  final String allowedPackagesJson;

  /// Minutes before start to fire a reminder notification (0 disables pre-start alert)
  final int notifyBeforeMinutes;

  /// ARGB accent color value from Humint subject palette
  final int colorValue;

  /// Timestamps & soft-delete
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  /// Sync state: 0 = clean, 1 = pending sync, 2 = error
  final int syncState;
  const FocusSchedulesTableData(
      {required this.id,
      required this.name,
      required this.daysMask,
      required this.startMinutes,
      required this.endMinutes,
      required this.isEnabled,
      required this.blockedPackagesJson,
      required this.allowedPackagesJson,
      required this.notifyBeforeMinutes,
      required this.colorValue,
      required this.createdAt,
      required this.updatedAt,
      this.deletedAt,
      required this.syncState});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['days_mask'] = Variable<int>(daysMask);
    map['start_minutes'] = Variable<int>(startMinutes);
    map['end_minutes'] = Variable<int>(endMinutes);
    map['is_enabled'] = Variable<bool>(isEnabled);
    map['blocked_packages_json'] = Variable<String>(blockedPackagesJson);
    map['allowed_packages_json'] = Variable<String>(allowedPackagesJson);
    map['notify_before_minutes'] = Variable<int>(notifyBeforeMinutes);
    map['color_value'] = Variable<int>(colorValue);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['sync_state'] = Variable<int>(syncState);
    return map;
  }

  FocusSchedulesTableCompanion toCompanion(bool nullToAbsent) {
    return FocusSchedulesTableCompanion(
      id: Value(id),
      name: Value(name),
      daysMask: Value(daysMask),
      startMinutes: Value(startMinutes),
      endMinutes: Value(endMinutes),
      isEnabled: Value(isEnabled),
      blockedPackagesJson: Value(blockedPackagesJson),
      allowedPackagesJson: Value(allowedPackagesJson),
      notifyBeforeMinutes: Value(notifyBeforeMinutes),
      colorValue: Value(colorValue),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      syncState: Value(syncState),
    );
  }

  factory FocusSchedulesTableData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FocusSchedulesTableData(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      daysMask: serializer.fromJson<int>(json['daysMask']),
      startMinutes: serializer.fromJson<int>(json['startMinutes']),
      endMinutes: serializer.fromJson<int>(json['endMinutes']),
      isEnabled: serializer.fromJson<bool>(json['isEnabled']),
      blockedPackagesJson:
          serializer.fromJson<String>(json['blockedPackagesJson']),
      allowedPackagesJson:
          serializer.fromJson<String>(json['allowedPackagesJson']),
      notifyBeforeMinutes:
          serializer.fromJson<int>(json['notifyBeforeMinutes']),
      colorValue: serializer.fromJson<int>(json['colorValue']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      syncState: serializer.fromJson<int>(json['syncState']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'daysMask': serializer.toJson<int>(daysMask),
      'startMinutes': serializer.toJson<int>(startMinutes),
      'endMinutes': serializer.toJson<int>(endMinutes),
      'isEnabled': serializer.toJson<bool>(isEnabled),
      'blockedPackagesJson': serializer.toJson<String>(blockedPackagesJson),
      'allowedPackagesJson': serializer.toJson<String>(allowedPackagesJson),
      'notifyBeforeMinutes': serializer.toJson<int>(notifyBeforeMinutes),
      'colorValue': serializer.toJson<int>(colorValue),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'syncState': serializer.toJson<int>(syncState),
    };
  }

  FocusSchedulesTableData copyWith(
          {String? id,
          String? name,
          int? daysMask,
          int? startMinutes,
          int? endMinutes,
          bool? isEnabled,
          String? blockedPackagesJson,
          String? allowedPackagesJson,
          int? notifyBeforeMinutes,
          int? colorValue,
          DateTime? createdAt,
          DateTime? updatedAt,
          Value<DateTime?> deletedAt = const Value.absent(),
          int? syncState}) =>
      FocusSchedulesTableData(
        id: id ?? this.id,
        name: name ?? this.name,
        daysMask: daysMask ?? this.daysMask,
        startMinutes: startMinutes ?? this.startMinutes,
        endMinutes: endMinutes ?? this.endMinutes,
        isEnabled: isEnabled ?? this.isEnabled,
        blockedPackagesJson: blockedPackagesJson ?? this.blockedPackagesJson,
        allowedPackagesJson: allowedPackagesJson ?? this.allowedPackagesJson,
        notifyBeforeMinutes: notifyBeforeMinutes ?? this.notifyBeforeMinutes,
        colorValue: colorValue ?? this.colorValue,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        syncState: syncState ?? this.syncState,
      );
  FocusSchedulesTableData copyWithCompanion(FocusSchedulesTableCompanion data) {
    return FocusSchedulesTableData(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      daysMask: data.daysMask.present ? data.daysMask.value : this.daysMask,
      startMinutes: data.startMinutes.present
          ? data.startMinutes.value
          : this.startMinutes,
      endMinutes:
          data.endMinutes.present ? data.endMinutes.value : this.endMinutes,
      isEnabled: data.isEnabled.present ? data.isEnabled.value : this.isEnabled,
      blockedPackagesJson: data.blockedPackagesJson.present
          ? data.blockedPackagesJson.value
          : this.blockedPackagesJson,
      allowedPackagesJson: data.allowedPackagesJson.present
          ? data.allowedPackagesJson.value
          : this.allowedPackagesJson,
      notifyBeforeMinutes: data.notifyBeforeMinutes.present
          ? data.notifyBeforeMinutes.value
          : this.notifyBeforeMinutes,
      colorValue:
          data.colorValue.present ? data.colorValue.value : this.colorValue,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FocusSchedulesTableData(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('daysMask: $daysMask, ')
          ..write('startMinutes: $startMinutes, ')
          ..write('endMinutes: $endMinutes, ')
          ..write('isEnabled: $isEnabled, ')
          ..write('blockedPackagesJson: $blockedPackagesJson, ')
          ..write('allowedPackagesJson: $allowedPackagesJson, ')
          ..write('notifyBeforeMinutes: $notifyBeforeMinutes, ')
          ..write('colorValue: $colorValue, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      name,
      daysMask,
      startMinutes,
      endMinutes,
      isEnabled,
      blockedPackagesJson,
      allowedPackagesJson,
      notifyBeforeMinutes,
      colorValue,
      createdAt,
      updatedAt,
      deletedAt,
      syncState);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FocusSchedulesTableData &&
          other.id == this.id &&
          other.name == this.name &&
          other.daysMask == this.daysMask &&
          other.startMinutes == this.startMinutes &&
          other.endMinutes == this.endMinutes &&
          other.isEnabled == this.isEnabled &&
          other.blockedPackagesJson == this.blockedPackagesJson &&
          other.allowedPackagesJson == this.allowedPackagesJson &&
          other.notifyBeforeMinutes == this.notifyBeforeMinutes &&
          other.colorValue == this.colorValue &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.syncState == this.syncState);
}

class FocusSchedulesTableCompanion
    extends UpdateCompanion<FocusSchedulesTableData> {
  final Value<String> id;
  final Value<String> name;
  final Value<int> daysMask;
  final Value<int> startMinutes;
  final Value<int> endMinutes;
  final Value<bool> isEnabled;
  final Value<String> blockedPackagesJson;
  final Value<String> allowedPackagesJson;
  final Value<int> notifyBeforeMinutes;
  final Value<int> colorValue;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> syncState;
  final Value<int> rowid;
  const FocusSchedulesTableCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.daysMask = const Value.absent(),
    this.startMinutes = const Value.absent(),
    this.endMinutes = const Value.absent(),
    this.isEnabled = const Value.absent(),
    this.blockedPackagesJson = const Value.absent(),
    this.allowedPackagesJson = const Value.absent(),
    this.notifyBeforeMinutes = const Value.absent(),
    this.colorValue = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FocusSchedulesTableCompanion.insert({
    required String id,
    required String name,
    this.daysMask = const Value.absent(),
    required int startMinutes,
    required int endMinutes,
    this.isEnabled = const Value.absent(),
    this.blockedPackagesJson = const Value.absent(),
    this.allowedPackagesJson = const Value.absent(),
    this.notifyBeforeMinutes = const Value.absent(),
    this.colorValue = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        name = Value(name),
        startMinutes = Value(startMinutes),
        endMinutes = Value(endMinutes),
        createdAt = Value(createdAt),
        updatedAt = Value(updatedAt);
  static Insertable<FocusSchedulesTableData> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? daysMask,
    Expression<int>? startMinutes,
    Expression<int>? endMinutes,
    Expression<bool>? isEnabled,
    Expression<String>? blockedPackagesJson,
    Expression<String>? allowedPackagesJson,
    Expression<int>? notifyBeforeMinutes,
    Expression<int>? colorValue,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? syncState,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (daysMask != null) 'days_mask': daysMask,
      if (startMinutes != null) 'start_minutes': startMinutes,
      if (endMinutes != null) 'end_minutes': endMinutes,
      if (isEnabled != null) 'is_enabled': isEnabled,
      if (blockedPackagesJson != null)
        'blocked_packages_json': blockedPackagesJson,
      if (allowedPackagesJson != null)
        'allowed_packages_json': allowedPackagesJson,
      if (notifyBeforeMinutes != null)
        'notify_before_minutes': notifyBeforeMinutes,
      if (colorValue != null) 'color_value': colorValue,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (syncState != null) 'sync_state': syncState,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FocusSchedulesTableCompanion copyWith(
      {Value<String>? id,
      Value<String>? name,
      Value<int>? daysMask,
      Value<int>? startMinutes,
      Value<int>? endMinutes,
      Value<bool>? isEnabled,
      Value<String>? blockedPackagesJson,
      Value<String>? allowedPackagesJson,
      Value<int>? notifyBeforeMinutes,
      Value<int>? colorValue,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt,
      Value<DateTime?>? deletedAt,
      Value<int>? syncState,
      Value<int>? rowid}) {
    return FocusSchedulesTableCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      daysMask: daysMask ?? this.daysMask,
      startMinutes: startMinutes ?? this.startMinutes,
      endMinutes: endMinutes ?? this.endMinutes,
      isEnabled: isEnabled ?? this.isEnabled,
      blockedPackagesJson: blockedPackagesJson ?? this.blockedPackagesJson,
      allowedPackagesJson: allowedPackagesJson ?? this.allowedPackagesJson,
      notifyBeforeMinutes: notifyBeforeMinutes ?? this.notifyBeforeMinutes,
      colorValue: colorValue ?? this.colorValue,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      syncState: syncState ?? this.syncState,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (daysMask.present) {
      map['days_mask'] = Variable<int>(daysMask.value);
    }
    if (startMinutes.present) {
      map['start_minutes'] = Variable<int>(startMinutes.value);
    }
    if (endMinutes.present) {
      map['end_minutes'] = Variable<int>(endMinutes.value);
    }
    if (isEnabled.present) {
      map['is_enabled'] = Variable<bool>(isEnabled.value);
    }
    if (blockedPackagesJson.present) {
      map['blocked_packages_json'] =
          Variable<String>(blockedPackagesJson.value);
    }
    if (allowedPackagesJson.present) {
      map['allowed_packages_json'] =
          Variable<String>(allowedPackagesJson.value);
    }
    if (notifyBeforeMinutes.present) {
      map['notify_before_minutes'] = Variable<int>(notifyBeforeMinutes.value);
    }
    if (colorValue.present) {
      map['color_value'] = Variable<int>(colorValue.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (syncState.present) {
      map['sync_state'] = Variable<int>(syncState.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FocusSchedulesTableCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('daysMask: $daysMask, ')
          ..write('startMinutes: $startMinutes, ')
          ..write('endMinutes: $endMinutes, ')
          ..write('isEnabled: $isEnabled, ')
          ..write('blockedPackagesJson: $blockedPackagesJson, ')
          ..write('allowedPackagesJson: $allowedPackagesJson, ')
          ..write('notifyBeforeMinutes: $notifyBeforeMinutes, ')
          ..write('colorValue: $colorValue, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FocusAppRulesTableTable extends FocusAppRulesTable
    with TableInfo<$FocusAppRulesTableTable, FocusAppRulesTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FocusAppRulesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _packageIdMeta =
      const VerificationMeta('packageId');
  @override
  late final GeneratedColumn<String> packageId = GeneratedColumn<String>(
      'package_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _appNameMeta =
      const VerificationMeta('appName');
  @override
  late final GeneratedColumn<String> appName = GeneratedColumn<String>(
      'app_name', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 120),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _ruleTypeMeta =
      const VerificationMeta('ruleType');
  @override
  late final GeneratedColumn<int> ruleType = GeneratedColumn<int>(
      'rule_type', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _isSystemPresetMeta =
      const VerificationMeta('isSystemPreset');
  @override
  late final GeneratedColumn<bool> isSystemPreset = GeneratedColumn<bool>(
      'is_system_preset', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("is_system_preset" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [packageId, appName, ruleType, isSystemPreset, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'focus_app_rules';
  @override
  VerificationContext validateIntegrity(
      Insertable<FocusAppRulesTableData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('package_id')) {
      context.handle(_packageIdMeta,
          packageId.isAcceptableOrUnknown(data['package_id']!, _packageIdMeta));
    } else if (isInserting) {
      context.missing(_packageIdMeta);
    }
    if (data.containsKey('app_name')) {
      context.handle(_appNameMeta,
          appName.isAcceptableOrUnknown(data['app_name']!, _appNameMeta));
    } else if (isInserting) {
      context.missing(_appNameMeta);
    }
    if (data.containsKey('rule_type')) {
      context.handle(_ruleTypeMeta,
          ruleType.isAcceptableOrUnknown(data['rule_type']!, _ruleTypeMeta));
    } else if (isInserting) {
      context.missing(_ruleTypeMeta);
    }
    if (data.containsKey('is_system_preset')) {
      context.handle(
          _isSystemPresetMeta,
          isSystemPreset.isAcceptableOrUnknown(
              data['is_system_preset']!, _isSystemPresetMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {packageId};
  @override
  FocusAppRulesTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FocusAppRulesTableData(
      packageId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}package_id'])!,
      appName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}app_name'])!,
      ruleType: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}rule_type'])!,
      isSystemPreset: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_system_preset'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $FocusAppRulesTableTable createAlias(String alias) {
    return $FocusAppRulesTableTable(attachedDatabase, alias);
  }
}

class FocusAppRulesTableData extends DataClass
    implements Insertable<FocusAppRulesTableData> {
  /// Package identifier (Android packageName or iOS bundle/preset identifier)
  final String packageId;

  /// Display name of the app
  final String appName;

  /// 0 = blocked, 1 = allowedException
  final int ruleType;

  /// Whether this entry came from a curated preset
  final bool isSystemPreset;

  /// Last update timestamp (stored in UTC)
  final DateTime updatedAt;
  const FocusAppRulesTableData(
      {required this.packageId,
      required this.appName,
      required this.ruleType,
      required this.isSystemPreset,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['package_id'] = Variable<String>(packageId);
    map['app_name'] = Variable<String>(appName);
    map['rule_type'] = Variable<int>(ruleType);
    map['is_system_preset'] = Variable<bool>(isSystemPreset);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  FocusAppRulesTableCompanion toCompanion(bool nullToAbsent) {
    return FocusAppRulesTableCompanion(
      packageId: Value(packageId),
      appName: Value(appName),
      ruleType: Value(ruleType),
      isSystemPreset: Value(isSystemPreset),
      updatedAt: Value(updatedAt),
    );
  }

  factory FocusAppRulesTableData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FocusAppRulesTableData(
      packageId: serializer.fromJson<String>(json['packageId']),
      appName: serializer.fromJson<String>(json['appName']),
      ruleType: serializer.fromJson<int>(json['ruleType']),
      isSystemPreset: serializer.fromJson<bool>(json['isSystemPreset']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'packageId': serializer.toJson<String>(packageId),
      'appName': serializer.toJson<String>(appName),
      'ruleType': serializer.toJson<int>(ruleType),
      'isSystemPreset': serializer.toJson<bool>(isSystemPreset),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  FocusAppRulesTableData copyWith(
          {String? packageId,
          String? appName,
          int? ruleType,
          bool? isSystemPreset,
          DateTime? updatedAt}) =>
      FocusAppRulesTableData(
        packageId: packageId ?? this.packageId,
        appName: appName ?? this.appName,
        ruleType: ruleType ?? this.ruleType,
        isSystemPreset: isSystemPreset ?? this.isSystemPreset,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  FocusAppRulesTableData copyWithCompanion(FocusAppRulesTableCompanion data) {
    return FocusAppRulesTableData(
      packageId: data.packageId.present ? data.packageId.value : this.packageId,
      appName: data.appName.present ? data.appName.value : this.appName,
      ruleType: data.ruleType.present ? data.ruleType.value : this.ruleType,
      isSystemPreset: data.isSystemPreset.present
          ? data.isSystemPreset.value
          : this.isSystemPreset,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FocusAppRulesTableData(')
          ..write('packageId: $packageId, ')
          ..write('appName: $appName, ')
          ..write('ruleType: $ruleType, ')
          ..write('isSystemPreset: $isSystemPreset, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(packageId, appName, ruleType, isSystemPreset, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FocusAppRulesTableData &&
          other.packageId == this.packageId &&
          other.appName == this.appName &&
          other.ruleType == this.ruleType &&
          other.isSystemPreset == this.isSystemPreset &&
          other.updatedAt == this.updatedAt);
}

class FocusAppRulesTableCompanion
    extends UpdateCompanion<FocusAppRulesTableData> {
  final Value<String> packageId;
  final Value<String> appName;
  final Value<int> ruleType;
  final Value<bool> isSystemPreset;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const FocusAppRulesTableCompanion({
    this.packageId = const Value.absent(),
    this.appName = const Value.absent(),
    this.ruleType = const Value.absent(),
    this.isSystemPreset = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FocusAppRulesTableCompanion.insert({
    required String packageId,
    required String appName,
    required int ruleType,
    this.isSystemPreset = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : packageId = Value(packageId),
        appName = Value(appName),
        ruleType = Value(ruleType),
        updatedAt = Value(updatedAt);
  static Insertable<FocusAppRulesTableData> custom({
    Expression<String>? packageId,
    Expression<String>? appName,
    Expression<int>? ruleType,
    Expression<bool>? isSystemPreset,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (packageId != null) 'package_id': packageId,
      if (appName != null) 'app_name': appName,
      if (ruleType != null) 'rule_type': ruleType,
      if (isSystemPreset != null) 'is_system_preset': isSystemPreset,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FocusAppRulesTableCompanion copyWith(
      {Value<String>? packageId,
      Value<String>? appName,
      Value<int>? ruleType,
      Value<bool>? isSystemPreset,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return FocusAppRulesTableCompanion(
      packageId: packageId ?? this.packageId,
      appName: appName ?? this.appName,
      ruleType: ruleType ?? this.ruleType,
      isSystemPreset: isSystemPreset ?? this.isSystemPreset,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (packageId.present) {
      map['package_id'] = Variable<String>(packageId.value);
    }
    if (appName.present) {
      map['app_name'] = Variable<String>(appName.value);
    }
    if (ruleType.present) {
      map['rule_type'] = Variable<int>(ruleType.value);
    }
    if (isSystemPreset.present) {
      map['is_system_preset'] = Variable<bool>(isSystemPreset.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FocusAppRulesTableCompanion(')
          ..write('packageId: $packageId, ')
          ..write('appName: $appName, ')
          ..write('ruleType: $ruleType, ')
          ..write('isSystemPreset: $isSystemPreset, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FocusSessionsTableTable extends FocusSessionsTable
    with TableInfo<$FocusSessionsTableTable, FocusSessionsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FocusSessionsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _scheduleIdMeta =
      const VerificationMeta('scheduleId');
  @override
  late final GeneratedColumn<String> scheduleId = GeneratedColumn<String>(
      'schedule_id', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES focus_schedules (id) ON DELETE SET NULL'));
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
      'label', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 120),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _startedAtMeta =
      const VerificationMeta('startedAt');
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
      'started_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _plannedEndAtMeta =
      const VerificationMeta('plannedEndAt');
  @override
  late final GeneratedColumn<DateTime> plannedEndAt = GeneratedColumn<DateTime>(
      'planned_end_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _endedAtMeta =
      const VerificationMeta('endedAt');
  @override
  late final GeneratedColumn<DateTime> endedAt = GeneratedColumn<DateTime>(
      'ended_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _wasAutomaticMeta =
      const VerificationMeta('wasAutomatic');
  @override
  late final GeneratedColumn<bool> wasAutomatic = GeneratedColumn<bool>(
      'was_automatic', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("was_automatic" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _blockedAttemptsCountMeta =
      const VerificationMeta('blockedAttemptsCount');
  @override
  late final GeneratedColumn<int> blockedAttemptsCount = GeneratedColumn<int>(
      'blocked_attempts_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<int> status = GeneratedColumn<int>(
      'status', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        scheduleId,
        label,
        startedAt,
        plannedEndAt,
        endedAt,
        wasAutomatic,
        blockedAttemptsCount,
        status
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'focus_sessions';
  @override
  VerificationContext validateIntegrity(
      Insertable<FocusSessionsTableData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('schedule_id')) {
      context.handle(
          _scheduleIdMeta,
          scheduleId.isAcceptableOrUnknown(
              data['schedule_id']!, _scheduleIdMeta));
    }
    if (data.containsKey('label')) {
      context.handle(
          _labelMeta, label.isAcceptableOrUnknown(data['label']!, _labelMeta));
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(_startedAtMeta,
          startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta));
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('planned_end_at')) {
      context.handle(
          _plannedEndAtMeta,
          plannedEndAt.isAcceptableOrUnknown(
              data['planned_end_at']!, _plannedEndAtMeta));
    } else if (isInserting) {
      context.missing(_plannedEndAtMeta);
    }
    if (data.containsKey('ended_at')) {
      context.handle(_endedAtMeta,
          endedAt.isAcceptableOrUnknown(data['ended_at']!, _endedAtMeta));
    }
    if (data.containsKey('was_automatic')) {
      context.handle(
          _wasAutomaticMeta,
          wasAutomatic.isAcceptableOrUnknown(
              data['was_automatic']!, _wasAutomaticMeta));
    }
    if (data.containsKey('blocked_attempts_count')) {
      context.handle(
          _blockedAttemptsCountMeta,
          blockedAttemptsCount.isAcceptableOrUnknown(
              data['blocked_attempts_count']!, _blockedAttemptsCountMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FocusSessionsTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FocusSessionsTableData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      scheduleId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}schedule_id']),
      label: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}label'])!,
      startedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}started_at'])!,
      plannedEndAt: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}planned_end_at'])!,
      endedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}ended_at']),
      wasAutomatic: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}was_automatic'])!,
      blockedAttemptsCount: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}blocked_attempts_count'])!,
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}status'])!,
    );
  }

  @override
  $FocusSessionsTableTable createAlias(String alias) {
    return $FocusSessionsTableTable(attachedDatabase, alias);
  }
}

class FocusSessionsTableData extends DataClass
    implements Insertable<FocusSessionsTableData> {
  /// UUID string primary key
  final String id;

  /// Optional foreign key to the triggering schedule
  final String? scheduleId;

  /// Session label shown in UI and notifications
  final String label;

  /// Start timestamp (stored in UTC)
  final DateTime startedAt;

  /// Planned end timestamp (stored in UTC)
  final DateTime plannedEndAt;

  /// Actual end timestamp when completed or cancelled (stored in UTC)
  final DateTime? endedAt;

  /// Whether this session was activated automatically by a schedule
  final bool wasAutomatic;

  /// Number of blocked app launch attempts intercepted during this session
  final int blockedAttemptsCount;

  /// 0 = active, 1 = completed, 2 = cancelled
  final int status;
  const FocusSessionsTableData(
      {required this.id,
      this.scheduleId,
      required this.label,
      required this.startedAt,
      required this.plannedEndAt,
      this.endedAt,
      required this.wasAutomatic,
      required this.blockedAttemptsCount,
      required this.status});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || scheduleId != null) {
      map['schedule_id'] = Variable<String>(scheduleId);
    }
    map['label'] = Variable<String>(label);
    map['started_at'] = Variable<DateTime>(startedAt);
    map['planned_end_at'] = Variable<DateTime>(plannedEndAt);
    if (!nullToAbsent || endedAt != null) {
      map['ended_at'] = Variable<DateTime>(endedAt);
    }
    map['was_automatic'] = Variable<bool>(wasAutomatic);
    map['blocked_attempts_count'] = Variable<int>(blockedAttemptsCount);
    map['status'] = Variable<int>(status);
    return map;
  }

  FocusSessionsTableCompanion toCompanion(bool nullToAbsent) {
    return FocusSessionsTableCompanion(
      id: Value(id),
      scheduleId: scheduleId == null && nullToAbsent
          ? const Value.absent()
          : Value(scheduleId),
      label: Value(label),
      startedAt: Value(startedAt),
      plannedEndAt: Value(plannedEndAt),
      endedAt: endedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endedAt),
      wasAutomatic: Value(wasAutomatic),
      blockedAttemptsCount: Value(blockedAttemptsCount),
      status: Value(status),
    );
  }

  factory FocusSessionsTableData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FocusSessionsTableData(
      id: serializer.fromJson<String>(json['id']),
      scheduleId: serializer.fromJson<String?>(json['scheduleId']),
      label: serializer.fromJson<String>(json['label']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      plannedEndAt: serializer.fromJson<DateTime>(json['plannedEndAt']),
      endedAt: serializer.fromJson<DateTime?>(json['endedAt']),
      wasAutomatic: serializer.fromJson<bool>(json['wasAutomatic']),
      blockedAttemptsCount:
          serializer.fromJson<int>(json['blockedAttemptsCount']),
      status: serializer.fromJson<int>(json['status']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'scheduleId': serializer.toJson<String?>(scheduleId),
      'label': serializer.toJson<String>(label),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'plannedEndAt': serializer.toJson<DateTime>(plannedEndAt),
      'endedAt': serializer.toJson<DateTime?>(endedAt),
      'wasAutomatic': serializer.toJson<bool>(wasAutomatic),
      'blockedAttemptsCount': serializer.toJson<int>(blockedAttemptsCount),
      'status': serializer.toJson<int>(status),
    };
  }

  FocusSessionsTableData copyWith(
          {String? id,
          Value<String?> scheduleId = const Value.absent(),
          String? label,
          DateTime? startedAt,
          DateTime? plannedEndAt,
          Value<DateTime?> endedAt = const Value.absent(),
          bool? wasAutomatic,
          int? blockedAttemptsCount,
          int? status}) =>
      FocusSessionsTableData(
        id: id ?? this.id,
        scheduleId: scheduleId.present ? scheduleId.value : this.scheduleId,
        label: label ?? this.label,
        startedAt: startedAt ?? this.startedAt,
        plannedEndAt: plannedEndAt ?? this.plannedEndAt,
        endedAt: endedAt.present ? endedAt.value : this.endedAt,
        wasAutomatic: wasAutomatic ?? this.wasAutomatic,
        blockedAttemptsCount: blockedAttemptsCount ?? this.blockedAttemptsCount,
        status: status ?? this.status,
      );
  FocusSessionsTableData copyWithCompanion(FocusSessionsTableCompanion data) {
    return FocusSessionsTableData(
      id: data.id.present ? data.id.value : this.id,
      scheduleId:
          data.scheduleId.present ? data.scheduleId.value : this.scheduleId,
      label: data.label.present ? data.label.value : this.label,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      plannedEndAt: data.plannedEndAt.present
          ? data.plannedEndAt.value
          : this.plannedEndAt,
      endedAt: data.endedAt.present ? data.endedAt.value : this.endedAt,
      wasAutomatic: data.wasAutomatic.present
          ? data.wasAutomatic.value
          : this.wasAutomatic,
      blockedAttemptsCount: data.blockedAttemptsCount.present
          ? data.blockedAttemptsCount.value
          : this.blockedAttemptsCount,
      status: data.status.present ? data.status.value : this.status,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FocusSessionsTableData(')
          ..write('id: $id, ')
          ..write('scheduleId: $scheduleId, ')
          ..write('label: $label, ')
          ..write('startedAt: $startedAt, ')
          ..write('plannedEndAt: $plannedEndAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('wasAutomatic: $wasAutomatic, ')
          ..write('blockedAttemptsCount: $blockedAttemptsCount, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, scheduleId, label, startedAt,
      plannedEndAt, endedAt, wasAutomatic, blockedAttemptsCount, status);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FocusSessionsTableData &&
          other.id == this.id &&
          other.scheduleId == this.scheduleId &&
          other.label == this.label &&
          other.startedAt == this.startedAt &&
          other.plannedEndAt == this.plannedEndAt &&
          other.endedAt == this.endedAt &&
          other.wasAutomatic == this.wasAutomatic &&
          other.blockedAttemptsCount == this.blockedAttemptsCount &&
          other.status == this.status);
}

class FocusSessionsTableCompanion
    extends UpdateCompanion<FocusSessionsTableData> {
  final Value<String> id;
  final Value<String?> scheduleId;
  final Value<String> label;
  final Value<DateTime> startedAt;
  final Value<DateTime> plannedEndAt;
  final Value<DateTime?> endedAt;
  final Value<bool> wasAutomatic;
  final Value<int> blockedAttemptsCount;
  final Value<int> status;
  final Value<int> rowid;
  const FocusSessionsTableCompanion({
    this.id = const Value.absent(),
    this.scheduleId = const Value.absent(),
    this.label = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.plannedEndAt = const Value.absent(),
    this.endedAt = const Value.absent(),
    this.wasAutomatic = const Value.absent(),
    this.blockedAttemptsCount = const Value.absent(),
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FocusSessionsTableCompanion.insert({
    required String id,
    this.scheduleId = const Value.absent(),
    required String label,
    required DateTime startedAt,
    required DateTime plannedEndAt,
    this.endedAt = const Value.absent(),
    this.wasAutomatic = const Value.absent(),
    this.blockedAttemptsCount = const Value.absent(),
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        label = Value(label),
        startedAt = Value(startedAt),
        plannedEndAt = Value(plannedEndAt);
  static Insertable<FocusSessionsTableData> custom({
    Expression<String>? id,
    Expression<String>? scheduleId,
    Expression<String>? label,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? plannedEndAt,
    Expression<DateTime>? endedAt,
    Expression<bool>? wasAutomatic,
    Expression<int>? blockedAttemptsCount,
    Expression<int>? status,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (scheduleId != null) 'schedule_id': scheduleId,
      if (label != null) 'label': label,
      if (startedAt != null) 'started_at': startedAt,
      if (plannedEndAt != null) 'planned_end_at': plannedEndAt,
      if (endedAt != null) 'ended_at': endedAt,
      if (wasAutomatic != null) 'was_automatic': wasAutomatic,
      if (blockedAttemptsCount != null)
        'blocked_attempts_count': blockedAttemptsCount,
      if (status != null) 'status': status,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FocusSessionsTableCompanion copyWith(
      {Value<String>? id,
      Value<String?>? scheduleId,
      Value<String>? label,
      Value<DateTime>? startedAt,
      Value<DateTime>? plannedEndAt,
      Value<DateTime?>? endedAt,
      Value<bool>? wasAutomatic,
      Value<int>? blockedAttemptsCount,
      Value<int>? status,
      Value<int>? rowid}) {
    return FocusSessionsTableCompanion(
      id: id ?? this.id,
      scheduleId: scheduleId ?? this.scheduleId,
      label: label ?? this.label,
      startedAt: startedAt ?? this.startedAt,
      plannedEndAt: plannedEndAt ?? this.plannedEndAt,
      endedAt: endedAt ?? this.endedAt,
      wasAutomatic: wasAutomatic ?? this.wasAutomatic,
      blockedAttemptsCount: blockedAttemptsCount ?? this.blockedAttemptsCount,
      status: status ?? this.status,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (scheduleId.present) {
      map['schedule_id'] = Variable<String>(scheduleId.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (plannedEndAt.present) {
      map['planned_end_at'] = Variable<DateTime>(plannedEndAt.value);
    }
    if (endedAt.present) {
      map['ended_at'] = Variable<DateTime>(endedAt.value);
    }
    if (wasAutomatic.present) {
      map['was_automatic'] = Variable<bool>(wasAutomatic.value);
    }
    if (blockedAttemptsCount.present) {
      map['blocked_attempts_count'] = Variable<int>(blockedAttemptsCount.value);
    }
    if (status.present) {
      map['status'] = Variable<int>(status.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FocusSessionsTableCompanion(')
          ..write('id: $id, ')
          ..write('scheduleId: $scheduleId, ')
          ..write('label: $label, ')
          ..write('startedAt: $startedAt, ')
          ..write('plannedEndAt: $plannedEndAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('wasAutomatic: $wasAutomatic, ')
          ..write('blockedAttemptsCount: $blockedAttemptsCount, ')
          ..write('status: $status, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SubjectsTableTable subjectsTable = $SubjectsTableTable(this);
  late final $TasksTableTable tasksTable = $TasksTableTable(this);
  late final $SubtasksTableTable subtasksTable = $SubtasksTableTable(this);
  late final $FocusSchedulesTableTable focusSchedulesTable =
      $FocusSchedulesTableTable(this);
  late final $FocusAppRulesTableTable focusAppRulesTable =
      $FocusAppRulesTableTable(this);
  late final $FocusSessionsTableTable focusSessionsTable =
      $FocusSessionsTableTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        subjectsTable,
        tasksTable,
        subtasksTable,
        focusSchedulesTable,
        focusAppRulesTable,
        focusSessionsTable
      ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules(
        [
          WritePropagation(
            on: TableUpdateQuery.onTableName('tasks',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('subtasks', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('focus_schedules',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('focus_sessions', kind: UpdateKind.update),
            ],
          ),
        ],
      );
}

typedef $$SubjectsTableTableCreateCompanionBuilder = SubjectsTableCompanion
    Function({
  required String id,
  required String name,
  required int colorValue,
  Value<int> sortOrder,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<DateTime?> archivedAt,
  Value<int> rowid,
});
typedef $$SubjectsTableTableUpdateCompanionBuilder = SubjectsTableCompanion
    Function({
  Value<String> id,
  Value<String> name,
  Value<int> colorValue,
  Value<int> sortOrder,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<DateTime?> archivedAt,
  Value<int> rowid,
});

final class $$SubjectsTableTableReferences extends BaseReferences<_$AppDatabase,
    $SubjectsTableTable, SubjectsTableData> {
  $$SubjectsTableTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$TasksTableTable, List<TasksTableData>>
      _tasksTableRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.tasksTable,
              aliasName: $_aliasNameGenerator(
                  db.subjectsTable.id, db.tasksTable.subjectId));

  $$TasksTableTableProcessedTableManager get tasksTableRefs {
    final manager = $$TasksTableTableTableManager($_db, $_db.tasksTable)
        .filter((f) => f.subjectId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_tasksTableRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$SubjectsTableTableFilterComposer
    extends Composer<_$AppDatabase, $SubjectsTableTable> {
  $$SubjectsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get archivedAt => $composableBuilder(
      column: $table.archivedAt, builder: (column) => ColumnFilters(column));

  Expression<bool> tasksTableRefs(
      Expression<bool> Function($$TasksTableTableFilterComposer f) f) {
    final $$TasksTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.tasksTable,
        getReferencedColumn: (t) => t.subjectId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TasksTableTableFilterComposer(
              $db: $db,
              $table: $db.tasksTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$SubjectsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $SubjectsTableTable> {
  $$SubjectsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get archivedAt => $composableBuilder(
      column: $table.archivedAt, builder: (column) => ColumnOrderings(column));
}

class $$SubjectsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SubjectsTableTable> {
  $$SubjectsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get archivedAt => $composableBuilder(
      column: $table.archivedAt, builder: (column) => column);

  Expression<T> tasksTableRefs<T extends Object>(
      Expression<T> Function($$TasksTableTableAnnotationComposer a) f) {
    final $$TasksTableTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.tasksTable,
        getReferencedColumn: (t) => t.subjectId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TasksTableTableAnnotationComposer(
              $db: $db,
              $table: $db.tasksTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$SubjectsTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $SubjectsTableTable,
    SubjectsTableData,
    $$SubjectsTableTableFilterComposer,
    $$SubjectsTableTableOrderingComposer,
    $$SubjectsTableTableAnnotationComposer,
    $$SubjectsTableTableCreateCompanionBuilder,
    $$SubjectsTableTableUpdateCompanionBuilder,
    (SubjectsTableData, $$SubjectsTableTableReferences),
    SubjectsTableData,
    PrefetchHooks Function({bool tasksTableRefs})> {
  $$SubjectsTableTableTableManager(_$AppDatabase db, $SubjectsTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SubjectsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SubjectsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SubjectsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<int> colorValue = const Value.absent(),
            Value<int> sortOrder = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<DateTime?> archivedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SubjectsTableCompanion(
            id: id,
            name: name,
            colorValue: colorValue,
            sortOrder: sortOrder,
            createdAt: createdAt,
            updatedAt: updatedAt,
            archivedAt: archivedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String name,
            required int colorValue,
            Value<int> sortOrder = const Value.absent(),
            required DateTime createdAt,
            required DateTime updatedAt,
            Value<DateTime?> archivedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SubjectsTableCompanion.insert(
            id: id,
            name: name,
            colorValue: colorValue,
            sortOrder: sortOrder,
            createdAt: createdAt,
            updatedAt: updatedAt,
            archivedAt: archivedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$SubjectsTableTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({tasksTableRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (tasksTableRefs) db.tasksTable],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (tasksTableRefs)
                    await $_getPrefetchedData<SubjectsTableData,
                            $SubjectsTableTable, TasksTableData>(
                        currentTable: table,
                        referencedTable: $$SubjectsTableTableReferences
                            ._tasksTableRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$SubjectsTableTableReferences(db, table, p0)
                                .tasksTableRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.subjectId == item.id),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$SubjectsTableTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $SubjectsTableTable,
    SubjectsTableData,
    $$SubjectsTableTableFilterComposer,
    $$SubjectsTableTableOrderingComposer,
    $$SubjectsTableTableAnnotationComposer,
    $$SubjectsTableTableCreateCompanionBuilder,
    $$SubjectsTableTableUpdateCompanionBuilder,
    (SubjectsTableData, $$SubjectsTableTableReferences),
    SubjectsTableData,
    PrefetchHooks Function({bool tasksTableRefs})>;
typedef $$TasksTableTableCreateCompanionBuilder = TasksTableCompanion Function({
  required String id,
  required String title,
  Value<String?> note,
  Value<String?> subjectId,
  Value<DateTime?> dueAt,
  Value<int> priority,
  Value<DateTime?> completedAt,
  Value<int?> reminderOffsetMinutes,
  required int notificationId,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<DateTime?> deletedAt,
  Value<int> syncState,
  Value<int> rowid,
});
typedef $$TasksTableTableUpdateCompanionBuilder = TasksTableCompanion Function({
  Value<String> id,
  Value<String> title,
  Value<String?> note,
  Value<String?> subjectId,
  Value<DateTime?> dueAt,
  Value<int> priority,
  Value<DateTime?> completedAt,
  Value<int?> reminderOffsetMinutes,
  Value<int> notificationId,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<DateTime?> deletedAt,
  Value<int> syncState,
  Value<int> rowid,
});

final class $$TasksTableTableReferences
    extends BaseReferences<_$AppDatabase, $TasksTableTable, TasksTableData> {
  $$TasksTableTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SubjectsTableTable _subjectIdTable(_$AppDatabase db) =>
      db.subjectsTable.createAlias(
          $_aliasNameGenerator(db.tasksTable.subjectId, db.subjectsTable.id));

  $$SubjectsTableTableProcessedTableManager? get subjectId {
    final $_column = $_itemColumn<String>('subject_id');
    if ($_column == null) return null;
    final manager = $$SubjectsTableTableTableManager($_db, $_db.subjectsTable)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_subjectIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$SubtasksTableTable, List<SubtasksTableData>>
      _subtasksTableRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.subtasksTable,
              aliasName: $_aliasNameGenerator(
                  db.tasksTable.id, db.subtasksTable.taskId));

  $$SubtasksTableTableProcessedTableManager get subtasksTableRefs {
    final manager = $$SubtasksTableTableTableManager($_db, $_db.subtasksTable)
        .filter((f) => f.taskId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_subtasksTableRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$TasksTableTableFilterComposer
    extends Composer<_$AppDatabase, $TasksTableTable> {
  $$TasksTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get dueAt => $composableBuilder(
      column: $table.dueAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get priority => $composableBuilder(
      column: $table.priority, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
      column: $table.completedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get reminderOffsetMinutes => $composableBuilder(
      column: $table.reminderOffsetMinutes,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get notificationId => $composableBuilder(
      column: $table.notificationId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get syncState => $composableBuilder(
      column: $table.syncState, builder: (column) => ColumnFilters(column));

  $$SubjectsTableTableFilterComposer get subjectId {
    final $$SubjectsTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.subjectId,
        referencedTable: $db.subjectsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$SubjectsTableTableFilterComposer(
              $db: $db,
              $table: $db.subjectsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<bool> subtasksTableRefs(
      Expression<bool> Function($$SubtasksTableTableFilterComposer f) f) {
    final $$SubtasksTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.subtasksTable,
        getReferencedColumn: (t) => t.taskId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$SubtasksTableTableFilterComposer(
              $db: $db,
              $table: $db.subtasksTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$TasksTableTableOrderingComposer
    extends Composer<_$AppDatabase, $TasksTableTable> {
  $$TasksTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get dueAt => $composableBuilder(
      column: $table.dueAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get priority => $composableBuilder(
      column: $table.priority, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
      column: $table.completedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get reminderOffsetMinutes => $composableBuilder(
      column: $table.reminderOffsetMinutes,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get notificationId => $composableBuilder(
      column: $table.notificationId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get syncState => $composableBuilder(
      column: $table.syncState, builder: (column) => ColumnOrderings(column));

  $$SubjectsTableTableOrderingComposer get subjectId {
    final $$SubjectsTableTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.subjectId,
        referencedTable: $db.subjectsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$SubjectsTableTableOrderingComposer(
              $db: $db,
              $table: $db.subjectsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$TasksTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $TasksTableTable> {
  $$TasksTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get dueAt =>
      $composableBuilder(column: $table.dueAt, builder: (column) => column);

  GeneratedColumn<int> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
      column: $table.completedAt, builder: (column) => column);

  GeneratedColumn<int> get reminderOffsetMinutes => $composableBuilder(
      column: $table.reminderOffsetMinutes, builder: (column) => column);

  GeneratedColumn<int> get notificationId => $composableBuilder(
      column: $table.notificationId, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<int> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  $$SubjectsTableTableAnnotationComposer get subjectId {
    final $$SubjectsTableTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.subjectId,
        referencedTable: $db.subjectsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$SubjectsTableTableAnnotationComposer(
              $db: $db,
              $table: $db.subjectsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<T> subtasksTableRefs<T extends Object>(
      Expression<T> Function($$SubtasksTableTableAnnotationComposer a) f) {
    final $$SubtasksTableTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.subtasksTable,
        getReferencedColumn: (t) => t.taskId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$SubtasksTableTableAnnotationComposer(
              $db: $db,
              $table: $db.subtasksTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$TasksTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $TasksTableTable,
    TasksTableData,
    $$TasksTableTableFilterComposer,
    $$TasksTableTableOrderingComposer,
    $$TasksTableTableAnnotationComposer,
    $$TasksTableTableCreateCompanionBuilder,
    $$TasksTableTableUpdateCompanionBuilder,
    (TasksTableData, $$TasksTableTableReferences),
    TasksTableData,
    PrefetchHooks Function({bool subjectId, bool subtasksTableRefs})> {
  $$TasksTableTableTableManager(_$AppDatabase db, $TasksTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TasksTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TasksTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TasksTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> title = const Value.absent(),
            Value<String?> note = const Value.absent(),
            Value<String?> subjectId = const Value.absent(),
            Value<DateTime?> dueAt = const Value.absent(),
            Value<int> priority = const Value.absent(),
            Value<DateTime?> completedAt = const Value.absent(),
            Value<int?> reminderOffsetMinutes = const Value.absent(),
            Value<int> notificationId = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<int> syncState = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              TasksTableCompanion(
            id: id,
            title: title,
            note: note,
            subjectId: subjectId,
            dueAt: dueAt,
            priority: priority,
            completedAt: completedAt,
            reminderOffsetMinutes: reminderOffsetMinutes,
            notificationId: notificationId,
            createdAt: createdAt,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
            syncState: syncState,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String title,
            Value<String?> note = const Value.absent(),
            Value<String?> subjectId = const Value.absent(),
            Value<DateTime?> dueAt = const Value.absent(),
            Value<int> priority = const Value.absent(),
            Value<DateTime?> completedAt = const Value.absent(),
            Value<int?> reminderOffsetMinutes = const Value.absent(),
            required int notificationId,
            required DateTime createdAt,
            required DateTime updatedAt,
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<int> syncState = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              TasksTableCompanion.insert(
            id: id,
            title: title,
            note: note,
            subjectId: subjectId,
            dueAt: dueAt,
            priority: priority,
            completedAt: completedAt,
            reminderOffsetMinutes: reminderOffsetMinutes,
            notificationId: notificationId,
            createdAt: createdAt,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
            syncState: syncState,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$TasksTableTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: (
              {subjectId = false, subtasksTableRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (subtasksTableRefs) db.subtasksTable
              ],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (subjectId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.subjectId,
                    referencedTable:
                        $$TasksTableTableReferences._subjectIdTable(db),
                    referencedColumn:
                        $$TasksTableTableReferences._subjectIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (subtasksTableRefs)
                    await $_getPrefetchedData<TasksTableData, $TasksTableTable,
                            SubtasksTableData>(
                        currentTable: table,
                        referencedTable: $$TasksTableTableReferences
                            ._subtasksTableRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$TasksTableTableReferences(db, table, p0)
                                .subtasksTableRefs,
                        referencedItemsForCurrentItem: (item,
                                referencedItems) =>
                            referencedItems.where((e) => e.taskId == item.id),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$TasksTableTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $TasksTableTable,
    TasksTableData,
    $$TasksTableTableFilterComposer,
    $$TasksTableTableOrderingComposer,
    $$TasksTableTableAnnotationComposer,
    $$TasksTableTableCreateCompanionBuilder,
    $$TasksTableTableUpdateCompanionBuilder,
    (TasksTableData, $$TasksTableTableReferences),
    TasksTableData,
    PrefetchHooks Function({bool subjectId, bool subtasksTableRefs})>;
typedef $$SubtasksTableTableCreateCompanionBuilder = SubtasksTableCompanion
    Function({
  required String id,
  required String taskId,
  required String title,
  Value<bool> isDone,
  Value<int> sortOrder,
  Value<int> rowid,
});
typedef $$SubtasksTableTableUpdateCompanionBuilder = SubtasksTableCompanion
    Function({
  Value<String> id,
  Value<String> taskId,
  Value<String> title,
  Value<bool> isDone,
  Value<int> sortOrder,
  Value<int> rowid,
});

final class $$SubtasksTableTableReferences extends BaseReferences<_$AppDatabase,
    $SubtasksTableTable, SubtasksTableData> {
  $$SubtasksTableTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $TasksTableTable _taskIdTable(_$AppDatabase db) =>
      db.tasksTable.createAlias(
          $_aliasNameGenerator(db.subtasksTable.taskId, db.tasksTable.id));

  $$TasksTableTableProcessedTableManager get taskId {
    final $_column = $_itemColumn<String>('task_id')!;

    final manager = $$TasksTableTableTableManager($_db, $_db.tasksTable)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_taskIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$SubtasksTableTableFilterComposer
    extends Composer<_$AppDatabase, $SubtasksTableTable> {
  $$SubtasksTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isDone => $composableBuilder(
      column: $table.isDone, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnFilters(column));

  $$TasksTableTableFilterComposer get taskId {
    final $$TasksTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.taskId,
        referencedTable: $db.tasksTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TasksTableTableFilterComposer(
              $db: $db,
              $table: $db.tasksTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$SubtasksTableTableOrderingComposer
    extends Composer<_$AppDatabase, $SubtasksTableTable> {
  $$SubtasksTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isDone => $composableBuilder(
      column: $table.isDone, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnOrderings(column));

  $$TasksTableTableOrderingComposer get taskId {
    final $$TasksTableTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.taskId,
        referencedTable: $db.tasksTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TasksTableTableOrderingComposer(
              $db: $db,
              $table: $db.tasksTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$SubtasksTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SubtasksTableTable> {
  $$SubtasksTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<bool> get isDone =>
      $composableBuilder(column: $table.isDone, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  $$TasksTableTableAnnotationComposer get taskId {
    final $$TasksTableTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.taskId,
        referencedTable: $db.tasksTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TasksTableTableAnnotationComposer(
              $db: $db,
              $table: $db.tasksTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$SubtasksTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $SubtasksTableTable,
    SubtasksTableData,
    $$SubtasksTableTableFilterComposer,
    $$SubtasksTableTableOrderingComposer,
    $$SubtasksTableTableAnnotationComposer,
    $$SubtasksTableTableCreateCompanionBuilder,
    $$SubtasksTableTableUpdateCompanionBuilder,
    (SubtasksTableData, $$SubtasksTableTableReferences),
    SubtasksTableData,
    PrefetchHooks Function({bool taskId})> {
  $$SubtasksTableTableTableManager(_$AppDatabase db, $SubtasksTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SubtasksTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SubtasksTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SubtasksTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> taskId = const Value.absent(),
            Value<String> title = const Value.absent(),
            Value<bool> isDone = const Value.absent(),
            Value<int> sortOrder = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SubtasksTableCompanion(
            id: id,
            taskId: taskId,
            title: title,
            isDone: isDone,
            sortOrder: sortOrder,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String taskId,
            required String title,
            Value<bool> isDone = const Value.absent(),
            Value<int> sortOrder = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SubtasksTableCompanion.insert(
            id: id,
            taskId: taskId,
            title: title,
            isDone: isDone,
            sortOrder: sortOrder,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$SubtasksTableTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({taskId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (taskId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.taskId,
                    referencedTable:
                        $$SubtasksTableTableReferences._taskIdTable(db),
                    referencedColumn:
                        $$SubtasksTableTableReferences._taskIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$SubtasksTableTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $SubtasksTableTable,
    SubtasksTableData,
    $$SubtasksTableTableFilterComposer,
    $$SubtasksTableTableOrderingComposer,
    $$SubtasksTableTableAnnotationComposer,
    $$SubtasksTableTableCreateCompanionBuilder,
    $$SubtasksTableTableUpdateCompanionBuilder,
    (SubtasksTableData, $$SubtasksTableTableReferences),
    SubtasksTableData,
    PrefetchHooks Function({bool taskId})>;
typedef $$FocusSchedulesTableTableCreateCompanionBuilder
    = FocusSchedulesTableCompanion Function({
  required String id,
  required String name,
  Value<int> daysMask,
  required int startMinutes,
  required int endMinutes,
  Value<bool> isEnabled,
  Value<String> blockedPackagesJson,
  Value<String> allowedPackagesJson,
  Value<int> notifyBeforeMinutes,
  Value<int> colorValue,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<DateTime?> deletedAt,
  Value<int> syncState,
  Value<int> rowid,
});
typedef $$FocusSchedulesTableTableUpdateCompanionBuilder
    = FocusSchedulesTableCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<int> daysMask,
  Value<int> startMinutes,
  Value<int> endMinutes,
  Value<bool> isEnabled,
  Value<String> blockedPackagesJson,
  Value<String> allowedPackagesJson,
  Value<int> notifyBeforeMinutes,
  Value<int> colorValue,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<DateTime?> deletedAt,
  Value<int> syncState,
  Value<int> rowid,
});

final class $$FocusSchedulesTableTableReferences extends BaseReferences<
    _$AppDatabase, $FocusSchedulesTableTable, FocusSchedulesTableData> {
  $$FocusSchedulesTableTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$FocusSessionsTableTable,
      List<FocusSessionsTableData>> _focusSessionsTableRefsTable(
          _$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.focusSessionsTable,
          aliasName: $_aliasNameGenerator(
              db.focusSchedulesTable.id, db.focusSessionsTable.scheduleId));

  $$FocusSessionsTableTableProcessedTableManager get focusSessionsTableRefs {
    final manager = $$FocusSessionsTableTableTableManager(
            $_db, $_db.focusSessionsTable)
        .filter((f) => f.scheduleId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_focusSessionsTableRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$FocusSchedulesTableTableFilterComposer
    extends Composer<_$AppDatabase, $FocusSchedulesTableTable> {
  $$FocusSchedulesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get daysMask => $composableBuilder(
      column: $table.daysMask, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get startMinutes => $composableBuilder(
      column: $table.startMinutes, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get endMinutes => $composableBuilder(
      column: $table.endMinutes, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isEnabled => $composableBuilder(
      column: $table.isEnabled, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get blockedPackagesJson => $composableBuilder(
      column: $table.blockedPackagesJson,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get allowedPackagesJson => $composableBuilder(
      column: $table.allowedPackagesJson,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get notifyBeforeMinutes => $composableBuilder(
      column: $table.notifyBeforeMinutes,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get syncState => $composableBuilder(
      column: $table.syncState, builder: (column) => ColumnFilters(column));

  Expression<bool> focusSessionsTableRefs(
      Expression<bool> Function($$FocusSessionsTableTableFilterComposer f) f) {
    final $$FocusSessionsTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.focusSessionsTable,
        getReferencedColumn: (t) => t.scheduleId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$FocusSessionsTableTableFilterComposer(
              $db: $db,
              $table: $db.focusSessionsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$FocusSchedulesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $FocusSchedulesTableTable> {
  $$FocusSchedulesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get daysMask => $composableBuilder(
      column: $table.daysMask, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get startMinutes => $composableBuilder(
      column: $table.startMinutes,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get endMinutes => $composableBuilder(
      column: $table.endMinutes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isEnabled => $composableBuilder(
      column: $table.isEnabled, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get blockedPackagesJson => $composableBuilder(
      column: $table.blockedPackagesJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get allowedPackagesJson => $composableBuilder(
      column: $table.allowedPackagesJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get notifyBeforeMinutes => $composableBuilder(
      column: $table.notifyBeforeMinutes,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get syncState => $composableBuilder(
      column: $table.syncState, builder: (column) => ColumnOrderings(column));
}

class $$FocusSchedulesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $FocusSchedulesTableTable> {
  $$FocusSchedulesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get daysMask =>
      $composableBuilder(column: $table.daysMask, builder: (column) => column);

  GeneratedColumn<int> get startMinutes => $composableBuilder(
      column: $table.startMinutes, builder: (column) => column);

  GeneratedColumn<int> get endMinutes => $composableBuilder(
      column: $table.endMinutes, builder: (column) => column);

  GeneratedColumn<bool> get isEnabled =>
      $composableBuilder(column: $table.isEnabled, builder: (column) => column);

  GeneratedColumn<String> get blockedPackagesJson => $composableBuilder(
      column: $table.blockedPackagesJson, builder: (column) => column);

  GeneratedColumn<String> get allowedPackagesJson => $composableBuilder(
      column: $table.allowedPackagesJson, builder: (column) => column);

  GeneratedColumn<int> get notifyBeforeMinutes => $composableBuilder(
      column: $table.notifyBeforeMinutes, builder: (column) => column);

  GeneratedColumn<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<int> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  Expression<T> focusSessionsTableRefs<T extends Object>(
      Expression<T> Function($$FocusSessionsTableTableAnnotationComposer a) f) {
    final $$FocusSessionsTableTableAnnotationComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.focusSessionsTable,
            getReferencedColumn: (t) => t.scheduleId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$FocusSessionsTableTableAnnotationComposer(
                  $db: $db,
                  $table: $db.focusSessionsTable,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }
}

class $$FocusSchedulesTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $FocusSchedulesTableTable,
    FocusSchedulesTableData,
    $$FocusSchedulesTableTableFilterComposer,
    $$FocusSchedulesTableTableOrderingComposer,
    $$FocusSchedulesTableTableAnnotationComposer,
    $$FocusSchedulesTableTableCreateCompanionBuilder,
    $$FocusSchedulesTableTableUpdateCompanionBuilder,
    (FocusSchedulesTableData, $$FocusSchedulesTableTableReferences),
    FocusSchedulesTableData,
    PrefetchHooks Function({bool focusSessionsTableRefs})> {
  $$FocusSchedulesTableTableTableManager(
      _$AppDatabase db, $FocusSchedulesTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FocusSchedulesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FocusSchedulesTableTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FocusSchedulesTableTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<int> daysMask = const Value.absent(),
            Value<int> startMinutes = const Value.absent(),
            Value<int> endMinutes = const Value.absent(),
            Value<bool> isEnabled = const Value.absent(),
            Value<String> blockedPackagesJson = const Value.absent(),
            Value<String> allowedPackagesJson = const Value.absent(),
            Value<int> notifyBeforeMinutes = const Value.absent(),
            Value<int> colorValue = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<int> syncState = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              FocusSchedulesTableCompanion(
            id: id,
            name: name,
            daysMask: daysMask,
            startMinutes: startMinutes,
            endMinutes: endMinutes,
            isEnabled: isEnabled,
            blockedPackagesJson: blockedPackagesJson,
            allowedPackagesJson: allowedPackagesJson,
            notifyBeforeMinutes: notifyBeforeMinutes,
            colorValue: colorValue,
            createdAt: createdAt,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
            syncState: syncState,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String name,
            Value<int> daysMask = const Value.absent(),
            required int startMinutes,
            required int endMinutes,
            Value<bool> isEnabled = const Value.absent(),
            Value<String> blockedPackagesJson = const Value.absent(),
            Value<String> allowedPackagesJson = const Value.absent(),
            Value<int> notifyBeforeMinutes = const Value.absent(),
            Value<int> colorValue = const Value.absent(),
            required DateTime createdAt,
            required DateTime updatedAt,
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<int> syncState = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              FocusSchedulesTableCompanion.insert(
            id: id,
            name: name,
            daysMask: daysMask,
            startMinutes: startMinutes,
            endMinutes: endMinutes,
            isEnabled: isEnabled,
            blockedPackagesJson: blockedPackagesJson,
            allowedPackagesJson: allowedPackagesJson,
            notifyBeforeMinutes: notifyBeforeMinutes,
            colorValue: colorValue,
            createdAt: createdAt,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
            syncState: syncState,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$FocusSchedulesTableTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({focusSessionsTableRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (focusSessionsTableRefs) db.focusSessionsTable
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (focusSessionsTableRefs)
                    await $_getPrefetchedData<FocusSchedulesTableData,
                            $FocusSchedulesTableTable, FocusSessionsTableData>(
                        currentTable: table,
                        referencedTable: $$FocusSchedulesTableTableReferences
                            ._focusSessionsTableRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$FocusSchedulesTableTableReferences(db, table, p0)
                                .focusSessionsTableRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.scheduleId == item.id),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$FocusSchedulesTableTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $FocusSchedulesTableTable,
    FocusSchedulesTableData,
    $$FocusSchedulesTableTableFilterComposer,
    $$FocusSchedulesTableTableOrderingComposer,
    $$FocusSchedulesTableTableAnnotationComposer,
    $$FocusSchedulesTableTableCreateCompanionBuilder,
    $$FocusSchedulesTableTableUpdateCompanionBuilder,
    (FocusSchedulesTableData, $$FocusSchedulesTableTableReferences),
    FocusSchedulesTableData,
    PrefetchHooks Function({bool focusSessionsTableRefs})>;
typedef $$FocusAppRulesTableTableCreateCompanionBuilder
    = FocusAppRulesTableCompanion Function({
  required String packageId,
  required String appName,
  required int ruleType,
  Value<bool> isSystemPreset,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$FocusAppRulesTableTableUpdateCompanionBuilder
    = FocusAppRulesTableCompanion Function({
  Value<String> packageId,
  Value<String> appName,
  Value<int> ruleType,
  Value<bool> isSystemPreset,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$FocusAppRulesTableTableFilterComposer
    extends Composer<_$AppDatabase, $FocusAppRulesTableTable> {
  $$FocusAppRulesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get packageId => $composableBuilder(
      column: $table.packageId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get appName => $composableBuilder(
      column: $table.appName, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get ruleType => $composableBuilder(
      column: $table.ruleType, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isSystemPreset => $composableBuilder(
      column: $table.isSystemPreset,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$FocusAppRulesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $FocusAppRulesTableTable> {
  $$FocusAppRulesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get packageId => $composableBuilder(
      column: $table.packageId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get appName => $composableBuilder(
      column: $table.appName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get ruleType => $composableBuilder(
      column: $table.ruleType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isSystemPreset => $composableBuilder(
      column: $table.isSystemPreset,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$FocusAppRulesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $FocusAppRulesTableTable> {
  $$FocusAppRulesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get packageId =>
      $composableBuilder(column: $table.packageId, builder: (column) => column);

  GeneratedColumn<String> get appName =>
      $composableBuilder(column: $table.appName, builder: (column) => column);

  GeneratedColumn<int> get ruleType =>
      $composableBuilder(column: $table.ruleType, builder: (column) => column);

  GeneratedColumn<bool> get isSystemPreset => $composableBuilder(
      column: $table.isSystemPreset, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$FocusAppRulesTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $FocusAppRulesTableTable,
    FocusAppRulesTableData,
    $$FocusAppRulesTableTableFilterComposer,
    $$FocusAppRulesTableTableOrderingComposer,
    $$FocusAppRulesTableTableAnnotationComposer,
    $$FocusAppRulesTableTableCreateCompanionBuilder,
    $$FocusAppRulesTableTableUpdateCompanionBuilder,
    (
      FocusAppRulesTableData,
      BaseReferences<_$AppDatabase, $FocusAppRulesTableTable,
          FocusAppRulesTableData>
    ),
    FocusAppRulesTableData,
    PrefetchHooks Function()> {
  $$FocusAppRulesTableTableTableManager(
      _$AppDatabase db, $FocusAppRulesTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FocusAppRulesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FocusAppRulesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FocusAppRulesTableTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> packageId = const Value.absent(),
            Value<String> appName = const Value.absent(),
            Value<int> ruleType = const Value.absent(),
            Value<bool> isSystemPreset = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              FocusAppRulesTableCompanion(
            packageId: packageId,
            appName: appName,
            ruleType: ruleType,
            isSystemPreset: isSystemPreset,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String packageId,
            required String appName,
            required int ruleType,
            Value<bool> isSystemPreset = const Value.absent(),
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              FocusAppRulesTableCompanion.insert(
            packageId: packageId,
            appName: appName,
            ruleType: ruleType,
            isSystemPreset: isSystemPreset,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$FocusAppRulesTableTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $FocusAppRulesTableTable,
    FocusAppRulesTableData,
    $$FocusAppRulesTableTableFilterComposer,
    $$FocusAppRulesTableTableOrderingComposer,
    $$FocusAppRulesTableTableAnnotationComposer,
    $$FocusAppRulesTableTableCreateCompanionBuilder,
    $$FocusAppRulesTableTableUpdateCompanionBuilder,
    (
      FocusAppRulesTableData,
      BaseReferences<_$AppDatabase, $FocusAppRulesTableTable,
          FocusAppRulesTableData>
    ),
    FocusAppRulesTableData,
    PrefetchHooks Function()>;
typedef $$FocusSessionsTableTableCreateCompanionBuilder
    = FocusSessionsTableCompanion Function({
  required String id,
  Value<String?> scheduleId,
  required String label,
  required DateTime startedAt,
  required DateTime plannedEndAt,
  Value<DateTime?> endedAt,
  Value<bool> wasAutomatic,
  Value<int> blockedAttemptsCount,
  Value<int> status,
  Value<int> rowid,
});
typedef $$FocusSessionsTableTableUpdateCompanionBuilder
    = FocusSessionsTableCompanion Function({
  Value<String> id,
  Value<String?> scheduleId,
  Value<String> label,
  Value<DateTime> startedAt,
  Value<DateTime> plannedEndAt,
  Value<DateTime?> endedAt,
  Value<bool> wasAutomatic,
  Value<int> blockedAttemptsCount,
  Value<int> status,
  Value<int> rowid,
});

final class $$FocusSessionsTableTableReferences extends BaseReferences<
    _$AppDatabase, $FocusSessionsTableTable, FocusSessionsTableData> {
  $$FocusSessionsTableTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $FocusSchedulesTableTable _scheduleIdTable(_$AppDatabase db) =>
      db.focusSchedulesTable.createAlias($_aliasNameGenerator(
          db.focusSessionsTable.scheduleId, db.focusSchedulesTable.id));

  $$FocusSchedulesTableTableProcessedTableManager? get scheduleId {
    final $_column = $_itemColumn<String>('schedule_id');
    if ($_column == null) return null;
    final manager =
        $$FocusSchedulesTableTableTableManager($_db, $_db.focusSchedulesTable)
            .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_scheduleIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$FocusSessionsTableTableFilterComposer
    extends Composer<_$AppDatabase, $FocusSessionsTableTable> {
  $$FocusSessionsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get label => $composableBuilder(
      column: $table.label, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
      column: $table.startedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get plannedEndAt => $composableBuilder(
      column: $table.plannedEndAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get endedAt => $composableBuilder(
      column: $table.endedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get wasAutomatic => $composableBuilder(
      column: $table.wasAutomatic, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get blockedAttemptsCount => $composableBuilder(
      column: $table.blockedAttemptsCount,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  $$FocusSchedulesTableTableFilterComposer get scheduleId {
    final $$FocusSchedulesTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.scheduleId,
        referencedTable: $db.focusSchedulesTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$FocusSchedulesTableTableFilterComposer(
              $db: $db,
              $table: $db.focusSchedulesTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$FocusSessionsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $FocusSessionsTableTable> {
  $$FocusSessionsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get label => $composableBuilder(
      column: $table.label, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
      column: $table.startedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get plannedEndAt => $composableBuilder(
      column: $table.plannedEndAt,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get endedAt => $composableBuilder(
      column: $table.endedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get wasAutomatic => $composableBuilder(
      column: $table.wasAutomatic,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get blockedAttemptsCount => $composableBuilder(
      column: $table.blockedAttemptsCount,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  $$FocusSchedulesTableTableOrderingComposer get scheduleId {
    final $$FocusSchedulesTableTableOrderingComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.scheduleId,
            referencedTable: $db.focusSchedulesTable,
            getReferencedColumn: (t) => t.id,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$FocusSchedulesTableTableOrderingComposer(
                  $db: $db,
                  $table: $db.focusSchedulesTable,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return composer;
  }
}

class $$FocusSessionsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $FocusSessionsTableTable> {
  $$FocusSessionsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get plannedEndAt => $composableBuilder(
      column: $table.plannedEndAt, builder: (column) => column);

  GeneratedColumn<DateTime> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => column);

  GeneratedColumn<bool> get wasAutomatic => $composableBuilder(
      column: $table.wasAutomatic, builder: (column) => column);

  GeneratedColumn<int> get blockedAttemptsCount => $composableBuilder(
      column: $table.blockedAttemptsCount, builder: (column) => column);

  GeneratedColumn<int> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  $$FocusSchedulesTableTableAnnotationComposer get scheduleId {
    final $$FocusSchedulesTableTableAnnotationComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.scheduleId,
            referencedTable: $db.focusSchedulesTable,
            getReferencedColumn: (t) => t.id,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$FocusSchedulesTableTableAnnotationComposer(
                  $db: $db,
                  $table: $db.focusSchedulesTable,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return composer;
  }
}

class $$FocusSessionsTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $FocusSessionsTableTable,
    FocusSessionsTableData,
    $$FocusSessionsTableTableFilterComposer,
    $$FocusSessionsTableTableOrderingComposer,
    $$FocusSessionsTableTableAnnotationComposer,
    $$FocusSessionsTableTableCreateCompanionBuilder,
    $$FocusSessionsTableTableUpdateCompanionBuilder,
    (FocusSessionsTableData, $$FocusSessionsTableTableReferences),
    FocusSessionsTableData,
    PrefetchHooks Function({bool scheduleId})> {
  $$FocusSessionsTableTableTableManager(
      _$AppDatabase db, $FocusSessionsTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FocusSessionsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FocusSessionsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FocusSessionsTableTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String?> scheduleId = const Value.absent(),
            Value<String> label = const Value.absent(),
            Value<DateTime> startedAt = const Value.absent(),
            Value<DateTime> plannedEndAt = const Value.absent(),
            Value<DateTime?> endedAt = const Value.absent(),
            Value<bool> wasAutomatic = const Value.absent(),
            Value<int> blockedAttemptsCount = const Value.absent(),
            Value<int> status = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              FocusSessionsTableCompanion(
            id: id,
            scheduleId: scheduleId,
            label: label,
            startedAt: startedAt,
            plannedEndAt: plannedEndAt,
            endedAt: endedAt,
            wasAutomatic: wasAutomatic,
            blockedAttemptsCount: blockedAttemptsCount,
            status: status,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            Value<String?> scheduleId = const Value.absent(),
            required String label,
            required DateTime startedAt,
            required DateTime plannedEndAt,
            Value<DateTime?> endedAt = const Value.absent(),
            Value<bool> wasAutomatic = const Value.absent(),
            Value<int> blockedAttemptsCount = const Value.absent(),
            Value<int> status = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              FocusSessionsTableCompanion.insert(
            id: id,
            scheduleId: scheduleId,
            label: label,
            startedAt: startedAt,
            plannedEndAt: plannedEndAt,
            endedAt: endedAt,
            wasAutomatic: wasAutomatic,
            blockedAttemptsCount: blockedAttemptsCount,
            status: status,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$FocusSessionsTableTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({scheduleId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (scheduleId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.scheduleId,
                    referencedTable: $$FocusSessionsTableTableReferences
                        ._scheduleIdTable(db),
                    referencedColumn: $$FocusSessionsTableTableReferences
                        ._scheduleIdTable(db)
                        .id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$FocusSessionsTableTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $FocusSessionsTableTable,
    FocusSessionsTableData,
    $$FocusSessionsTableTableFilterComposer,
    $$FocusSessionsTableTableOrderingComposer,
    $$FocusSessionsTableTableAnnotationComposer,
    $$FocusSessionsTableTableCreateCompanionBuilder,
    $$FocusSessionsTableTableUpdateCompanionBuilder,
    (FocusSessionsTableData, $$FocusSessionsTableTableReferences),
    FocusSessionsTableData,
    PrefetchHooks Function({bool scheduleId})>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SubjectsTableTableTableManager get subjectsTable =>
      $$SubjectsTableTableTableManager(_db, _db.subjectsTable);
  $$TasksTableTableTableManager get tasksTable =>
      $$TasksTableTableTableManager(_db, _db.tasksTable);
  $$SubtasksTableTableTableManager get subtasksTable =>
      $$SubtasksTableTableTableManager(_db, _db.subtasksTable);
  $$FocusSchedulesTableTableTableManager get focusSchedulesTable =>
      $$FocusSchedulesTableTableTableManager(_db, _db.focusSchedulesTable);
  $$FocusAppRulesTableTableTableManager get focusAppRulesTable =>
      $$FocusAppRulesTableTableTableManager(_db, _db.focusAppRulesTable);
  $$FocusSessionsTableTableTableManager get focusSessionsTable =>
      $$FocusSessionsTableTableTableManager(_db, _db.focusSessionsTable);
}
