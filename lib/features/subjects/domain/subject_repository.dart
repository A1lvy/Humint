import 'package:humint/features/subjects/domain/subject.dart';

/// Abstract contract for subject data operations.
/// Presentation layer communicates strictly through this contract.
abstract class SubjectRepository {
  /// Reactive stream of active (non-archived) subjects, ordered by [sortOrder].
  Stream<List<Subject>> watchAll();

  /// Reactive stream of all subjects including archived ones.
  Stream<List<Subject>> watchAllIncludingArchived();

  /// Retrieve a subject by unique ID.
  Future<Subject?> getById(String id);

  /// Create a new subject with assigned or auto-incremented sort order.
  Future<Subject> create({
    required String name,
    required int colorValue,
    int? sortOrder,
  });

  /// Update an existing subject.
  Future<Subject> update(Subject subject);

  /// Archive (soft-delete) a subject.
  Future<void> archive(String id);

  /// Restore an archived subject.
  Future<void> restore(String id);

  /// Reorder subjects based on their new sequential IDs.
  Future<void> reorder(List<String> orderedIds);

  /// Seed initial subjects based on vocational high school major.
  Future<void> seedForMajor(String major);
}
