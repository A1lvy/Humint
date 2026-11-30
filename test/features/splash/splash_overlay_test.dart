import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/database/app_database.dart';
import 'package:humint/core/database/database_provider.dart';
import 'package:humint/core/routing/app_router.dart';
import 'package:humint/core/widgets/floating_nav.dart';
import 'package:humint/features/onboarding/presentation/onboarding_screen.dart';
import 'package:humint/features/splash/presentation/splash_overlay.dart';
import 'package:humint/features/subjects/data/local_subject_repository.dart';
import 'package:humint/features/subjects/data/subject_providers.dart';
import 'package:humint/features/tasks/data/local_task_repository.dart';
import 'package:humint/features/tasks/data/task_providers.dart';
import 'package:humint/features/tasks/presentation/main_shell_screen.dart';
import 'package:humint/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('resolveInitialRoute', () {
    test('returns onboarding when onboarding is not completed', () {
      expect(
        resolveInitialRoute(onboardingCompleted: false),
        AppRoutes.onboarding,
      );
      expect(
        resolveInitialRoute(
          onboardingCompleted: false,
          launchTaskId: 'task-123',
        ),
        AppRoutes.onboarding,
      );
    });

    test('returns home or deep-link task when onboarding is completed', () {
      expect(
        resolveInitialRoute(onboardingCompleted: true),
        AppRoutes.home,
      );
      expect(
        resolveInitialRoute(
          onboardingCompleted: true,
          launchTaskId: 'task-123',
        ),
        '/task/task-123',
      );
    });
  });

  group('HumintSplashOverlay', () {
    testWidgets(
        'zooms in from ~78% to enlarged size, holds intact, splits symmetrically off-screen, reveals child, and removes overlay',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0; // 360 x 800 logical dp
      addTearDown(tester.view.reset);

      var completedCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: HumintSplashOverlay(
            onCompleted: () => completedCount++,
            child: const Scaffold(body: Center(child: Text('Initial Home'))),
          ),
        ),
      );

      // Stage 1 start (0 ms): complete logo appears smaller (~78% scale) and centered.
      expect(find.byKey(HumintSplashOverlay.completeLogoKey), findsOneWidget);
      expect(find.byKey(HumintSplashOverlay.leftHalfKey), findsNothing);
      expect(find.byKey(HumintSplashOverlay.rightHalfKey), findsNothing);
      expect(
        tester.getCenter(find.byKey(HumintSplashOverlay.completeLogoKey)).dx,
        closeTo(180.0, 0.5),
      );

      final initialTransform = tester.widget<Transform>(
        find.byKey(HumintSplashOverlay.completeLogoKey),
      );
      expect(initialTransform.transform.storage[0], closeTo(0.78, 0.02));
      expect(initialTransform.transform.storage[5], closeTo(0.78, 0.02));
      // Enlarged base box size is ~224.64 dp on 360 dp screen (+20% vs previous 187.2 dp).
      final fullBoxSize = tester.getSize(
        find.descendant(
          of: find.byKey(HumintSplashOverlay.completeLogoKey),
          matching: find.byType(Image),
        ),
      );
      expect(fullBoxSize.width, closeTo(224.64, 0.5));
      expect(fullBoxSize.height, closeTo(224.64, 0.5));

      // Stage 2 (450 ms, inside 400–500 ms hold): logo reached 1.0x enlarged size and has NOT split yet.
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.byKey(HumintSplashOverlay.completeLogoKey), findsOneWidget);
      expect(find.byKey(HumintSplashOverlay.leftHalfKey), findsNothing);
      expect(find.byKey(HumintSplashOverlay.rightHalfKey), findsNothing);
      final heldTransform = tester.widget<Transform>(
        find.byKey(HumintSplashOverlay.completeLogoKey),
      );
      expect(heldTransform.transform.storage[0], closeTo(1.0, 0.01));
      expect(heldTransform.transform.storage[5], closeTo(1.0, 0.01));
      expect(completedCount, 0);

      // Stage 3 early (650 ms, after 500 ms split start): logo separates into left & right halves.
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byKey(HumintSplashOverlay.completeLogoKey), findsNothing);
      expect(find.byKey(HumintSplashOverlay.leftHalfKey), findsOneWidget);
      expect(find.byKey(HumintSplashOverlay.rightHalfKey), findsOneWidget);

      final leftPos1 =
          tester.getCenter(find.byKey(HumintSplashOverlay.leftHalfKey)).dx;
      final rightPos1 =
          tester.getCenter(find.byKey(HumintSplashOverlay.rightHalfKey)).dx;
      expect(leftPos1, lessThan(180.0));
      expect(rightPos1, greaterThan(180.0));
      expect(180.0 - leftPos1, closeTo(rightPos1 - 180.0, 0.5));
      expect(find.text('Initial Home'), findsOneWidget);

      // Stage 3 later (950 ms): both halves have moved further outward symmetrically.
      await tester.pump(const Duration(milliseconds: 300));
      final leftPos2 =
          tester.getCenter(find.byKey(HumintSplashOverlay.leftHalfKey)).dx;
      final rightPos2 =
          tester.getCenter(find.byKey(HumintSplashOverlay.rightHalfKey)).dx;
      expect(leftPos2, lessThan(leftPos1));
      expect(rightPos2, greaterThan(rightPos1));
      expect(180.0 - leftPos2, closeTo(rightPos2 - 180.0, 0.5));
      expect(completedCount, 0);

      // Stage 3/4 end (1,150 ms): both halves clear the visible screen area before removal.
      await tester.pump(const Duration(milliseconds: 200));
      final leftRightEdge =
          tester.getBottomRight(find.byKey(HumintSplashOverlay.leftHalfKey)).dx;
      final rightLeftEdge =
          tester.getTopLeft(find.byKey(HumintSplashOverlay.rightHalfKey)).dx;
      expect(leftRightEdge, lessThanOrEqualTo(0.0));
      expect(rightLeftEdge, greaterThanOrEqualTo(360.0));

      // Stage 4 completion (1,450 ms total): overlay completes and is removed entirely.
      await tester.pump(const Duration(milliseconds: 300));
      expect(completedCount, 1);
      expect(find.byKey(HumintSplashOverlay.completeLogoKey), findsNothing);
      expect(find.byKey(HumintSplashOverlay.leftHalfKey), findsNothing);
      expect(find.byKey(HumintSplashOverlay.rightHalfKey), findsNothing);
      expect(find.byKey(HumintSplashOverlay.leftDoorKey), findsNothing);
      expect(find.byKey(HumintSplashOverlay.rightDoorKey), findsNothing);
      expect(find.byType(Image), findsNothing);
      expect(find.text('Initial Home'), findsOneWidget);
    });

    testWidgets('respects MediaQuery.disableAnimations by skipping animation',
        (tester) async {
      var completed = false;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: HumintSplashOverlay(
              onCompleted: () => completed = true,
              child: const Scaffold(body: Text('Accessible Home')),
            ),
          ),
        ),
      );

      await tester.pump();
      expect(completed, isTrue);
      expect(find.byKey(HumintSplashOverlay.completeLogoKey), findsNothing);
      expect(find.byKey(HumintSplashOverlay.leftHalfKey), findsNothing);
      expect(find.byKey(HumintSplashOverlay.rightHalfKey), findsNothing);
      expect(find.byType(Image), findsNothing);
      expect(find.text('Accessible Home'), findsOneWidget);
    });
  });

  group('HumintApp startup routing & splash lifecycle', () {
    late AppDatabase db;
    late LocalSubjectRepository subjectRepo;
    late LocalTaskRepository taskRepo;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase.forTestingExecutor(NativeDatabase.memory());
      subjectRepo = LocalSubjectRepository(db);
      taskRepo = LocalTaskRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    Widget buildApp(String initialLocation) {
      return ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          subjectRepositoryProvider.overrideWithValue(subjectRepo),
          taskRepositoryProvider.overrideWithValue(taskRepo),
        ],
        child: HumintApp(initialLocation: initialLocation),
      );
    }

    testWidgets(
        'first-time user sees zoom + split splash then reveals OnboardingScreen without bypassing',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildApp(AppRoutes.onboarding));
      expect(find.byType(HumintSplashOverlay), findsOneWidget);
      expect(find.byKey(HumintSplashOverlay.completeLogoKey), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 700));
      expect(find.byKey(HumintSplashOverlay.leftHalfKey), findsOneWidget);
      expect(find.byKey(HumintSplashOverlay.rightHalfKey), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 750));
      expect(find.byType(Image), findsNothing);
      expect(find.byType(OnboardingScreen), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 100));
    });

    testWidgets(
        'returning user sees splash once, reveals Home, and does not replay on resume or tab switch',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildApp(AppRoutes.home));
      expect(find.byKey(HumintSplashOverlay.completeLogoKey), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1450));
      expect(find.byType(Image), findsNothing);
      expect(find.byType(MainShellScreen), findsOneWidget);
      expect(find.text('Hari ini'), findsOneWidget);

      // Simulate returning from background: splash must not reappear.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.byType(Image), findsNothing);

      // Navigate between tabs: splash must not reappear.
      await tester.tap(
        find.descendant(
          of: find.byType(FloatingNav),
          matching: find.text('Semua'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Semua Tugas'), findsOneWidget);
      expect(find.byType(Image), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 100));
    });
  });
}
