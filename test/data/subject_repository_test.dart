import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/database/app_database.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/features/subjects/data/local_subject_repository.dart';

void main() {
  late AppDatabase db;
  late LocalSubjectRepository repo;

  setUp(() {
    db = AppDatabase.forTestingExecutor(NativeDatabase.memory());
    repo = LocalSubjectRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('LocalSubjectRepository In-Memory SQLite Tests', () {
    test('creates and retrieves a subject by ID', () async {
      final created = await repo.create(
        name: 'Matematika',
        colorValue: AppColors.subjectSage.toARGB32(),
      );

      expect(created.id, isNotEmpty);
      expect(created.name, 'Matematika');
      expect(created.colorValue, AppColors.subjectSage.toARGB32());
      expect(created.isArchived, isFalse);

      final fetched = await repo.getById(created.id);
      expect(fetched, isNotNull);
      expect(fetched!.name, 'Matematika');
      expect(fetched.id, created.id);
    });

    test('updates subject name and color', () async {
      final created = await repo.create(
        name: 'Fisika',
        colorValue: AppColors.subjectSky.toARGB32(),
      );

      final updated = created.copyWith(
        name: 'Fisika Terapan',
        colorValue: AppColors.subjectMint.toARGB32(),
      );

      final result = await repo.update(updated);
      expect(result.name, 'Fisika Terapan');
      expect(result.colorValue, AppColors.subjectMint.toARGB32());

      final fetched = await repo.getById(created.id);
      expect(fetched!.name, 'Fisika Terapan');
      expect(fetched.colorValue, AppColors.subjectMint.toARGB32());
    });

    test('archive and restore soft-deletes and restores subject', () async {
      final created = await repo.create(
        name: 'Bahasa Indonesia',
        colorValue: AppColors.subjectRose.toARGB32(),
      );

      // Verify it appears in watchAll
      var activeSubjects = await repo.watchAll().first;
      expect(activeSubjects.any((s) => s.id == created.id), isTrue);

      // Archive
      await repo.archive(created.id);

      // Should no longer appear in watchAll
      activeSubjects = await repo.watchAll().first;
      expect(activeSubjects.any((s) => s.id == created.id), isFalse);

      // Should appear in watchAllIncludingArchived
      final allSubjects = await repo.watchAllIncludingArchived().first;
      final archived = allSubjects.firstWhere((s) => s.id == created.id);
      expect(archived.isArchived, isTrue);

      // Restore
      await repo.restore(created.id);
      activeSubjects = await repo.watchAll().first;
      expect(activeSubjects.any((s) => s.id == created.id), isTrue);
    });

    test('reorders subjects properly according to ordered ID list', () async {
      final sub1 = await repo.create(name: 'A', colorValue: 0xFF111111);
      final sub2 = await repo.create(name: 'B', colorValue: 0xFF222222);
      final sub3 = await repo.create(name: 'C', colorValue: 0xFF333333);

      // Reorder to C, A, B
      await repo.reorder([sub3.id, sub1.id, sub2.id]);

      final active = await repo.watchAll().first;
      expect(active.map((s) => s.id).toList(), [sub3.id, sub1.id, sub2.id]);
    });

    test('seedForMajor seeds standard Indonesian SMK subjects', () async {
      await repo.seedForMajor('TKJ');

      final subjects = await repo.watchAll().first;
      // Should have general subjects (Matematika, Bahasa Indonesia, etc.) + TKJ subjects
      expect(subjects.length, greaterThanOrEqualTo(10));

      final names = subjects.map((s) => s.name).toSet();
      expect(names.contains('Matematika'), isTrue);
      expect(names.contains('Bahasa Indonesia'), isTrue);
      expect(names.contains('Komputer Jaringan'), isTrue);
    });
  });
}
