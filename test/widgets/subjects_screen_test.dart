import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/database/app_database.dart';
import 'package:humint/core/database/database_provider.dart';
import 'package:humint/features/subjects/data/local_subject_repository.dart';
import 'package:humint/features/subjects/data/subject_providers.dart';
import 'package:humint/features/subjects/presentation/subjects_screen.dart';

void main() {
  late AppDatabase db;
  late LocalSubjectRepository subjectRepo;

  setUp(() async {
    db = AppDatabase.forTestingExecutor(NativeDatabase.memory());
    subjectRepo = LocalSubjectRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildTestWidget() {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        subjectRepositoryProvider.overrideWithValue(subjectRepo),
      ],
      child: const MaterialApp(
        home: SubjectsScreen(),
      ),
    );
  }

  Future<void> cleanUp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('SubjectsScreen Widget Tests', () {
    testWidgets('renders empty state when database has no subjects',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Belum Ada Mata Pelajaran'), findsOneWidget);
      expect(find.text('Tambah Mata Pelajaran'), findsWidgets);

      await cleanUp(tester);
    });

    testWidgets('renders active subjects and allows adding a new subject',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await subjectRepo.create(
        name: 'Matematika Terapan',
        colorValue: 0xFF8DB8A0,
      );

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Matematika Terapan'), findsOneWidget);
      expect(find.text('Daftar Aktif (1)'), findsOneWidget);

      // Tap + button in AppBar
      await tester.tap(find.byTooltip('Tambah Mata Pelajaran'));
      await tester.pumpAndSettle();

      expect(find.text('Tambah Mata Pelajaran'), findsOneWidget);
      expect(find.text('Nama Mapel'), findsOneWidget);

      // Enter name
      await tester.enterText(find.byType(TextField), 'Bahasa Indonesia');
      await tester.pumpAndSettle();

      // Tap Tambah button
      await tester.tap(find.widgetWithText(ElevatedButton, 'Tambah'));
      await tester.pumpAndSettle();

      expect(find.text('Bahasa Indonesia'), findsOneWidget);
      expect(find.text('Daftar Aktif (2)'), findsOneWidget);

      await cleanUp(tester);
    });

    testWidgets('edits an existing subject name and color', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final subject = await subjectRepo.create(
        name: 'Fisika Dasar',
        colorValue: 0xFF8DB8A0,
      );

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Fisika Dasar'), findsOneWidget);

      // Tap Edit icon button
      await tester.tap(find.byTooltip('Edit'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Mata Pelajaran'), findsOneWidget);

      // Edit name
      await tester.enterText(find.byType(TextField), 'Fisika Terapan');
      await tester.pumpAndSettle();

      // Select another color (Clay)
      await tester.tap(find.byTooltip('Clay'));
      await tester.pumpAndSettle();

      // Tap Simpan
      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Fisika Terapan'), findsOneWidget);
      expect(find.text('Fisika Dasar'), findsNothing);

      final updated = await subjectRepo.getById(subject.id);
      expect(updated?.name, 'Fisika Terapan');
      expect(updated?.colorValue, 0xFFD99A82);

      await cleanUp(tester);
    });

    testWidgets('archives a subject and allows restoring it', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await subjectRepo.create(
        name: 'Kimia Industri',
        colorValue: 0xFF8DB8A0,
      );

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Kimia Industri'), findsOneWidget);
      expect(find.text('Daftar Aktif (1)'), findsOneWidget);

      // Tap Archive button
      await tester.tap(find.byTooltip('Arsipkan'));
      await tester.pumpAndSettle();

      // Now active is 0, archived is 1
      expect(find.text('Daftar Aktif (0)'), findsOneWidget);
      expect(find.text('Diarsipkan (1)'), findsOneWidget);

      // Expand archived section
      await tester.tap(find.text('Diarsipkan (1)'));
      await tester.pumpAndSettle();

      expect(find.text('Kimia Industri'), findsOneWidget);

      // Tap Pulihkan (restore) button
      await tester.tap(find.byTooltip('Pulihkan'));
      await tester.pumpAndSettle();

      // Now restored to active
      expect(find.text('Daftar Aktif (1)'), findsOneWidget);
      expect(find.text('Kimia Industri'), findsOneWidget);

      await cleanUp(tester);
    });
  });
}
