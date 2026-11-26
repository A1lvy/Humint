import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/database/app_database.dart';
import 'package:humint/core/database/database_provider.dart';
import 'package:humint/features/onboarding/presentation/onboarding_screen.dart';
import 'package:humint/features/subjects/data/local_subject_repository.dart';
import 'package:humint/features/subjects/data/subject_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;
  late LocalSubjectRepository subjectRepo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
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
        home: OnboardingScreen(),
      ),
    );
  }

  Future<void> cleanUp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('OnboardingScreen Widget Tests', () {
    testWidgets('renders step 1 welcome and advances to step 2 major selection',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Step 1: Branding and highlights
      expect(find.text('Humint'), findsOneWidget);
      expect(find.text('Organisasi Mata Pelajaran'), findsOneWidget);
      expect(find.text('Pengingat & Anti-Telat'), findsOneWidget);
      expect(find.text('Lanjutkan'), findsOneWidget);

      // Tap Lanjutkan
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();

      // Step 2: Major selection
      expect(find.text('Pilih Jurusan SMK'), findsOneWidget);
      expect(find.text('TKJ'), findsOneWidget);
      expect(find.text('RPL'), findsOneWidget);
      expect(find.text('DKV'), findsOneWidget);
      expect(find.text('Akuntansi'), findsOneWidget);
      expect(find.text('Perkantoran'), findsOneWidget);
      expect(find.text('Pemasaran'), findsOneWidget);
      expect(find.text('Otomotif'), findsOneWidget);
      expect(find.text('Tata Boga'), findsOneWidget);
      expect(find.text('Perhotelan'), findsOneWidget);
      expect(find.text('Umum'), findsOneWidget);
      expect(find.text('Mulai Belajar'), findsOneWidget);

      await cleanUp(tester);
    });

    testWidgets('selecting major and tapping Mulai Belajar seeds subjects',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Advance to step 2
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();

      // Select TKJ
      await tester.tap(find.text('TKJ'));
      await tester.pumpAndSettle();

      // Tap Mulai Belajar
      await tester.tap(find.text('Mulai Belajar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Verify subjects were seeded in the database
      final subjects = await db.select(db.subjectsTable).get();
      expect(subjects.isNotEmpty, isTrue);

      // Check general + TKJ vocational subject
      final subjectNames = subjects.map((s) => s.name).toList();
      expect(subjectNames.contains('Matematika'), isTrue);
      expect(subjectNames.contains('Bahasa Indonesia'), isTrue);
      expect(subjectNames.contains('Komputer Jaringan'), isTrue);

      // Verify onboarding completion persisted in SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('onboarding_complete'), isTrue);
      expect(prefs.getString('selected_major'), 'TKJ');

      await cleanUp(tester);
    });
  });
}
