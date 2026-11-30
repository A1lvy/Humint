import 'package:drift/drift.dart';
import 'package:humint/core/database/app_database.dart';
import 'package:humint/core/widgets/home_widget_database_sync.dart';
import 'package:humint/features/subjects/domain/subject.dart';
import 'package:humint/features/subjects/domain/subject_repository.dart';
import 'package:uuid/uuid.dart';

/// Drift-backed implementation of [SubjectRepository].
class LocalSubjectRepository implements SubjectRepository {
  LocalSubjectRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  Future<void> _syncWidgets() async {
    await HomeWidgetDatabaseSync.sync(_db);
  }

  Subject _fromRow(SubjectsTableData row) {
    return Subject(
      id: row.id,
      name: row.name,
      colorValue: row.colorValue,
      sortOrder: row.sortOrder,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      archivedAt: row.archivedAt,
    );
  }

  @override
  Stream<List<Subject>> watchAll() {
    return (_db.select(_db.subjectsTable)
          ..where((s) => s.archivedAt.isNull())
          ..orderBy([(s) => OrderingTerm.asc(s.sortOrder)]))
        .watch()
        .map((rows) => rows.map(_fromRow).toList());
  }

  @override
  Stream<List<Subject>> watchAllIncludingArchived() {
    return (_db.select(_db.subjectsTable)
          ..orderBy([(s) => OrderingTerm.asc(s.sortOrder)]))
        .watch()
        .map((rows) => rows.map(_fromRow).toList());
  }

  @override
  Future<Subject?> getById(String id) async {
    final row = await (_db.select(_db.subjectsTable)
          ..where((s) => s.id.equals(id)))
        .getSingleOrNull();
    return row != null ? _fromRow(row) : null;
  }

  @override
  Future<Subject> create({
    required String name,
    required int colorValue,
    int? sortOrder,
  }) async {
    final now = DateTime.now().toUtc();
    final id = _uuid.v4();

    int order = sortOrder ?? 0;
    if (sortOrder == null) {
      final rows = await _db.select(_db.subjectsTable).get();
      if (rows.isNotEmpty) {
        order =
            rows.map((r) => r.sortOrder).reduce((a, b) => a > b ? a : b) + 1;
      }
    }

    final companion = SubjectsTableCompanion.insert(
      id: id,
      name: name,
      colorValue: colorValue,
      sortOrder: Value(order),
      createdAt: now,
      updatedAt: now,
    );

    await _db.into(_db.subjectsTable).insert(companion);
    final created = (await getById(id))!;
    await _syncWidgets();
    return created;
  }

  @override
  Future<Subject> update(Subject subject) async {
    final now = DateTime.now().toUtc();
    final updated = subject.copyWith(updatedAt: now);

    await (_db.update(_db.subjectsTable)..where((s) => s.id.equals(subject.id)))
        .write(
      SubjectsTableCompanion(
        name: Value(updated.name),
        colorValue: Value(updated.colorValue),
        sortOrder: Value(updated.sortOrder),
        updatedAt: Value(now),
        archivedAt: Value(updated.archivedAt),
      ),
    );

    await _syncWidgets();
    return updated;
  }

  @override
  Future<void> archive(String id) async {
    final now = DateTime.now().toUtc();
    await (_db.update(_db.subjectsTable)..where((s) => s.id.equals(id))).write(
      SubjectsTableCompanion(
        archivedAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    await _syncWidgets();
  }

  @override
  Future<void> restore(String id) async {
    final now = DateTime.now().toUtc();
    await (_db.update(_db.subjectsTable)..where((s) => s.id.equals(id))).write(
      SubjectsTableCompanion(
        archivedAt: const Value(null),
        updatedAt: Value(now),
      ),
    );
    await _syncWidgets();
  }

  @override
  Future<void> reorder(List<String> orderedIds) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      for (var i = 0; i < orderedIds.length; i++) {
        await (_db.update(_db.subjectsTable)
              ..where((s) => s.id.equals(orderedIds[i])))
            .write(
          SubjectsTableCompanion(
            sortOrder: Value(i),
            updatedAt: Value(now),
          ),
        );
      }
    });
  }

  @override
  Future<void> seedForMajor(String major) async {
    final now = DateTime.now().toUtc();

    // 11 General SMK subjects (Kurikulum Merdeka)
    final generalSubjects = [
      ('Matematika', 0xFF8DB8A0),
      ('Bahasa Indonesia', 0xFFD99A82),
      ('Bahasa Inggris', 0xFF8FB4D6),
      ('PAI', 0xFFD8C38B),
      ('PPKn', 0xFFD79AAB),
      ('Sejarah', 0xFF86C9C0),
      ('PJOK', 0xFF9AA7B8),
      ('Seni Budaya', 0xFFA7B97F),
      ('Informatika', 0xFFE3AE7D),
      ('IPAS', 0xFFB3A5D6),
      ('PKK', 0xFF8DB8A0),
    ];

    // Vocational subjects by SMK major
    final vocationalSubjects = switch (major) {
      'TKJ' => [('Komputer Jaringan', 0xFF8FB4D6)],
      'RPL' => [('Pemrograman', 0xFF8DB8A0)],
      'DKV' => [('Desain Grafis', 0xFFD79AAB)],
      'Akuntansi' => [('Akuntansi Dasar', 0xFFD8C38B)],
      'Perkantoran' => [('Administrasi Perkantoran', 0xFF9AA7B8)],
      'Pemasaran' => [('Pemasaran', 0xFFE3AE7D)],
      'Otomotif' => [('Teknik Kendaraan', 0xFF86C9C0)],
      'TataBoga' || 'Tata Boga' => [('Pengolahan Makanan', 0xFFD99A82)],
      'Perhotelan' => [('Akomodasi Hotel', 0xFFB3A5D6)],
      _ => <(String, int)>[],
    };

    final allSeeds = [...generalSubjects, ...vocationalSubjects];

    await _db.transaction(() async {
      for (var i = 0; i < allSeeds.length; i++) {
        final (name, color) = allSeeds[i];
        final id = _uuid.v4();
        await _db.into(_db.subjectsTable).insert(
              SubjectsTableCompanion.insert(
                id: id,
                name: name,
                colorValue: color,
                sortOrder: Value(i),
                createdAt: now,
                updatedAt: now,
              ),
            );
      }
    });
    await _syncWidgets();
  }
}
