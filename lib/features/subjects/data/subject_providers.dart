import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:humint/core/database/database_provider.dart';
import 'package:humint/features/subjects/data/local_subject_repository.dart';
import 'package:humint/features/subjects/domain/subject.dart';
import 'package:humint/features/subjects/domain/subject_repository.dart';

/// Provider for [SubjectRepository] contract.
final subjectRepositoryProvider = Provider<SubjectRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return LocalSubjectRepository(db);
});

/// Reactive stream of active (non-archived) subjects.
final subjectsProvider = StreamProvider<List<Subject>>((ref) {
  final repository = ref.watch(subjectRepositoryProvider);
  return repository.watchAll();
});

/// Reactive stream of all subjects, including archived.
final allSubjectsProvider = StreamProvider<List<Subject>>((ref) {
  final repository = ref.watch(subjectRepositoryProvider);
  return repository.watchAllIncludingArchived();
});

/// Future provider for fetching a subject by ID.
final subjectByIdProvider = FutureProvider.family<Subject?, String>((ref, id) {
  final repository = ref.watch(subjectRepositoryProvider);
  return repository.getById(id);
});
